import 'package:fluent_bar/fluent_bar.dart';
import 'package:fluent_bar/src/widgets/fluent_bar_indicator.dart' show FluentBarLineIndicator;
import 'package:fluent_bar/testing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const Color _config = Color(0xFF110000);
const Color _type = Color(0xFF220000);
const Color _bar = Color(0xFF330000);

class _BrokenStyleType extends FluentBarType {
  const _BrokenStyleType();

  @override
  TextStyle? get titleStyle => throw StateError('titleStyle failed');

  @override
  Color? get iconColor => throw StateError('iconColor failed');
}

void main() {
  tearDown(FluentBarTester.reset);

  Future<void> pump(WidgetTester tester, {FluentBarConfig config = const FluentBarConfig()}) async {
    FluentBarTester.reset();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: FluentBarScope.builder(
          config: config.copyWith(defaultTheme: FluentBarTheme.material, defaultTransitionDuration: Duration.zero),
        ),
      ),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  TextStyle styleOf(WidgetTester tester, Finder finder) => tester.renderObject<RenderParagraph>(find.descendant(of: finder, matching: find.byType(RichText)).first).text.style!;

  TextStyle textStyle(WidgetTester tester, String text) => styleOf(tester, find.text(text));

  Color? iconColor(WidgetTester tester) => styleOf(tester, find.byType(Icon)).color;

  Future<void> showBar(WidgetTester tester, FluentBarType type, {FluentBarAppearance<void> appearance = const FluentBarAppearance<void>()}) async {
    FluentBar.custom<void>(type, 'Message', title: 'Title', id: 'bar').persistent().withAction('Action', onPressed: (_, _) {}).copyWith(appearance: appearance).show();
    await settle(tester);
  }

  testWidgets('text and icon take the style of the bar, then the type, then the config, and keep the rest of the theme', (WidgetTester tester) async {
    await pump(tester);
    await showBar(tester, FluentBarType.info);
    final TextStyle themeTitle = textStyle(tester, 'Title');
    final TextStyle themeMessage = textStyle(tester, 'Message');
    final TextStyle themeAction = textStyle(tester, 'Action');
    final Color? themeIcon = iconColor(tester);

    const FluentBarConfig config = FluentBarConfig(
      defaultIconColor: _config,
      defaultTitleStyle: TextStyle(color: _config),
      defaultMessageStyle: TextStyle(color: _config),
      defaultActionStyle: TextStyle(color: _config),
    );
    final FluentBarType type = FluentBarType.info.copyWith(
      iconColor: _type,
      titleStyle: const TextStyle(color: _type),
      messageStyle: const TextStyle(color: _type),
      actionStyle: const TextStyle(color: _type),
    );
    const FluentBarAppearance<void> bar = FluentBarAppearance<void>(
      iconColor: _bar,
      titleStyle: TextStyle(color: _bar),
      messageStyle: TextStyle(color: _bar),
      actionStyle: TextStyle(color: _bar),
    );

    for (final (FluentBarConfig levelConfig, FluentBarType levelType, FluentBarAppearance<void> levelBar, Color? expected) in <(FluentBarConfig, FluentBarType, FluentBarAppearance<void>, Color?)>[
      (const FluentBarConfig(), FluentBarType.info, const FluentBarAppearance<void>(), null),
      (config, FluentBarType.info, const FluentBarAppearance<void>(), _config),
      (config, type, const FluentBarAppearance<void>(), _type),
      (config, type, bar, _bar),
      (const FluentBarConfig(), type, const FluentBarAppearance<void>(), _type),
      (const FluentBarConfig(), FluentBarType.info, bar, _bar),
    ]) {
      await pump(tester, config: levelConfig);
      await showBar(tester, levelType, appearance: levelBar);

      final String reason = '$expected';
      expect(textStyle(tester, 'Title').color, expected ?? themeTitle.color, reason: reason);
      expect(textStyle(tester, 'Message').color, expected ?? themeMessage.color, reason: reason);
      expect(textStyle(tester, 'Action').color, expected ?? themeAction.color, reason: reason);
      expect(iconColor(tester), expected ?? themeIcon, reason: reason);
      expect(textStyle(tester, 'Title').fontSize, themeTitle.fontSize, reason: reason);
      expect(textStyle(tester, 'Title').fontWeight, themeTitle.fontWeight, reason: reason);
      expect(textStyle(tester, 'Message').fontSize, themeMessage.fontSize, reason: reason);
      expect(textStyle(tester, 'Action').fontWeight, themeAction.fontWeight, reason: reason);
    }
  });

  testWidgets('the styles of the levels are merged field by field', (WidgetTester tester) async {
    await pump(
      tester,
      config: const FluentBarConfig(defaultTitleStyle: TextStyle(color: _config, letterSpacing: 3)),
    );
    await showBar(
      tester,
      FluentBarType.info.copyWith(titleStyle: const TextStyle(fontStyle: FontStyle.italic, letterSpacing: 4)),
      appearance: const FluentBarAppearance<void>(titleStyle: TextStyle(decoration: TextDecoration.underline)),
    );

    final TextStyle title = textStyle(tester, 'Title');
    expect(title.color, _config);
    expect(title.fontStyle, FontStyle.italic);
    expect(title.letterSpacing, 4);
    expect(title.decoration, TextDecoration.underline);
  });

  testWidgets('a copy of a type merges its styles over the styles of the base type', (WidgetTester tester) async {
    final FluentBarType base = FluentBarType.info.copyWith(
      titleStyle: const TextStyle(color: _type, fontStyle: FontStyle.italic),
    );
    final FluentBarType copy = base.copyWith(titleStyle: const TextStyle(color: _bar));

    expect(copy.titleStyle!.color, _bar);
    expect(copy.titleStyle!.fontStyle, FontStyle.italic);
    expect(base.copyWith().titleStyle, base.titleStyle);
  });

  testWidgets('withIconColor changes the color and keeps the icon of the theme', (WidgetTester tester) async {
    await pump(tester);
    FluentBar.success<void>('Saved', id: 'plain').persistent().show();
    await settle(tester);
    final IconData? glyph = tester.widget<Icon>(find.byType(Icon)).icon;
    await pump(tester);

    FluentBar.success<void>('Saved', id: 'colored').persistent().withIconColor(_bar).show();
    await settle(tester);

    expect(tester.widget<Icon>(find.byType(Icon)).icon, glyph);
    expect(iconColor(tester), _bar);
  });

  testWidgets('withTextStyle sets only the styles it gets', (WidgetTester tester) async {
    await pump(tester);
    await showBar(tester, FluentBarType.info);
    final Color? themeMessage = textStyle(tester, 'Message').color;
    await pump(tester);

    FluentBar.info<void>('Message', title: 'Title', id: 'styled')
        .persistent()
        .withAction('Action', onPressed: (_, _) {})
        .withTextStyle(
          title: const TextStyle(color: _bar),
          action: const TextStyle(color: _type),
        )
        .show();
    await settle(tester);

    expect(textStyle(tester, 'Title').color, _bar);
    expect(textStyle(tester, 'Message').color, themeMessage);
    expect(textStyle(tester, 'Action').color, _type);
  });

  testWidgets('a visible bar takes a new text style and icon color in place', (WidgetTester tester) async {
    await pump(tester);
    final FluentBarEntry<void> entry = FluentBar.info<void>('Message', title: 'Title', id: 'live').persistent().show()!;
    await settle(tester);
    final Element title = find.text('Title').evaluate().single;

    entry.patchAppearance(
      (FluentBarAppearance<void> appearance) => appearance.copyWith(
        titleStyle: const TextStyle(color: _bar),
        iconColor: _bar,
      ),
    );
    await settle(tester);

    expect(textStyle(tester, 'Title').color, _bar);
    expect(iconColor(tester), _bar);
    expect(find.text('Title').evaluate().single, same(title));
  });

  testWidgets('a type whose style getters throw is reported and the bar takes the style of the theme', (WidgetTester tester) async {
    await pump(tester);
    await showBar(tester, FluentBarType.info);
    final Color? themeTitle = textStyle(tester, 'Title').color;
    final Color? themeIcon = iconColor(tester);

    await pump(tester);
    final List<FluentBarException> errors = <FluentBarException>[];
    FluentBar.addErrorHandler((FluentBarException error, StackTrace stackTrace) => errors.add(error));
    await showBar(tester, const _BrokenStyleType());

    expect(textStyle(tester, 'Title').color, themeTitle);
    expect(iconColor(tester), themeIcon);
    expect(errors.map((FluentBarException e) => e.type).toSet(), <FluentBarErrorType>{FluentBarErrorType.fluentBarType});
    expect(tester.takeException(), isNull);
  });

  testWidgets('the countdown line takes the color of the bar, then the type, then the config, then the theme', (WidgetTester tester) async {
    Color? lineColor() => tester.widget<FluentBarLineIndicator>(find.byType(FluentBarLineIndicator)).color;

    Future<Color?> shown(FluentBarConfig config, FluentBarType type, {Color? bar}) async {
      await pump(tester, config: config);
      FluentBar.custom<void>(type, 'Counting', id: 'line').withDuration(const Duration(seconds: 30)).withTimeoutBar(color: bar).show();
      await settle(tester);
      return lineColor();
    }

    final Color? themeColor = await shown(const FluentBarConfig(), FluentBarType.info);
    const FluentBarConfig config = FluentBarConfig(defaultTimeoutBarColor: _config);
    final FluentBarType type = FluentBarType.info.copyWith(timeoutBarColor: _type);

    expect(themeColor, isNotNull);
    expect(await shown(config, FluentBarType.info), _config);
    expect(await shown(config, type), _type);
    expect(await shown(config, type, bar: _bar), _bar);
    expect(await shown(const FluentBarConfig(), FluentBarType.info, bar: _bar), _bar);

    final FluentBarTheme themed = FluentBarTheme.material.copyWith(timeoutBarColor: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => _config);
    await pump(tester);
    FluentBar.info<void>('Counting', id: 'themed').withDuration(const Duration(seconds: 30)).withTimeoutBar().withTheme(themed).show();
    await settle(tester);
    expect(lineColor(), _config);
  });

  testWidgets('a visible countdown line takes a new color in place', (WidgetTester tester) async {
    await pump(tester);
    final FluentBarEntry<void> entry = FluentBar.info<void>('Counting', id: 'live_line').withDuration(const Duration(seconds: 30)).withTimeoutBar().show()!;
    await settle(tester);

    entry.patchAppearance((FluentBarAppearance<void> appearance) => appearance.copyWith(timeoutBarColor: _bar));
    await settle(tester);

    expect(tester.widget<FluentBarLineIndicator>(find.byType(FluentBarLineIndicator)).color, _bar);
  });

  test('the config keeps, replaces, clears and compares the new defaults', () {
    const FluentBarConfig config = FluentBarConfig(
      defaultTimeoutBarColor: _type,
      defaultIconColor: _config,
      defaultTitleStyle: TextStyle(color: _config),
      defaultMessageStyle: TextStyle(color: _type),
      defaultActionStyle: TextStyle(color: _bar),
    );

    expect(config.copyWith(), config);
    expect(config.copyWith().hashCode, config.hashCode);
    expect(config.copyWith(defaultIconColor: _bar).defaultIconColor, _bar);
    expect(config.copyWith(defaultTitleStyle: const TextStyle(color: _bar)), isNot(config));

    final FluentBarConfig cleared = config.copyWith(
      clearDefaultTimeoutBarColor: true,
      clearDefaultIconColor: true,
      clearDefaultTitleStyle: true,
      clearDefaultMessageStyle: true,
      clearDefaultActionStyle: true,
    );
    expect(cleared.defaultTimeoutBarColor, isNull);
    expect(cleared.defaultIconColor, isNull);
    expect(cleared.defaultTitleStyle, isNull);
    expect(cleared.defaultMessageStyle, isNull);
    expect(cleared.defaultActionStyle, isNull);
    expect(cleared, const FluentBarConfig());

    for (final FluentBarConfig changed in <FluentBarConfig>[
      config.copyWith(defaultTimeoutBarColor: _bar),
      config.copyWith(defaultIconColor: _type),
      config.copyWith(defaultTitleStyle: const TextStyle(color: _type)),
      config.copyWith(defaultMessageStyle: const TextStyle(color: _bar)),
      config.copyWith(defaultActionStyle: const TextStyle(color: _config)),
    ]) {
      expect(changed, isNot(config));
    }
  });

  test('the appearance keeps, replaces and compares the text styles', () {
    const FluentBarAppearance<void> appearance = FluentBarAppearance<void>(
      timeoutBarColor: _config,
      titleStyle: TextStyle(color: _bar),
      messageStyle: TextStyle(color: _type),
      actionStyle: TextStyle(color: _config),
    );

    expect(appearance.copyWith(), appearance);
    expect(appearance.copyWith().hashCode, appearance.hashCode);
    expect(appearance.copyWith(iconColor: _bar).titleStyle, appearance.titleStyle);
    for (final FluentBarAppearance<void> changed in <FluentBarAppearance<void>>[
      appearance.copyWith(timeoutBarColor: _bar),
      appearance.copyWith(titleStyle: const TextStyle(color: _type)),
      appearance.copyWith(messageStyle: const TextStyle(color: _bar)),
      appearance.copyWith(actionStyle: const TextStyle(color: _type)),
    ]) {
      expect(changed, isNot(appearance));
    }
  });
}
