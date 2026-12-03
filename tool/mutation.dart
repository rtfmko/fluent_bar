// Mutation testing: checks that the tests notice when the code in lib/ is wrong.
//
// Makes small changes (mutants) to lib/src: flips a comparison, `&&` to `||`, `true` to `false`,
// negates a condition, drops a `?? fallback`, changes a number, removes a call. Each mutant is
// written into a copy of the package, and the whole test suite runs against it. A mutant that no
// test notices "survives": either a test is missing, or the changed line does not matter.
//
// It also records which tests failed for which mutant, so the report shows the tests that catch
// nothing: a test that no mutant breaks is a candidate for review (it may test nothing, or test
// what the sample did not mutate).
//
// Run from the package root:
//
//   fvm dart run tool/mutation.dart                      # 300 random mutants, seed 1
//   fvm dart run tool/mutation.dart --count 800 --seed 7 --workers 10
//   fvm dart run tool/mutation.dart --files manager/,controllers/   # only these paths
//   fvm dart run tool/mutation.dart --list               # count the candidates, run nothing
//   fvm dart run tool/mutation.dart --retest build/mutation/results.json   # survivors again
//
// The results go to build/mutation/: results.json (every mutant) and report.md. The suite runs
// as one file (all tests imported into test/all_test.dart of the copy), without the golden, stress,
// docs tests and g13; a survivor is then checked against the golden tests. A run of 300 mutants
// takes about 40 minutes with 10 workers. Not part of CI: it is slow, and a survivor needs a person
// to decide whether it matters.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

const String _outDir = 'build/mutation';

/// One change of one line of lib/src.
class _Mutant {
  _Mutant(this.file, this.line, this.rule, this.before, this.after);

  factory _Mutant.fromJson(Map<String, dynamic> json) => _Mutant(json['file'] as String, json['line'] as int, json['rule'] as String, json['before'] as String, json['after'] as String);

  final String file;

  /// 1-based.
  final int line;
  final String rule;
  final String before;
  final String after;

  String status = 'pending';
  List<String> killedBy = <String>[];

  Map<String, dynamic> toJson() => <String, dynamic>{'file': file, 'line': line, 'rule': rule, 'before': before, 'after': after, 'status': status, 'killedBy': killedBy};
}

class _Options {
  int count = 300;
  int seed = 1;
  int workers = max(1, min(10, Platform.numberOfProcessors ~/ 2));
  List<String> files = <String>[];
  bool list = false;
  String? retest;
}

_Options _parse(List<String> args) {
  final _Options options = _Options();
  for (int i = 0; i < args.length; i++) {
    String next() => args[++i];
    switch (args[i]) {
      case '--count':
        options.count = int.parse(next());
      case '--seed':
        options.seed = int.parse(next());
      case '--workers':
        options.workers = int.parse(next());
      case '--files':
        options.files = next().split(',').where((String s) => s.isNotEmpty).toList();
      case '--list':
        options.list = true;
      case '--retest':
        options.retest = next();
      default:
        stderr.writeln('Unknown argument ${args[i]}. See the comment at the top of tool/mutation.dart.');
        exit(64);
    }
  }
  return options;
}

// ---------------------------------------------------------------------------------------------
// Mutants

/// Lines that are not code, or whose change only moves pixels (icons, colors, sizes).
final RegExp _skippedLine = RegExp(r'^(//|\*|@|import |export |part |assert\(|static const (IconData|Color))');
final RegExp _visualNumber = RegExp(r'IconData|Color\(0x|Duration\(|fontSize|blurRadius|alpha:|FontWeight|EdgeInsets|Radius|Offset\(|Interval\(|Cubic\(|width:|height:|size:|letterSpacing|opacity');

typedef _Rule = (String name, RegExp pattern, String? Function(String code, Match match) apply);

String _replace(String code, Match m, String text) => code.substring(0, m.start) + text + code.substring(m.end);

/// Whether [index] is inside a string literal of [code] (a rough count of quotes before it).
bool _inString(String code, int index) => "'".allMatches(code.substring(0, index)).length.isOdd;

