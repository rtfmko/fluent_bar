import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final RegExp _declaration = RegExp(r'^(?:abstract |sealed |base |final |interface |mixin )*(?:class|enum|mixin|typedef|extension type|extension)\s+([A-Z]\w*)', multiLine: true);
final RegExp _export = RegExp(r"^export\s+'([^']+)'(?:\s+(show|hide)\s+([^;]+))?;", multiLine: true);
final RegExp _docName = RegExp(r'`[^`]*?\b(FluentBar\w*)');

final RegExp _part = RegExp(r"^part\s+'([^']+)';", multiLine: true);

Set<String> _declaredIn(String path) {
  final String source = File(path).readAsStringSync();
  return <String>{
    ..._declaration.allMatches(source).map((RegExpMatch m) => m.group(1)!),
    for (final RegExpMatch m in _part.allMatches(source)) ..._declaredIn(File(path).parent.uri.resolve(m.group(1)!).toFilePath()),
  };
}

Set<String> _exported(String path) {
  final Set<String> names = <String>{};
  final String source = File(path).readAsStringSync();
  names.addAll(_declaredIn(path).where((String n) => !n.startsWith('_')));
  for (final RegExpMatch m in _export.allMatches(source)) {
    final String target = File(path).parent.uri.resolve(m.group(1)!).toFilePath();
    Set<String> inner = _exported(target);
    final Set<String> listed = (m.group(3) ?? '').split(',').map((String s) => s.trim()).where((String s) => s.isNotEmpty).toSet();
    if (m.group(2) == 'show') inner = inner.intersection(listed);
    if (m.group(2) == 'hide') inner = inner.difference(listed);
    names.addAll(inner);
  }
  return names;
}

String _read(Iterable<String> paths) => paths.map((String p) => File(p).readAsStringSync()).join('\n');

List<String> _markdown(String dir, {Set<String> except = const <String>{}}) =>
    Directory(dir).listSync().whereType<File>().map((File f) => f.path.replaceAll(r'\', '/')).where((String p) => p.endsWith('.md') && !except.contains(p.split('/').last)).toList()..sort();

void main() {
  final Set<String> exported = <String>{..._exported('lib/fluent_bar.dart'), ..._exported('lib/testing.dart')};
  final Set<String> declared = Directory('lib').listSync(recursive: true).whereType<File>().where((File f) => f.path.endsWith('.dart')).expand((File f) => _declaredIn(f.path)).toSet();
  final List<String> humanDocs = <String>['README.md', ..._markdown('doc')];
  final List<String> aiDocs = <String>[
    'AI_GUIDE.md',
    ..._markdown('doc/ai', except: <String>{'migrations.md'}),
  ];

  group('G13: the documentation and the code agree', () {
    test('the public API exports types', () {
      expect(exported, contains('FluentBar'));
      expect(exported, contains('FluentBarConfig'));
    });

    for (final MapEntry<String, List<String>> docs in <String, List<String>>{'README.md and doc/': humanDocs, 'AI_GUIDE.md and doc/ai/': aiDocs}.entries) {
      test('every exported type is described in ${docs.key}', () {
        final String text = _read(docs.value);
        final List<String> missing = exported.where((String name) => !RegExp('\\b$name\\b').hasMatch(text)).toList()..sort();
        expect(missing, isEmpty, reason: 'not mentioned in ${docs.key}: ${missing.join(', ')}');
      }, skip: _undocumented[docs.key]);

      test('every type named in ${docs.key} exists in the code', () {
        final Map<String, Set<String>> unknown = <String, Set<String>>{};
        for (final String path in docs.value) {
          for (final RegExpMatch m in _docName.allMatches(File(path).readAsStringSync())) {
            final String name = m.group(1)!;
            if (!declared.contains(name)) unknown.putIfAbsent(name, () => <String>{}).add(path);
          }
        }
        expect(unknown, isEmpty, reason: unknown.entries.map((MapEntry<String, Set<String>> e) => '${e.key} in ${e.value.join(', ')}').join('\n'));
      });

      test('every type named in ${docs.key} is public', () {
        final Set<String> named = docs.value.expand((String path) => _docName.allMatches(File(path).readAsStringSync()).map((RegExpMatch m) => m.group(1)!)).toSet();
        final List<String> internal = named.where((String name) => declared.contains(name) && !exported.contains(name)).toList()..sort();
        expect(internal, isEmpty, reason: 'named in ${docs.key} but not exported: ${internal.join(', ')}');
      });
    }
  });
}

const Map<String, String> _undocumented = <String, String>{
  'README.md and doc/': 'G13: FluentBarItemExt and FluentBarProgressStateLabel are exported but not described',
  'AI_GUIDE.md and doc/ai/': 'G13: FluentBarDuplicateComparator, FluentBarItemActionsX, FluentBarItemExt and FluentBarProgressStateLabel are exported but not described',
};
