import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

class _SpyTheme extends FluentBarTheme {
  _SpyTheme();

  bool? isDark;
  int builds = 0;

  @override
  BoxDecoration boxDecoration(BuildContext context, FluentBarType type, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) {
    builds++;
    isDark = isDarkMode(context, type, themeMode: themeMode);
    return const BoxDecoration();
  }

  @override
  TextStyle titleStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle();

  @override
  TextStyle messageStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle();
}

class _AppColors extends InheritedWidget {
  const _AppColors({required this.brightness, required super.child});

  final Brightness brightness;

  static Brightness of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_AppColors>()!.brightness;

  @override
  bool updateShouldNotify(_AppColors oldWidget) => brightness != oldWidget.brightness;
}

class _ThrowingTheme extends InheritedTheme {
  const _ThrowingTheme({required super.child});

  Object get theme => throw StateError('foreign');

  @override
  bool updateShouldNotify(_ThrowingTheme oldWidget) => false;

  @override
  Widget wrap(BuildContext context, Widget child) => _ThrowingTheme(child: child);
}

void main() {
  final FluentHarness harness = FluentHarness()..install();
  late _SpyTheme spy;
  setUp(() => spy = _SpyTheme());

  Future<void> pump(WidgetTester tester, Widget app) async {
    await tester.pumpWidget(app);
    await harness.settle(tester);
  }

  Widget material({Brightness brightness = Brightness.light, FluentBarAppTheme Function(BuildContext context)? appTheme, FluentBarConfig? config, String? fontFamily, Locale? locale}) => MaterialApp(
    theme: ThemeData(brightness: brightness, fontFamily: fontFamily),
    themeAnimationDuration: Duration.zero,
    locale: locale,
    supportedLocales: locale == null ? const <Locale>[Locale('en')] : <Locale>[locale],
    localizationsDelegates: _anyLocale,
    builder: FluentBarScope.builder(
      config: config ?? FluentBarConfig(defaultTheme: spy, defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero),
      appTheme: appTheme,
    ),
    home: const SizedBox(),
  );

  Future<void> show(WidgetTester tester, {FluentBarThemeMode? mode}) async {
    final FluentBarItem<void> item = FluentBar.info<void>('hello', id: 'hello').persistent().withCloseButton();
    (mode == null ? item : item.withThemeMode(mode)).show();
    await harness.settle(tester);
  }

  TextStyle textStyle(WidgetTester tester) => DefaultTextStyle.of(tester.element(find.text('hello'))).style;

  group('the brightness of the app', () {
    testWidgets('comes from appTheme before the theme found above the bar', (WidgetTester tester) async {
      await pump(tester, material(appTheme: (BuildContext context) => const FluentBarAppTheme(brightness: Brightness.dark)));
      await show(tester);
      expect(spy.isDark, isTrue);
      await harness.cleanup(tester);
    });

    testWidgets('is found when appTheme leaves it out', (WidgetTester tester) async {
      await pump(
        tester,
        material(
          brightness: Brightness.dark,
          appTheme: (BuildContext context) => const FluentBarAppTheme(closeButtonLabel: 'x'),
        ),
      );
      await show(tester);
      expect(spy.isDark, isTrue);
      await harness.cleanup(tester);
    });

    testWidgets('gives way to the theme mode of the bar', (WidgetTester tester) async {
      await pump(tester, material(appTheme: (BuildContext context) => const FluentBarAppTheme(brightness: Brightness.dark)));
      await show(tester, mode: FluentBarThemeMode.light);
      expect(spy.isDark, isFalse);
      await harness.cleanup(tester);
    });

    testWidgets('gives way to the theme mode of the config', (WidgetTester tester) async {
      await pump(
        tester,
        material(
          config: FluentBarConfig(defaultTheme: spy, defaultThemeMode: FluentBarThemeMode.light),
          appTheme: (BuildContext context) => const FluentBarAppTheme(brightness: Brightness.dark),
        ),
      );
      await show(tester);
      expect(spy.isDark, isFalse);
      await harness.cleanup(tester);
    });

    testWidgets('follows what appTheme depends on', (WidgetTester tester) async {
      Widget app(Brightness brightness) => _AppColors(
        brightness: brightness,
        child: material(appTheme: (BuildContext context) => FluentBarAppTheme(brightness: _AppColors.of(context))),
      );
      await pump(tester, app(Brightness.light));
      await show(tester);
      expect(spy.isDark, isFalse);

      await pump(tester, app(Brightness.dark));
      expect(spy.isDark, isTrue);
      await harness.cleanup(tester);
    });

    testWidgets('a new closure with an equal result does not rebuild the bar', (WidgetTester tester) async {
      final FluentBarConfig config = FluentBarConfig(defaultTheme: spy, defaultTransitionDuration: Duration.zero);
      late StateSetter rebuild;
      const Brightness brightness = Brightness.dark;
      await pump(
        tester,
        MaterialApp(
          home: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              rebuild = setState;
              return FluentBarScope(
                config: config,
                appTheme: (BuildContext context) => const FluentBarAppTheme(brightness: brightness),
                child: const SizedBox(),
              );
            },
          ),
        ),
      );
      await show(tester);
      await harness.frames(tester);
      final int before = spy.builds;

      rebuild(() {});
      await harness.frames(tester, count: 3);
      expect(spy.builds, before);
      await harness.cleanup(tester);
    });

    testWidgets('follows a Cupertino theme that gets a brightness later, and one that loses it', (WidgetTester tester) async {
      final Widget scope = FluentBarScope(
        config: FluentBarConfig(defaultTheme: spy, defaultTransitionDuration: Duration.zero),
        child: const SizedBox(),
      );
      Widget scoped(Brightness? brightness) => MediaQuery(
        data: const MediaQueryData(),
        child: CupertinoTheme(
          data: CupertinoThemeData(brightness: brightness),
          child: Directionality(textDirection: TextDirection.ltr, child: scope),
        ),
      );
      await tester.pumpWidget(scoped(null));
      await tester.pump();
      FluentBar.info<void>('hello', id: 'hello').persistent().show();
      await harness.settle(tester);
      expect(spy.isDark, isFalse);
      await tester.pumpWidget(scoped(Brightness.dark));
      await tester.pump();
      expect(spy.isDark, isTrue);
      await tester.pumpWidget(scoped(null));
      await tester.pump();
      expect(spy.isDark, isFalse);
      await harness.cleanup(tester);
    });

    testWidgets('a Cupertino theme of the app wins over a Material theme inside it', (WidgetTester tester) async {
      await pump(
        tester,
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.dark),
          builder: (BuildContext context, Widget? child) => Theme(
            data: ThemeData.light(),
            child: FluentBarScope(
              config: FluentBarConfig(defaultTheme: spy),
              child: child!,
            ),
          ),
          home: const SizedBox(),
        ),
      );
      await show(tester);
      expect(spy.isDark, isTrue);
      await harness.cleanup(tester);
    });

    testWidgets('follows the system without any theme', (WidgetTester tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pump(
        tester,
        WidgetsApp(
          color: const Color(0xFF000000),
          builder: (BuildContext context, Widget? child) => FluentBarScope(
            config: FluentBarConfig(defaultTheme: spy),
            child: const SizedBox(),
          ),
        ),
      );
      await show(tester);
      expect(spy.isDark, isTrue);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await harness.settle(tester);
      expect(spy.isDark, isFalse);
      await harness.cleanup(tester);
    });
  });

  testWidgets('a foreign theme that throws is passed by', (WidgetTester tester) async {
    await pump(
      tester,
      MaterialApp(
        theme: ThemeData.dark(),
        builder: (BuildContext context, Widget? child) => _ThrowingTheme(
          child: FluentBarScope(
            config: FluentBarConfig(defaultTheme: spy),
            child: child!,
          ),
        ),
        home: const SizedBox(),
      ),
    );
    await show(tester);
    expect(spy.isDark, isTrue);
    expect(tester.takeException(), isNull);
    harness.expectNoReports();
    await harness.cleanup(tester);
  });

  group('a broken appTheme', () {
    testWidgets('is reported once and the theme is found by the library', (WidgetTester tester) async {
      Widget app() => material(brightness: Brightness.dark, appTheme: (BuildContext context) => throw StateError('theme'));
      await pump(tester, app());
      await pump(tester, app());
      await show(tester);

      harness.expectReportedOnce(type: FluentBarErrorType.fluentBarTheme);
      expect(spy.isDark, isTrue);
      expect(tester.takeException(), isNull);
      await harness.cleanup(tester);
    });

    testWidgets('is reported again after it has worked', (WidgetTester tester) async {
      bool isBroken = true;
      Widget app() => material(appTheme: (BuildContext context) => isBroken ? throw StateError('theme') : const FluentBarAppTheme());
      await pump(tester, app());
      isBroken = false;
      await pump(tester, app());
      isBroken = true;
      await pump(tester, app());

      harness.expectReported(type: FluentBarErrorType.fluentBarTheme, count: 2);
      await harness.cleanup(tester);
    });
  });

  group('the text style', () {
    for (final Brightness brightness in Brightness.values) {
      for (final bool isCupertino in <bool>[true, false]) {
        testWidgets('without Material is the body text Material gave 1.1.0: ${isCupertino ? 'Cupertino app' : 'WidgetsApp'}, ${brightness.name}', (WidgetTester tester) async {
          TextStyle? before;
          TextStyle? now;
          Widget probe(BuildContext context) {
            before = Theme.of(context).textTheme.bodyMedium;
            now = FluentBarAppLook.textStyleOf(context);
            return const SizedBox();
          }

          await tester.pumpWidget(
            isCupertino
                ? CupertinoApp(
                    theme: CupertinoThemeData(brightness: brightness),
                    home: Builder(builder: probe),
                  )
                : MediaQuery(
                    data: MediaQueryData(platformBrightness: brightness),
                    child: WidgetsApp(
                      color: const Color(0xFF000000),
                      builder: (BuildContext context, Widget? child) => Builder(builder: probe),
                    ),
                  ),
          );

          expect(now!.color, isCupertino || brightness == Brightness.light ? before!.color : const Color(0xFFE6E0E9), reason: 'Material ignored a dark system without a theme');
          expect(now!.fontSize, before!.fontSize);
          expect(now!.letterSpacing, before!.letterSpacing);
          expect(now!.height, before!.height);
        });
      }
    }

    testWidgets('has the font of the Material theme', (WidgetTester tester) async {
      await pump(tester, material(fontFamily: 'Brand'));
      await show(tester);
      expect(textStyle(tester).fontFamily, 'Brand');
      await harness.cleanup(tester);
    });

    testWidgets('takes only the given fields from appTheme', (WidgetTester tester) async {
      await pump(
        tester,
        material(
          fontFamily: 'Brand',
          appTheme: (BuildContext context) => const FluentBarAppTheme(textStyle: TextStyle(fontFamily: 'Given')),
        ),
      );
      await show(tester);
      expect(textStyle(tester).fontFamily, 'Given');
      expect(textStyle(tester).height, 1.43);
      await harness.cleanup(tester);
    });

    for (final bool useMaterial3 in <bool>[true, false]) {
      for (final TargetPlatform platform in TargetPlatform.values) {
        testWidgets('is the body text of Material ${useMaterial3 ? 3 : 2} on ${platform.name}', (WidgetTester tester) async {
          late TextStyle expected;
          late TextStyle actual;
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(useMaterial3: useMaterial3, platform: platform),
              home: Builder(
                builder: (BuildContext context) {
                  expected = Theme.of(context).textTheme.bodyMedium!;
                  actual = FluentBarAppLook.textStyleOf(context);
                  return const SizedBox();
                },
              ),
            ),
          );
          expect(actual, expected.copyWith(debugLabel: actual.debugLabel));
        });
      }
    }

    for (final String language in <String>['en', 'ja', 'ar']) {
      testWidgets('has the geometry of the $language script', (WidgetTester tester) async {
        late TextStyle actual;
        late ThemeData theme;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: <Locale>[Locale(language)],
            localizationsDelegates: _anyLocale,
            theme: ThemeData(useMaterial3: false),
            home: Builder(
              builder: (BuildContext context) {
                actual = FluentBarAppLook.textStyleOf(context);
                theme = Theme.of(context);
                return const SizedBox();
              },
            ),
          ),
        );
        final ScriptCategory category = switch (language) {
          'ja' => ScriptCategory.dense,
          'ar' => ScriptCategory.tall,
          _ => ScriptCategory.englishLike,
        };
        final TextStyle geometry = theme.typography.geometryThemeFor(category).bodyMedium!;
        expect((actual.fontSize, actual.textBaseline), (geometry.fontSize, geometry.textBaseline));
      });
    }

    for (final Brightness brightness in Brightness.values) {
      testWidgets('is readable on a ${brightness.name} bar without a Material theme', (WidgetTester tester) async {
        late TextStyle style;
        await tester.pumpWidget(
          CupertinoApp(
            theme: CupertinoThemeData(brightness: brightness),
            home: Builder(
              builder: (BuildContext context) {
                style = FluentBarAppLook.textStyleOf(context);
                return const SizedBox();
              },
            ),
          ),
        );
        expect(style.color!.computeLuminance() > 0.5, brightness == Brightness.dark);
        expect(style.fontSize, 14);
      });
    }

    testWidgets('has the system font of the platform without a Material theme', (WidgetTester tester) async {
      final Map<TargetPlatform, String?> fonts = <TargetPlatform, String?>{};
      final Map<TargetPlatform, String?> expected = <TargetPlatform, String?>{};
      for (final TargetPlatform platform in TargetPlatform.values) {
        debugDefaultTargetPlatformOverride = platform;
        await tester.pumpWidget(
          Builder(
            key: ValueKey<TargetPlatform>(platform),
            builder: (BuildContext context) {
              fonts[platform] = FluentBarAppLook.textStyleOf(context).fontFamily;
              expected[platform] = ThemeData(platform: platform).textTheme.bodyMedium!.fontFamily;
              return const SizedBox();
            },
          ),
        );
      }
      debugDefaultTargetPlatformOverride = null;
      expect(fonts, expected);
    });
  });

  group('the platform', () {
    testWidgets('comes from appTheme, then from the Material theme, then from the system', (WidgetTester tester) async {
      Future<TargetPlatform> platformIn(Widget Function(Widget child) wrap) async {
        late TargetPlatform platform;
        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (BuildContext context) {
                platform = FluentBarAppLook.platformOf(context);
                return const SizedBox();
              },
            ),
          ),
        );
        return platform;
      }

      expect(
        await platformIn(
          (Widget child) => Theme(
            data: ThemeData(platform: TargetPlatform.windows),
            child: FluentBarAppThemeProvider(
              appTheme: (BuildContext context) => const FluentBarAppTheme(platform: TargetPlatform.iOS),
              child: child,
            ),
          ),
        ),
        TargetPlatform.iOS,
      );
      expect(
        await platformIn(
          (Widget child) => Theme(
            data: ThemeData(platform: TargetPlatform.windows),
            child: child,
          ),
        ),
        TargetPlatform.windows,
      );
      expect(await platformIn((Widget child) => child), TargetPlatform.android);
    });
  });

  group('the label of the close button', () {
    Future<String> labelIn(WidgetTester tester, {Locale? locale, String? config, String? given}) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pump(
        tester,
        material(
          locale: locale,
          config: FluentBarConfig(defaultTransitionDuration: Duration.zero, closeButtonLabel: config),
          appTheme: (BuildContext context) => FluentBarAppTheme(closeButtonLabel: given),
        ),
      );
      await show(tester);
      final String label = tester.getSemantics(find.byType(FluentBarCloseButton)).label;
      handle.dispose();
      await harness.cleanup(tester);
      return label;
    }

    testWidgets('comes from the config, then from appTheme, then from the language', (WidgetTester tester) async {
      expect(await labelIn(tester, locale: const Locale('ru'), config: 'config', given: 'given'), 'config');
      expect(await labelIn(tester, locale: const Locale('ru'), given: 'given'), 'given');
      expect(await labelIn(tester, locale: const Locale('ru')), 'Закрыть');
    });

    testWidgets('is the one of the Material localizations of the app, when it has them', (WidgetTester tester) async {
      Future<String> labelOf(LocalizationsDelegate<MaterialLocalizations> delegate) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await pump(
          tester,
          MaterialApp(
            locale: const Locale('de'),
            supportedLocales: const <Locale>[Locale('de')],
            localizationsDelegates: <LocalizationsDelegate<dynamic>>[delegate, ..._anyLocale],
            builder: FluentBarScope.builder(config: quickConfig),
            home: const SizedBox(),
          ),
        );
        await show(tester);
        final String label = tester.getSemantics(find.byType(FluentBarCloseButton)).label;
        handle.dispose();
        await harness.cleanup(tester);
        return label;
      }

      expect(await labelOf(const _OwnLabels('Weg damit')), 'Weg damit');
      expect(await labelOf(const _OwnLabels(null)), 'Schließen');
      harness.expectNoReports();
    });

    testWidgets('is translated, and English for an unknown language', (WidgetTester tester) async {
      final Map<Locale, String> labels = <Locale, String>{
        const Locale('en'): 'Close',
        const Locale('de', 'CH'): 'Schließen',
        const Locale('zh'): '关闭',
        const Locale('zh', 'TW'): '關閉',
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'): '關閉',
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'HK'): '关闭',
        const Locale('sr'): 'Затвори',
        const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'): 'Zatvori',
        const Locale('tlh'): 'Close',
      };
      for (final MapEntry<Locale, String> entry in labels.entries) {
        expect(await labelIn(tester, locale: entry.key), entry.value, reason: '${entry.key}');
      }
    });
  });

  testWidgets('a provider above a scope and above a navigator reaches the bars', (WidgetTester tester) async {
    FluentBarAppTheme dark(BuildContext context) => const FluentBarAppTheme(brightness: Brightness.dark);
    await pump(tester, FluentBarAppThemeProvider(appTheme: dark, child: material()));
    await show(tester);
    expect(spy.isDark, isTrue);
    await harness.cleanup(tester);

    spy.isDark = null;
    final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
    FluentBar.initialize(
      config: FluentBarConfig(defaultTheme: spy),
      navigatorKey: navigatorKey,
    );
    await pump(
      tester,
      MaterialApp(
        navigatorKey: navigatorKey,
        builder: (BuildContext context, Widget? child) => FluentBarAppThemeProvider(appTheme: dark, child: child!),
        home: const SizedBox(),
      ),
    );
    await show(tester);
    expect(spy.isDark, isTrue);
    await harness.cleanup(tester);
  });

  test('FluentBarAppTheme is compared by value', () {
    const FluentBarAppTheme theme = FluentBarAppTheme(brightness: Brightness.dark, textStyle: TextStyle(fontSize: 1), platform: TargetPlatform.iOS, closeButtonLabel: 'x');
    expect(theme, const FluentBarAppTheme(brightness: Brightness.dark, textStyle: TextStyle(fontSize: 1), platform: TargetPlatform.iOS, closeButtonLabel: 'x'));
    expect(theme.hashCode, const FluentBarAppTheme(brightness: Brightness.dark, textStyle: TextStyle(fontSize: 1), platform: TargetPlatform.iOS, closeButtonLabel: 'x').hashCode);
    expect(theme, isNot(const FluentBarAppTheme(brightness: Brightness.light, textStyle: TextStyle(fontSize: 1), platform: TargetPlatform.iOS, closeButtonLabel: 'x')));
    expect(theme, isNot(const FluentBarAppTheme(brightness: Brightness.dark, platform: TargetPlatform.iOS, closeButtonLabel: 'x')));
    expect(theme, isNot(const FluentBarAppTheme(brightness: Brightness.dark, textStyle: TextStyle(fontSize: 1), closeButtonLabel: 'x')));
    expect(theme, isNot(const FluentBarAppTheme(brightness: Brightness.dark, textStyle: TextStyle(fontSize: 1), platform: TargetPlatform.iOS)));
  });
}

const List<LocalizationsDelegate<dynamic>> _anyLocale = <LocalizationsDelegate<dynamic>>[
  _AnyLocale<MaterialLocalizations>(DefaultMaterialLocalizations.load),
  _AnyLocale<CupertinoLocalizations>(DefaultCupertinoLocalizations.load),
  DefaultWidgetsLocalizations.delegate,
];

class _AnyLocale<T> extends LocalizationsDelegate<T> {
  const _AnyLocale(this.loader);

  final Future<T> Function(Locale locale) loader;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<T> load(Locale locale) => loader(locale);

  @override
  bool shouldReload(_AnyLocale<T> old) => false;
}

class _OwnLabels extends LocalizationsDelegate<MaterialLocalizations> {
  final String? label;

  const _OwnLabels(this.label);

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) => SynchronousFuture<MaterialLocalizations>(_OwnLocalizations(label));

  @override
  bool shouldReload(_OwnLabels old) => old.label != label;
}

class _OwnLocalizations extends DefaultMaterialLocalizations {
  final String? label;

  const _OwnLocalizations(this.label);

  @override
  String get closeButtonLabel => label ?? (throw StateError('no label'));
}
