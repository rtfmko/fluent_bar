import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final RegExp _deprecated = RegExp(r"@Deprecated\('([^']*)'\)\s*([^;{=,]*)");
final RegExp _functionType = RegExp(r'Function\([^()]*\)\??');

Set<String> _deprecatedNames() {
  final Set<String> names = <String>{};
  for (final File file in Directory('lib').listSync(recursive: true).whereType<File>().where((File f) => f.path.endsWith('.dart'))) {
    for (final RegExpMatch match in _deprecated.allMatches(file.readAsStringSync().replaceAll(_functionType, ''))) {
      final String declaration = match.group(2)!.replaceAll(RegExp(r'<[^()]*?>'), '').split('(').first.trim();
      names.add(declaration.split(RegExp(r'\s+')).last.replaceAll(RegExp(r'[^A-Za-z_]'), ''));
    }
  }
  return names;
}

void main() {
  final String migrations = File('doc/ai/migrations.md').readAsStringSync();
  final String table = migrations.substring(0, migrations.indexOf('## Coming in 2.0'));

  test('the deprecated members are found', () {
    expect(
      _deprecatedNames(),
      containsAll(<String>[
        'future',
        'mainQueue',
        'dismissAndClear',
        'FluentBarActions',
        'left',
        'clearTopInset',
        'updateBehavior',
        'overlayState',
        'haptic',
        'isForce',
        'actionsConstraints',
        'newPriority',
        'SmartQueueStrategy',
      ]),
    );
  });

  test('every deprecated member has a row in the migrations, the migration skill and the reference', () {
    final String skill = File('skills/fluent_bar-migration/SKILL.md').readAsStringSync();
    final String reference = File('doc/reference.md').readAsStringSync().split('## Deprecated names').last;
    for (final String name in _deprecatedNames()) {
      final RegExp word = RegExp('\\b$name\\b');
      expect(table, matches(word), reason: 'doc/ai/migrations.md: $name');
      expect(skill, matches(word), reason: 'the migration skill: $name');
      expect(reference, matches(word), reason: 'doc/reference.md: $name');
    }
  });

  test('every deprecation says what to use', () {
    for (final File file in Directory('lib').listSync(recursive: true).whereType<File>().where((File f) => f.path.endsWith('.dart'))) {
      for (final RegExpMatch match in RegExp(r"@Deprecated\('([^']*)'\)").allMatches(file.readAsStringSync())) {
        expect(match.group(1), startsWith('Use '), reason: file.path);
      }
    }
  });

  test('the examples in the code and the demo do not use deprecated names', () {
    const Map<String, String> old = <String, String>{
      'dismissAndClear': r'FluentBar\.dismissAndClear',
      'showItem': r'FluentBar\.showItem',
      'FluentBarActions': r'\bFluentBarActions\b',
      'future': r'FluentBar\.future\b',
      'defaultQueueStrategy': r'\bdefaultQueueStrategy:',
      'updateBehavior': r'\.updateBehavior\(',
      'updateAppearance': r'\.updateAppearance\(',
      'maxActionLines': r'\bmaxActionLines\b',
      'actions': r'\bactions: (const )?FluentBarAction\b',
      'clearActions': r'\bclearActions\b',
      'updateActions': r'\bupdateActions\b',
      'actionsConstraints': r'\bactionsConstraints\b',
      'isForce': r'\bisForce\b',
      'fallbackMessage': r'\bfallback(Message|Type)\b',
      'newPriority': r'\bnewPriority\b',
      'defaultShowIcons': r'\bdefaultShowIcons\b',
    };
    final Iterable<File> files = <String>['lib', 'example/lib'].expand((String dir) => Directory(dir).listSync(recursive: true)).whereType<File>().where((File f) => f.path.endsWith('.dart'));
    for (final File file in files) {
      final bool isDemo = file.path.startsWith('example');
      for (final String line in file.readAsLinesSync()) {
        if (!isDemo && !line.trimLeft().startsWith('///')) continue;
        if (line.contains('Deprecated:')) continue;
        for (final MapEntry<String, String> entry in old.entries) {
          expect(line, isNot(matches(RegExp(entry.value))), reason: '${file.path}: ${entry.key}');
        }
      }
    }
  });
}
