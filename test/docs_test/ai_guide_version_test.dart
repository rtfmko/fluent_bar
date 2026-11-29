import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final String version = RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1)!;

  String head(File file) => file.readAsLinesSync().take(12).join('\n');

  test('AI_GUIDE.md names the version of the package', () {
    expect(head(File('AI_GUIDE.md')), contains('Version: $version.'));
  });

  test('every file in doc/ai names the version of the package', () {
    final List<File> files = Directory('doc/ai').listSync().whereType<File>().where((File f) => f.path.endsWith('.md')).toList();

    expect(files, isNotEmpty);
    for (final File file in files) {
      expect(head(file), contains('Version: $version.'), reason: file.path);
    }
  });

  List<File> skillFiles() => Directory('skills').listSync(recursive: true).whereType<File>().where((File f) => f.path.replaceAll(r'\', '/').endsWith('/SKILL.md')).toList();

  test('every skill names the version of the package', () {
    final List<File> files = skillFiles();

    expect(files, isNotEmpty);
    for (final File file in files) {
      expect(file.readAsLinesSync().take(8), contains('Version: $version'), reason: file.path);
    }
  });

  test('every skill has a name equal to its folder, starting with fluent_bar-, and a description', () {
    for (final File file in skillFiles()) {
      final String folder = file.parent.path.replaceAll(r'\', '/').split('/').last;
      final String text = file.readAsStringSync().replaceAll('\r\n', '\n');
      final String? frontmatter = RegExp(r'^---\n(.*?)\n---\n', dotAll: true).firstMatch(text)?.group(1);

      expect(frontmatter, isNotNull, reason: file.path);
      expect(RegExp(r'^name: (.+)$', multiLine: true).firstMatch(frontmatter!)?.group(1), folder, reason: file.path);
      expect(folder, startsWith('fluent_bar-'), reason: file.path);
      expect(RegExp(r'^description: (.{20,})$', multiLine: true).hasMatch(frontmatter), isTrue, reason: file.path);
      expect(text.split('\n').length, lessThan(500), reason: file.path);
    }
  });
}