final List<_Rule> _rules = <_Rule>[
  ('==', RegExp(' == '), (String c, Match m) => _replace(c, m, ' != ')),
  ('!=', RegExp(' != '), (String c, Match m) => _replace(c, m, ' == ')),
  ('&&', RegExp(' && '), (String c, Match m) => _replace(c, m, ' || ')),
  ('||', RegExp(r' \|\| '), (String c, Match m) => _replace(c, m, ' && ')),
  ('true', RegExp(r'\btrue\b'), (String c, Match m) => _replace(c, m, 'false')),
  ('false', RegExp(r'\bfalse\b'), (String c, Match m) => _replace(c, m, 'true')),
  ('<', RegExp(' < '), (String c, Match m) => _replace(c, m, ' >= ')),
  ('>', RegExp(' > '), (String c, Match m) => _replace(c, m, ' <= ')),
  ('<=', RegExp(' <= '), (String c, Match m) => _replace(c, m, ' > ')),
  ('>=', RegExp(' >= '), (String c, Match m) => _replace(c, m, ' < ')),
  ('+', RegExp(r'(?<=[\w)]) \+ (?=[\w(])'), (String c, Match m) => _replace(c, m, ' - ')),
  ('-', RegExp(r'(?<=[\w)]) - (?=[\w(])'), (String c, Match m) => _replace(c, m, ' + ')),
  ('if', RegExp(r'\bif \((?!!)'), _negateCondition),
  ('??', RegExp(r' \?\? '), _dropFallback),
  ('number', RegExp(r'(?<![\w.])(\d+(?:\.\d+)?)(?![\w.%])'), _changeNumber),
];

String? _negateCondition(String code, Match m) {
  int depth = 1;
  int k = m.end;
  while (k < code.length && depth > 0) {
    if (code[k] == '(') depth++;
    if (code[k] == ')') depth--;
    k++;
  }
  if (depth != 0 || code.substring(m.end, k).contains(' case ')) return null;
  return '${code.substring(0, m.start)}if (!(${code.substring(m.end, k - 1)}))${code.substring(k)}';
}

/// `a ?? b ?? c` becomes `a ?? c`: a level of a chain is skipped, which is how a setting of the
/// type or of the config is lost. Without a further `??`, `a ?? b;` becomes `a;` when the
/// fallback is the rest of a simple statement.
String? _dropFallback(String code, Match m) {
  int depth = 0;
  for (int k = m.end; k < code.length; k++) {
    final String c = code[k];
    if ('([{'.contains(c)) depth++;
    if (')]}'.contains(c)) depth--;
    if (depth < 0 || (depth == 0 && (c == ';' || c == ','))) break;
    if (depth == 0 && code.startsWith(' ?? ', k)) return code.substring(0, m.start) + code.substring(k);
  }
  final int end = code.indexOf(';', m.end);
  if (end < 0 || code.substring(m.end, end).contains('(')) return null;
  return code.substring(0, m.start) + code.substring(end);
}

String? _changeNumber(String code, Match m) {
  if (_visualNumber.hasMatch(code)) return null;
  final String value = m.group(1)!;
  final String changed = value.contains('.') ? (double.parse(value) + 0.37).toString() : (int.parse(value) + 7).toString();
  return _replace(code, m, changed);
}

/// A statement that is only a call, such as `_notify();` or `controller.dispose();`.
final RegExp _callStatement = RegExp(r'^\s+(await\s+)?[\w.]+(\.\w+)*(<[^>]*>)?\(.*\);$');

List<_Mutant> _mutantsOf(String path) {
  final List<String> lines = File(path).readAsLinesSync();
  final List<_Mutant> result = <_Mutant>[];
  for (int n = 0; n < lines.length; n++) {
    final String line = lines[n];
    final String trimmed = line.trim();
    if (trimmed.isEmpty || _skippedLine.hasMatch(trimmed)) continue;
    final String code = line.split(' // ').first;
    if (_callStatement.hasMatch(code) && !code.contains('super.') && !code.contains('return ')) {
      result.add(_Mutant(path, n + 1, 'remove call', line, '${code.substring(0, code.length - code.trimLeft().length)};'));
    }
    for (final _Rule rule in _rules) {
      for (final Match match in rule.$2.allMatches(code)) {
        if (_inString(code, match.start)) continue;
        final String? changed = rule.$3(code, match);
        if (changed == null || changed == code) continue;
        result.add(_Mutant(path, n + 1, rule.$1, line, changed));
      }
    }
  }
  return result;
}

