import 'package:fluent_bar/fluent_bar.dart';
import 'package:fluent_bar/src/widgets/fluent_bar_indicator.dart' show FluentBarLineIndicator;
import 'package:fluent_bar/testing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const Color _title = Color(0xFF110000);
const Color _message = Color(0xFF220000);
const Color _action = Color(0xFF330000);
const Color _icon = Color(0xFF440000);
const Color _close = Color(0xFF550000);
const Color _background = Color(0xFF660000);
const Color _progress = Color(0xFF770000);
const Color _barIcon = Color(0xFF880000);
const IconData _glyph = IconData(0x41);
const IconData _closeGlyph = IconData(0x42);
const IconData _successGlyph = IconData(0x43);

void main() {
  Future<void> pump(WidgetTester tester, FluentBarConfig config) async {
    FluentBarTester.reset();
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: FluentBarScope.builder(
          config: config,
          appTheme: (BuildContext context) => const FluentBarAppTheme(textStyle: TextStyle(fontFamily: 'Brand')),
        ),
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  TextStyle styleOf(WidgetTester tester, Finder finder) => tester.renderObject<RenderParagraph>(find.descendant(of: finder, matching: find.byType(RichText)).first).text.style!;

  Color? colorOf(WidgetTester tester, String text) => styleOf(tester, find.text(text)).color;

  Color? iconColorOf(WidgetTester tester, IconData icon) => styleOf(tester, find.byIcon(icon)).color;

  for (final MapEntry<String, FluentBarTheme> base in <String, FluentBarTheme>{
    'material': FluentBarTheme.material,
    'cupertino': FluentBarTheme.cupertino,
    'windows': FluentBarTheme.windows,
    'minimal': FluentBarTheme.minimal,
    'modern': FluentBarTheme.modern,
    'liquid glass': FluentBarTheme.liquidGlass,
  }.entries) {
    testWidgets('${base.key}: every color, icon and font the library picks can be set from outside, without a widget of your own', (WidgetTester tester) async {
      final FluentBarTheme theme = base.value.copyWith(
        titleStyle: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => const TextStyle(color: _title),
        messageStyle: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => const TextStyle(color: _message),
        actionStyle: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => const TextStyle(color: _action),
        iconColor: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => _icon,
        defaultIcon: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode, double? size) => const Icon(_glyph),
        closeIcon: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => const Icon(_closeGlyph),
        closeIconColor: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => _close,
      );
      await pump(
        tester,
        FluentBarConfig(
          defaultTheme: theme,
          defaultTransitionDuration: Duration.zero,
          defaultProgressTheme: const FluentBarProgressTheme(successIcon: Icon(_successGlyph)),
        ),
      );

      FluentBar.info<void>('Message', title: 'Title', id: 'a').persistent().withCloseButton().withBackground(_background).withAction('Action', onPressed: (_, _) {}).show();
      await settle(tester);

      expect(colorOf(tester, 'Title'), _title);
      expect(colorOf(tester, 'Message'), _message);
      expect(colorOf(tester, 'Action'), _action);
      expect(styleOf(tester, find.text('Message')).fontFamily, 'Brand');
      expect(iconColorOf(tester, _glyph), _icon);
      expect(iconColorOf(tester, _closeGlyph), _close);
      final Iterable<BoxDecoration> decorations = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((DecoratedBox box) => box.decoration).whereType<BoxDecoration>();
      expect(decorations.map((BoxDecoration d) => d.color), contains(_background));

      final FluentBarEntry<void> loading = FluentBar.info<void>('Loading', id: 'b').atBottom().withLinearProgress(value: 0.5, color: _progress).show()!;
      await settle(tester);
      expect(tester.widget<FluentBarLineIndicator>(find.byType(FluentBarLineIndicator)).color, _progress);
      loading.completeProgress();
      await settle(tester);
      expect(find.byIcon(_successGlyph), findsOneWidget);

      FluentBar.info<void>('Own icon', id: 'c').atBottom().withIcon(const Icon(_glyph), color: _barIcon).force();
      await settle(tester);
      final Set<Color?> glyphColors = find.byIcon(_glyph).evaluate().map((Element icon) => styleOf(tester, find.byWidget(icon.widget)).color).toSet();
      expect(glyphColors, <Color>{_icon, _barIcon});

      FluentBarTester.reset();
      await tester.pump();
    });
  }
}
