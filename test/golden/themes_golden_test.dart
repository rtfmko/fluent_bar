@Tags(<String>['golden'])
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'golden_support.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  final Map<String, FluentBarTheme> themes = <String, FluentBarTheme>{
    'material': FluentBarTheme.material,
    'cupertino': FluentBarTheme.cupertino,
    'windows': FluentBarTheme.windows,
    'minimal': FluentBarTheme.minimal,
    'modern': FluentBarTheme.modern,
    'liquidGlass': FluentBarTheme.liquidGlass,
  };
  final Map<String, FluentBarType> types = <String, FluentBarType>{'info': FluentBarType.info, 'success': FluentBarType.success, 'warning': FluentBarType.warning, 'error': FluentBarType.error};

  group('Themes', () {
    for (final MapEntry<String, FluentBarTheme> theme in themes.entries) {
      for (final bool dark in <bool>[false, true]) {
        for (final MapEntry<String, FluentBarType> type in types.entries) {
          final String mode = dark ? 'dark' : 'light';
          testWidgets('the ${theme.key} theme draws a $mode ${type.key} bar with title, message and action', (WidgetTester tester) async {
            final FluentBarItem<void> item = typed(type.value, 'Your changes were saved to the cloud', title: 'Saved').withTheme(theme.value).withAction('Undo');
            await showGolden<void>(tester, harness, item, dark: dark);
            await expectGolden(tester, 'themes/${theme.key}_${mode}_${type.key}');
            harness.expectNoReports();
            await harness.cleanup(tester);
          });
        }
      }
    }
  });
}
