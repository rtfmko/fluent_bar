import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  Future<void> show(WidgetTester tester, FluentBarItem<void> item, {FluentBarConfig config = quickConfig, TargetPlatform? platform}) async {
    await harness.boot(
      tester,
      config: config,
      theme: ThemeData(platform: platform),
    );
    item.persistent().show();
    await harness.settle(tester);
    await harness.frames(tester);
  }

  TextStyle styleOf(WidgetTester tester, String text) => tester.widget<RichText>(find.descendant(of: find.text(text), matching: find.byType(RichText))).text.style!;

  group('the built-in theme', () {
    Future<void> expectTheme(WidgetTester tester, FluentBarTheme theme, {FluentBarThemeStyle? style, TargetPlatform? platform}) async {
      await show(
        tester,
        FluentBar.info<void>('message', title: 'title', id: 'bar'),
        config: quickConfig.copyWith(themeStyle: style),
        platform: platform,
      );
      final BuildContext context = tester.element(find.text('message'));
      final TextStyle title = theme.titleStyle(context, FluentBarType.info);
      final TextStyle message = theme.messageStyle(context, FluentBarType.info);
      expect((styleOf(tester, 'title').fontSize, styleOf(tester, 'title').color), (title.fontSize, title.color));
      expect((styleOf(tester, 'message').fontSize, styleOf(tester, 'message').color), (message.fontSize, message.color));

      final List<BorderRadius?> corners = tester
          .widgetList<DecoratedBox>(find.descendant(of: findBar('bar'), matching: find.byType(DecoratedBox)))
          .map((DecoratedBox box) => box.decoration)
          .whereType<BoxDecoration>()
          .map((BoxDecoration decoration) => decoration.borderRadius?.resolve(TextDirection.ltr))
          .toList();
      expect(corners, contains(theme.borderRadius(context, FluentBarType.info)));
      await harness.cleanup(tester);
    }

    const Map<TargetPlatform, FluentBarTheme> platforms = <TargetPlatform, FluentBarTheme>{
      TargetPlatform.android: FluentBarTheme.material,
      TargetPlatform.fuchsia: FluentBarTheme.material,
      TargetPlatform.linux: FluentBarTheme.material,
      TargetPlatform.iOS: FluentBarTheme.cupertino,
      TargetPlatform.macOS: FluentBarTheme.cupertino,
      TargetPlatform.windows: FluentBarTheme.windows,
    };
    platforms.forEach((TargetPlatform platform, FluentBarTheme theme) {
      testWidgets('follows the platform: ${platform.name}', (WidgetTester tester) => expectTheme(tester, theme, platform: platform));
    });

    const Map<FluentBarThemeStyle, FluentBarTheme> styles = <FluentBarThemeStyle, FluentBarTheme>{
      FluentBarThemeStyle.material: FluentBarTheme.material,
      FluentBarThemeStyle.cupertino: FluentBarTheme.cupertino,
      FluentBarThemeStyle.windows: FluentBarTheme.windows,
    };
    styles.forEach((FluentBarThemeStyle style, FluentBarTheme theme) {
      for (final TargetPlatform platform in <TargetPlatform>[TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.windows]) {
        testWidgets('${style.name} is used on ${platform.name} when asked for', (WidgetTester tester) => expectTheme(tester, theme, style: style, platform: platform));
      }
    });
  });

  group('a progress sits', () {
    Future<(Rect, Rect, bool)> place(WidgetTester tester, FluentBarProgressPosition position) async {
      await show(tester, FluentBar.info<void>('message').withLinearProgress(value: 0.5, position: position, showText: false));
      final bool hasIcon = find.byIcon(FluentBarIcons.info).evaluate().isNotEmpty;
      final (Rect, Rect, bool) result = (tester.getRect(find.byType(FluentBarTaskProgressWidget)), tester.getRect(find.text('message')), hasIcon);
      await harness.cleanup(tester);
      return result;
    }

    testWidgets('above the text at the top', (WidgetTester tester) async {
      final (Rect progress, Rect text, bool hasIcon) = await place(tester, FluentBarProgressPosition.top);
      expect(progress.bottom, lessThanOrEqualTo(text.top));
      expect(progress.width, greaterThan(text.width));
      expect(hasIcon, isTrue);
    });

    testWidgets('under the text at the bottom', (WidgetTester tester) async {
      final (Rect progress, Rect text, bool hasIcon) = await place(tester, FluentBarProgressPosition.bottom);
      expect(progress.top, greaterThanOrEqualTo(text.bottom));
      expect(hasIcon, isTrue);
    });

    testWidgets('before the icon at the start', (WidgetTester tester) async {
      final (Rect progress, Rect text, bool hasIcon) = await place(tester, FluentBarProgressPosition.start);
      expect(progress.right, lessThan(text.left));
      expect(hasIcon, isTrue);
    });

    testWidgets('after the text at the end', (WidgetTester tester) async {
      final (Rect progress, Rect text, bool hasIcon) = await place(tester, FluentBarProgressPosition.end);
      expect(progress.left, greaterThanOrEqualTo(text.right));
      expect(hasIcon, isTrue);
    });

    testWidgets('in place of the icon', (WidgetTester tester) async {
      final (Rect progress, Rect text, bool hasIcon) = await place(tester, FluentBarProgressPosition.replaceIcon);
      expect(progress.right, lessThan(text.left));
      expect(hasIcon, isFalse);
    });
  });

  group('the countdown line', () {
    testWidgets('is drawn only when asked for, at the asked edge, and runs out', (WidgetTester tester) async {
      for (final FluentBarTimeoutBarPosition position in FluentBarTimeoutBarPosition.values) {
        await harness.boot(tester);
        FluentBar.info<void>('message', id: 'bar').withDuration(const Duration(seconds: 4)).withTimeoutBar(position: position).show();
        await harness.settle(tester);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();

        final Rect line = tester.getRect(find.byType(FluentBarLineIndicator));
        final Rect text = tester.getRect(find.text('message'));
        position == FluentBarTimeoutBarPosition.top ? expect(line.bottom, lessThanOrEqualTo(text.top)) : expect(line.top, greaterThanOrEqualTo(text.bottom));
        final double early = tester.widget<FluentBarLineIndicator>(find.byType(FluentBarLineIndicator)).value!;
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        final double late = tester.widget<FluentBarLineIndicator>(find.byType(FluentBarLineIndicator)).value!;
        expect(early, closeTo(0.75, 0.05));
        expect(late, closeTo(0.25, 0.05));
        await harness.cleanup(tester);
      }

      await harness.boot(tester);
      FluentBar.info<void>('message').withDuration(const Duration(seconds: 4)).show();
      await harness.settle(tester);
      expect(find.byType(FluentBarLineIndicator), findsNothing);
      await harness.cleanup(tester);
    });
  });

  testWidgets('the title is above the message, and no title takes no room', (WidgetTester tester) async {
    await show(tester, FluentBar.info<void>('message', title: 'title', id: 'bar'));
    expect(tester.getRect(find.text('title')).bottom, lessThanOrEqualTo(tester.getRect(find.text('message')).top));
    expect(tester.getRect(find.text('title')).left, tester.getRect(find.text('message')).left);
    final double tall = barChromeRect(tester, 'bar').height;
    await harness.cleanup(tester);

    await show(tester, FluentBar.info<void>('message', id: 'bar'));
    expect(find.text('title'), findsNothing);
    expect(barChromeRect(tester, 'bar').height, lessThan(tall));
    await harness.cleanup(tester);
  });
}
