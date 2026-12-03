// ignore_for_file: deprecated_member_use
import 'package:cupertino_ui/cupertino_ui.dart' as new_cupertino;
import 'package:fluent_bar/fluent_bar.dart';
import 'package:fluent_bar/testing.dart';
import 'package:flutter/cupertino.dart' as old_cupertino;
import 'package:flutter/material.dart' as old_material;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as new_material;

class _SpyTheme extends FluentBarTheme {
  _SpyTheme();

  bool? isDark;

  @override
  BoxDecoration boxDecoration(BuildContext context, FluentBarType type, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) {
    isDark = isDarkMode(context, type, themeMode: themeMode);
    return const BoxDecoration();
  }

  @override
  TextStyle titleStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle();

  @override
  TextStyle messageStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle();
}

typedef _App = Widget Function(Brightness brightness, TransitionBuilder builder);

final Map<String, _App> _apps = <String, _App>{
  'MaterialApp of the SDK': (Brightness brightness, TransitionBuilder builder) => old_material.MaterialApp(
    theme: old_material.ThemeData(brightness: brightness, fontFamily: 'Brand'),
    themeAnimationDuration: Duration.zero,
    builder: builder,
    home: const SizedBox(),
  ),
  'MaterialApp of material_ui': (Brightness brightness, TransitionBuilder builder) => new_material.MaterialApp(
    theme: new_material.ThemeData(brightness: brightness, fontFamily: 'Brand'),
    themeAnimationDuration: Duration.zero,
    builder: builder,
    home: const SizedBox(),
  ),
  'MaterialApp of material_ui with the bridge': (Brightness brightness, TransitionBuilder builder) => new_material.MaterialApp(
    theme: new_material.ThemeData(brightness: brightness, fontFamily: 'Brand'),
    themeAnimationDuration: Duration.zero,
    builder: (BuildContext context, Widget? child) => new_material.MaterialUiCompatibilityBridge(child: builder(context, child)),
    home: const SizedBox(),
  ),
  'CupertinoApp of the SDK': (Brightness brightness, TransitionBuilder builder) => old_cupertino.CupertinoApp(
    theme: old_cupertino.CupertinoThemeData(brightness: brightness),
    builder: builder,
    home: const SizedBox(),
  ),
  'CupertinoApp of cupertino_ui': (Brightness brightness, TransitionBuilder builder) => new_cupertino.CupertinoApp(
    theme: new_cupertino.CupertinoThemeData(brightness: brightness),
    builder: builder,
    home: const SizedBox(),
  ),
  'material_ui Theme inside a CupertinoApp of cupertino_ui': (Brightness brightness, TransitionBuilder builder) => new_cupertino.CupertinoApp(
    theme: new_cupertino.CupertinoThemeData(brightness: brightness),
    builder: (BuildContext context, Widget? child) => new_material.Theme(
      data: new_material.ThemeData(brightness: brightness == Brightness.dark ? Brightness.light : Brightness.dark),
      child: Builder(builder: (BuildContext context) => builder(context, child)),
    ),
    home: const SizedBox(),
  ),
};

void main() {
  late _SpyTheme spy;
  setUp(() => spy = _SpyTheme());
  tearDown(FluentBarTester.reset);

  _apps.forEach((String name, _App app) {
    for (final Brightness system in Brightness.values) {
      testWidgets('$name: a bar follows the app on a ${system.name} system', (WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = system;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final TransitionBuilder scope = FluentBarScope.builder(
          config: FluentBarConfig(defaultTheme: spy, defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero),
        );
        final List<bool?> seen = <bool?>[];

        await tester.pumpWidget(app(Brightness.light, scope));
        FluentBar.info<void>('hello').persistent().show();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        seen.add(spy.isDark);
        for (final Brightness brightness in <Brightness>[Brightness.dark, Brightness.light]) {
          await tester.pumpWidget(app(brightness, scope));
          await tester.pump(const Duration(milliseconds: 100));
          seen.add(spy.isDark);
        }
        expect(seen, <bool>[false, true, false]);

        if (name.startsWith('MaterialApp')) {
          expect(DefaultTextStyle.of(tester.element(find.text('hello'))).style.fontFamily, 'Brand');
        }
        FluentBarTester.reset();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  });

  testWidgets('appTheme can read a theme of material_ui', (WidgetTester tester) async {
    await tester.pumpWidget(
      new_material.Theme(
        data: new_material.ThemeData(brightness: Brightness.dark),
        child: old_material.MaterialApp(
          theme: old_material.ThemeData(brightness: Brightness.light),
          builder: FluentBarScope.builder(
            config: FluentBarConfig(defaultTheme: spy),
            appTheme: (BuildContext context) => FluentBarAppTheme(brightness: new_material.Theme.of(context).brightness),
          ),
          home: const SizedBox(),
        ),
      ),
    );
    FluentBar.info<void>('hello').persistent().show();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(spy.isDark, isTrue);
    FluentBarTester.reset();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