List<_Mutant> _candidates(List<String> only) {
  final List<String> paths =
      Directory('lib/src')
          .listSync(recursive: true)
          .whereType<File>()
          .map((File f) => f.path.replaceAll(r'\', '/'))
          .where((String p) => p.endsWith('.dart'))
          .where((String p) => only.isEmpty || only.any(p.contains))
          .toList()
        ..sort();
  return <_Mutant>[for (final String path in paths) ..._mutantsOf(path)];
}

/// [count] mutants spread over the files in proportion to their candidates, at least 3 per file.
List<_Mutant> _sample(List<_Mutant> all, int count, int seed) {
  if (count >= all.length) return all;
  final Random random = Random(seed);
  final Map<String, List<_Mutant>> byFile = <String, List<_Mutant>>{};
  for (final _Mutant m in all) {
    byFile.putIfAbsent(m.file, () => <_Mutant>[]).add(m);
  }
  final List<_Mutant> chosen = <_Mutant>[];
  for (final List<_Mutant> mutants in byFile.values) {
    final int take = min(mutants.length, max(3, (count * mutants.length / all.length).round()));
    chosen.addAll((List<_Mutant>.of(mutants)..shuffle(random)).take(take));
  }
  return chosen..shuffle(random);
}

// ---------------------------------------------------------------------------------------------
// Running

String _flutter() {
  final String exe = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final Link sdk = Link('.fvm/flutter_sdk');
  if (sdk.existsSync()) return '${sdk.resolveSymbolicLinksSync()}/bin/$exe';
  final String? root = Platform.environment['FLUTTER_ROOT'];
  if (root != null && root.isNotEmpty) return '$root/bin/$exe';
  stderr.writeln('Run `fvm flutter pub get` first: .fvm/flutter_sdk is missing.');
  exit(69);
}

/// The test files that run against each mutant, relative to test/.
List<String> _testFiles() {
  final List<String> files = <String>[];
  for (final String dir in <String>['features', 'guarantees', 'chaos', 'fuzz']) {
    for (final File f in Directory('test/$dir').listSync(recursive: true).whereType<File>()) {
      final String path = f.path.replaceAll(r'\', '/').substring('test/'.length);
      if (path.endsWith('_test.dart') && !path.contains('g13_')) files.add(path);
    }
  }
  return files..sort();
}

void _copy(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final FileSystemEntity entity in from.listSync()) {
    final String name = entity.uri.pathSegments.lastWhere((String s) => s.isNotEmpty);
    if (<String>{'build', 'failures', 'flutter_build', '_snippets'}.contains(name)) continue;
    if (entity is Directory) {
      _copy(entity, Directory('${to.path}/$name'));
    } else if (entity is File) {
      entity.copySync('${to.path}/$name');
    }
  }
}

/// A copy of the package that one worker mutates and tests.
Future<Directory> _workspace(Directory root, int index, List<String> tests, String flutter) async {
  final Directory dir = Directory('${root.path}/w$index');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  for (final String name in <String>['lib', 'test', '.dart_tool']) {
    _copy(Directory(name), Directory('${dir.path}/$name'));
  }
  for (final String name in <String>['pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml', 'dart_test.yaml']) {
    File(name).copySync('${dir.path}/$name');
  }
  final StringBuffer all = StringBuffer("import 'package:flutter_test/flutter_test.dart';\n\n");
  for (int i = 0; i < tests.length; i++) {
    all.writeln("import '${tests[i]}' as t$i;");
  }
  all.writeln('\nvoid main() {');
  for (int i = 0; i < tests.length; i++) {
    all.writeln("  group('${tests[i]}', t$i.main);");
  }
  all.writeln('}');
  File('${dir.path}/test/all_test.dart').writeAsStringSync(all.toString());
  await Process.run(flutter, <String>['pub', 'get', '--offline'], workingDirectory: dir.path, runInShell: Platform.isWindows);
  return dir;
}

class _Run {
  _Run(this.exitCode, this.failed, this.passedNames, this.compiled, this.timedOut);

  final int exitCode;
  final List<String> failed;
  final List<String> passedNames;

  int get passed => passedNames.length;
  final bool compiled;
  final bool timedOut;
}

Future<void> _killTree(Process process) async {
  if (Platform.isWindows) {
    await Process.run('taskkill', <String>['/F', '/T', '/PID', '${process.pid}']);
  } else {
    await Process.run('pkill', <String>['-9', '-P', '${process.pid}']);
    process.kill(ProcessSignal.sigkill);
  }
}

/// Runs [target] in [dir] with the JSON reporter and collects the names of the failed tests.
Future<_Run> _test(String flutter, Directory dir, String target, Duration timeout) async {
  final Process process = await Process.start(
    flutter,
    <String>['test', '--no-pub', '--reporter', 'json', '--exclude-tags', 'stress', target],
    workingDirectory: dir.path,
    runInShell: Platform.isWindows,
  );
  final Map<int, String> names = <int, String>{};
  final List<String> failed = <String>[];
  final List<String> passed = <String>[];
  bool compiled = false;
  final Future<void> out = process.stdout.transform(utf8.decoder).transform(const LineSplitter()).forEach((String line) {
    if (!line.startsWith('{')) return;
    final Object? event;
    try {
      event = jsonDecode(line);
    } on FormatException {
      return;
    }
    if (event is! Map<String, dynamic>) return;
    switch (event['type']) {
      case 'testStart':
        final Map<String, dynamic> test = event['test'] as Map<String, dynamic>;
        names[test['id'] as int] = test['name'] as String;
        if (!(test['name'] as String).startsWith('loading ')) compiled = true;
      case 'testDone':
        if (event['hidden'] == true || event['skipped'] == true) return;
        final String name = names[event['testID'] as int] ?? '?';
        if (event['result'] == 'success') {
          passed.add(name);
        } else {
          failed.add(name);
        }
    }
  });
  final Future<void> err = process.stderr.drain<void>();
  bool timedOut = false;
  final int code = await process.exitCode.timeout(
    timeout,
    onTimeout: () async {
      timedOut = true;
      await _killTree(process);
      return -1;
    },
  );
  await Future.wait(<Future<void>>[out, err]).timeout(const Duration(seconds: 10), onTimeout: () => <void>[]);
  return _Run(code, failed, passed, compiled, timedOut);
}

Future<void> _runMutant(String flutter, Directory dir, _Mutant mutant, Duration timeout, bool hasGolden) async {
  final File file = File('${dir.path}/${mutant.file}');
  final List<String> lines = file.readAsLinesSync();
  final String original = lines[mutant.line - 1];
  if (original != mutant.before) {
    mutant.status = 'stale';
    return;
  }
  final String source = file.readAsStringSync();
  lines[mutant.line - 1] = mutant.after;
  file.writeAsStringSync('${lines.join('\n')}\n');
  try {
    final _Run run = await _test(flutter, dir, 'test/all_test.dart', timeout);
    if (run.timedOut) {
      mutant
        ..status = 'killed'
        ..killedBy = <String>['(timeout)'];
    } else if (!run.compiled) {
      mutant.status = 'invalid';
    } else if (run.failed.isNotEmpty) {
      mutant
        ..status = 'killed'
        ..killedBy = run.failed.map((String n) => n.replaceFirst(RegExp(r'^loading [^ ]*all_test\.dart$'), '(load)')).toList();
    } else if (hasGolden) {
      final _Run golden = await _test(flutter, dir, 'test/golden', timeout);
      if (golden.failed.isNotEmpty || golden.timedOut) {
        mutant
          ..status = 'killed'
          ..killedBy = <String>['(golden)'];
      } else {
        mutant.status = 'survived';
      }
    } else {
      mutant.status = 'survived';
    }
  } finally {
    file.writeAsStringSync(source);
  }
}

// ---------------------------------------------------------------------------------------------
// Report

String _short(String name) => name.length > 160 ? '${name.substring(0, 157)}...' : name;

void _report(List<_Mutant> mutants, List<String> allTests, Duration took) {
  final Map<String, int> statuses = <String, int>{};
  for (final _Mutant m in mutants) {
    statuses[m.status] = (statuses[m.status] ?? 0) + 1;
  }
  final int killed = statuses['killed'] ?? 0;
  final int survived = statuses['survived'] ?? 0;
  final Map<String, int> kills = <String, int>{for (final String t in allTests) t: 0};
  final Map<String, int> unique = <String, int>{};
  for (final _Mutant m in mutants.where((_Mutant m) => m.status == 'killed')) {
    for (final String t in m.killedBy) {
      kills[t] = (kills[t] ?? 0) + 1;
    }
    if (m.killedBy.length == 1) unique[m.killedBy.single] = (unique[m.killedBy.single] ?? 0) + 1;
  }
  final List<String> idle = kills.entries.where((MapEntry<String, int> e) => e.value == 0).map((MapEntry<String, int> e) => e.key).toList()..sort();
  final Map<String, int> idleByFile = <String, int>{};
  for (final String t in idle) {
    final String file = t.split(' ').first;
    idleByFile[file] = (idleByFile[file] ?? 0) + 1;
  }
  final StringBuffer md = StringBuffer()
    ..writeln('# Mutation report')
    ..writeln()
    ..writeln('${mutants.length} mutants in ${took.inMinutes} min: $killed killed, $survived survived, ${statuses['invalid'] ?? 0} did not compile, ${statuses['stale'] ?? 0} stale.')
    ..writeln('Score: ${killed + survived == 0 ? 0 : (100 * killed / (killed + survived)).toStringAsFixed(1)} % of the mutants that compiled.')
    ..writeln()
    ..writeln('## Survived')
    ..writeln()
    ..writeln('No test noticed these changes.')
    ..writeln();
  final List<_Mutant> alive = mutants.where((_Mutant m) => m.status == 'survived').toList()..sort((_Mutant a, _Mutant b) => a.file == b.file ? a.line - b.line : a.file.compareTo(b.file));
  for (final _Mutant m in alive) {
    md.writeln('- `${m.file.replaceFirst('lib/src/', '')}:${m.line}` (${m.rule}): `${m.before.trim()}` → `${m.after.trim()}`');
  }
  md
    ..writeln()
    ..writeln('## Tests that caught nothing')
    ..writeln()
    ..writeln(
      '${idle.length} of ${allTests.length} tests failed for none of the mutants. Such a test is either missing an assertion, or it covers code this sample did not mutate: read it before removing it.',
    )
    ..writeln();
  for (final MapEntry<String, int> e in idleByFile.entries.toList()..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value - a.value)) {
    md.writeln('- `${e.key}`: ${e.value}');
  }
  md
    ..writeln()
    ..writeln('<details><summary>All of them</summary>')
    ..writeln();
  for (final String t in idle) {
    md.writeln('- ${_short(t)}');
  }
  md
    ..writeln()
    ..writeln('</details>')
    ..writeln()
    ..writeln('## Tests that alone caught a mutant')
    ..writeln();
  for (final MapEntry<String, int> e in unique.entries.toList()..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value - a.value)) {
    md.writeln('- ${e.value}: ${_short(e.key)}');
  }
  File('$_outDir/report.md').writeAsStringSync(md.toString());
  File('$_outDir/tests.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(<String, dynamic>{'kills': kills, 'unique': unique}));
}

// ---------------------------------------------------------------------------------------------

Future<void> main(List<String> args) async {
  final _Options options = _parse(args);
  final List<_Mutant> mutants;
  if (options.retest != null) {
    final List<dynamic> previous = jsonDecode(File(options.retest!).readAsStringSync()) as List<dynamic>;
    mutants = previous.cast<Map<String, dynamic>>().map(_Mutant.fromJson).toList();
    final Set<String> alive = previous
        .cast<Map<String, dynamic>>()
        .where((Map<String, dynamic> m) => m['status'] == 'survived')
        .map((Map<String, dynamic> m) => '${m['file']}:${m['line']}:${m['after']}')
        .toSet();
    mutants.retainWhere((_Mutant m) => alive.contains('${m.file}:${m.line}:${m.after}'));
  } else {
    final List<_Mutant> all = _candidates(options.files);
    stdout.writeln('${all.length} candidates in lib/src.');
    if (options.list) return;
    mutants = _sample(all, options.count, options.seed);
  }
  stdout.writeln('Testing ${mutants.length} mutants with ${options.workers} workers.');

  final String flutter = _flutter();
  final List<String> tests = _testFiles();
  final Directory root = Directory('${Directory.systemTemp.path}/fluent_bar_mutation');
  Directory(_outDir).createSync(recursive: true);
  final bool hasGolden = Platform.isWindows && Directory('test/golden').existsSync();

  final Stopwatch clock = Stopwatch()..start();
  final Directory first = await _workspace(root, 0, tests, flutter);
  final _Run baseline = await _test(flutter, first, 'test/all_test.dart', const Duration(minutes: 20));
  if (baseline.failed.isNotEmpty || !baseline.compiled) {
    stderr.writeln('The suite fails without mutants: ${baseline.failed.take(5).join(', ')}');
    exit(1);
  }
  final Duration timeout = Duration(seconds: max(120, clock.elapsed.inSeconds * 3));
  stdout.writeln('Baseline: ${baseline.passed} tests in ${clock.elapsed.inSeconds} s; a mutant gets ${timeout.inSeconds} s.');

  final List<_Mutant> queue = List<_Mutant>.of(mutants);
  int done = 0;
  Future<void> worker(int index) async {
    final Directory dir = index == 0 ? first : await _workspace(root, index, tests, flutter);
    while (queue.isNotEmpty) {
      final _Mutant mutant = queue.removeLast();
      await _runMutant(flutter, dir, mutant, timeout, hasGolden);
      done++;
      stdout.writeln('[$done/${mutants.length}] ${mutant.status.padRight(8)} ${mutant.file.replaceFirst('lib/src/', '')}:${mutant.line} ${mutant.rule}');
      File('$_outDir/results.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(mutants.map((_Mutant m) => m.toJson()).toList()));
    }
  }

  await Future.wait(<Future<void>>[for (int i = 0; i < options.workers; i++) worker(i)]);
  _report(mutants, baseline.passedNames, clock.elapsed);
  stdout.writeln('Report: $_outDir/report.md');
}
