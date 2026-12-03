import 'package:fluent_bar/src/widgets/fluent_bar_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

typedef _ItemSetter = FluentBarItem<void> Function(FluentBarItem<void> item, bool a);
typedef _TypeSetter = FluentBarType Function(FluentBarType type, bool a);
typedef _ConfigSetter = FluentBarConfig Function(FluentBarConfig config, bool a);
typedef _Observer = Future<Object?> Function(WidgetTester tester, FluentHarness harness, FluentBarEntry<void>? probe);

const FluentBarConfig _baseConfig = FluentBarConfig(defaultTransitionDuration: Duration.zero);

final List<String> _haptics = <String>[];

class _Row {
  const _Row(
    this.name, {
    required this.observe,
    required this.a,
    required this.b,
    this.bar,
    this.type,
    this.config,
    this.base = _baseConfig,
    this.baseItem,
    this.prepare,
    this.beforeBoot,
    this.settles = true,
  });

  final String name;
  final _Observer observe;
  final Object? a;
  final Object? b;
  final _ItemSetter? bar;
  final _TypeSetter? type;
  final _ConfigSetter? config;
  final FluentBarConfig base;
  final FluentBarItem<void> Function(FluentBarItem<void> item)? baseItem;
  final void Function()? prepare;
  final void Function(WidgetTester tester)? beforeBoot;
  final bool settles;
}

Rect _chrome(WidgetTester tester) => tester.getRect(find.ancestor(of: find.text('Message'), matching: find.byType(DecoratedBox)).first);

Finder _inBar(Finder matching) => find.descendant(of: findBar('bar'), matching: matching);

Finder _colored(Color color) => _inBar(find.byWidgetPredicate((Widget w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).color == color));

FluentBarTheme _paintedTheme(Color Function(FluentBarThemeMode? mode) color) =>
    FluentBarTheme.material.copyWith(boxDecoration: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => BoxDecoration(color: color(mode)));

String _paint(WidgetTester tester) {
  if (_colored(Colors.red).evaluate().isNotEmpty) return 'red';
  if (_colored(Colors.blue).evaluate().isNotEmpty) return 'blue';
  return 'default';
}

FluentBarItem<void> _appearance(FluentBarItem<void> item, FluentBarAppearance<void> Function(FluentBarAppearance<void> a) change) => item.copyWith(appearance: change(item.appearance));

FluentBarItem<void> _behavior(FluentBarItem<void> item, FluentBarBehavior Function(FluentBarBehavior b) change) => item.copyWith(behavior: change(item.behavior));

List<_Row> _rows() => <_Row>[
  _Row(
    'duration',
    a: const Duration(seconds: 7),
    b: const Duration(seconds: 3),
    bar: (FluentBarItem<void> i, bool a) => i.withDuration(Duration(seconds: a ? 7 : 3)),
    type: (FluentBarType t, bool a) => t.copyWith(duration: Duration(seconds: a ? 7 : 3)),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultDuration: Duration(seconds: a ? 7 : 3)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => probe!.controller.totalDurationNotifier.value,
  ),
  _Row(
    'position',
    a: true,
    b: false,
    bar: (FluentBarItem<void> i, bool a) => i.at(a ? FluentBarPosition.bottom : FluentBarPosition.top),
    type: (FluentBarType t, bool a) => t.copyWith(position: a ? FluentBarPosition.bottom : FluentBarPosition.top),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultPosition: a ? FluentBarPosition.bottom : FluentBarPosition.top),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _chrome(tester).center.dy > 240,
  ),
  _Row(
    'priority',
    a: <String?>['bar', 'plain'],
    b: <String?>['plain', 'bar'],
    bar: (FluentBarItem<void> i, bool a) => i.withPriority(a ? FluentBarPriority.high : FluentBarPriority.normal),
    type: (FluentBarType t, bool a) => t.copyWith(priority: a ? FluentBarPriority.high : FluentBarPriority.normal),
    prepare: () {
      FluentBar.success<void>('occupant', id: 'occupant').show();
      FluentBar.success<void>('plain', id: 'plain').show();
    },
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => queueIds(BarRegion.top),
  ),
  _Row(
    'swipe',
    a: false,
    b: true,
    bar: (FluentBarItem<void> i, bool a) => i.swipeable(!a),
    type: (FluentBarType t, bool a) => t.copyWith(isSwipeEnabled: !a),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultIsSwipeEnabled: !a),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _inBar(find.byType(Dismissible)).evaluate().isNotEmpty,
  ),
  _Row(
    'dismiss on tap',
    a: false,
    b: true,
    bar: (FluentBarItem<void> i, bool a) => i.dismissOnTap(!a),
    type: (FluentBarType t, bool a) => t.copyWith(dismissOnTap: !a),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultDismissOnTap: !a),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await tester.tap(findBar('bar'));
      await h.advance(tester, const Duration(seconds: 1));
      return probe!.controller.stateNotifier.value.isDismissed;
    },
  ),
  _Row(
    'pause on touch',
    a: true,
    b: false,
    bar: (FluentBarItem<void> i, bool a) => i.pauseOnTouch(!a),
    type: (FluentBarType t, bool a) => t.copyWith(pauseOnTouch: !a),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultPauseOnTouch: !a),
    baseItem: (FluentBarItem<void> i) => i.withDuration(const Duration(seconds: 2)).dismissOnTap(false),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      final TestGesture gesture = await tester.startGesture(_chrome(tester).center);
      await h.advance(tester, const Duration(seconds: 3));
      final bool closed = probe!.controller.stateNotifier.value.isDismissed;
      await gesture.up();
      return closed;
    },
  ),
  _Row(
    'safe area',
    a: false,
    b: true,
    bar: (FluentBarItem<void> i, bool a) => _behavior(i, (FluentBarBehavior b) => b.copyWith(useSafeArea: !a)),
    type: (FluentBarType t, bool a) => t.copyWith(useSafeArea: !a),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultUseSafeArea: !a),
    beforeBoot: (WidgetTester tester) {
      tester.view.padding = const FakeViewPadding(top: 50);
      tester.view.viewPadding = const FakeViewPadding(top: 50);
      addTearDown(tester.view.reset);
    },
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _chrome(tester).top >= 50,
  ),
  _Row(
    'timeout bar on',
    a: true,
    b: false,
    bar: (FluentBarItem<void> i, bool a) => a ? i.withTimeoutBar() : i.withoutTimeoutBar(),
    type: (FluentBarType t, bool a) => t.copyWith(showTimeoutBar: a),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultShowTimeoutBar: a),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _inBar(find.byType(FluentBarLineIndicator)).evaluate().isNotEmpty,
  ),
  _Row(
    'timeout bar position',
    a: true,
    b: false,
    base: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultShowTimeoutBar: true),
    bar: (FluentBarItem<void> i, bool a) => i.withTimeoutBar(position: a ? FluentBarTimeoutBarPosition.top : FluentBarTimeoutBarPosition.bottom),
    type: (FluentBarType t, bool a) => t.copyWith(timeoutBarPosition: a ? FluentBarTimeoutBarPosition.top : FluentBarTimeoutBarPosition.bottom),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultTimeoutBarPosition: a ? FluentBarTimeoutBarPosition.top : FluentBarTimeoutBarPosition.bottom),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => tester.getRect(_inBar(find.byType(FluentBarLineIndicator))).center.dy < _chrome(tester).center.dy,
  ),
  _Row(
    'timeout bar direction',
    a: 1,
    b: 3,
    base: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultShowTimeoutBar: true),
    baseItem: (FluentBarItem<void> i) => i.withDuration(const Duration(seconds: 4)),
    bar: (FluentBarItem<void> i, bool a) => i.withTimeoutBar(direction: a ? FluentBarTimeoutBarDirection.reverse : FluentBarTimeoutBarDirection.forward),
    type: (FluentBarType t, bool a) => t.copyWith(timeoutBarDirection: a ? FluentBarTimeoutBarDirection.reverse : FluentBarTimeoutBarDirection.forward),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultTimeoutBarDirection: a ? FluentBarTimeoutBarDirection.reverse : FluentBarTimeoutBarDirection.forward),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await h.advance(tester, const Duration(seconds: 1));
      final double value = tester.widget<FluentBarLineIndicator>(_inBar(find.byType(FluentBarLineIndicator))).value!;
      return (value * 4).round();
    },
  ),
  _Row(
    'show icon',
    a: false,
    b: true,
    bar: (FluentBarItem<void> i, bool a) => a ? i.withoutIcon() : _appearance(i, (FluentBarAppearance<void> x) => x.copyWith(showIcon: true)),
    type: (FluentBarType t, bool a) => t.copyWith(showIcon: !a),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultShowIcon: !a),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _inBar(find.byType(Icon)).evaluate().isNotEmpty,
  ),
  _Row(
    'icon',
    a: <String>['star'],
    b: <String>['favorite'],
    bar: (FluentBarItem<void> i, bool a) => i.withIcon(Icon(a ? Icons.star : Icons.favorite)),
    type: (FluentBarType t, bool a) => t.copyWith(icon: Icon(a ? Icons.star : Icons.favorite)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => <String>[
      if (_inBar(find.byIcon(Icons.star)).evaluate().isNotEmpty) 'star',
      if (_inBar(find.byIcon(Icons.favorite)).evaluate().isNotEmpty) 'favorite',
    ],
  ),
  _Row(
    'close button',
    a: true,
    b: false,
    bar: (FluentBarItem<void> i, bool a) => a ? i.withCloseButton() : i.withoutCloseButton(),
    type: (FluentBarType t, bool a) => t.copyWith(showCloseButton: a),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultShowCloseButton: a),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _inBar(find.byType(FluentBarCloseButton)).evaluate().isNotEmpty,
  ),
  _Row(
    'theme',
    a: 'red',
    b: 'blue',
    bar: (FluentBarItem<void> i, bool a) => i.withTheme(_paintedTheme((FluentBarThemeMode? m) => a ? Colors.red : Colors.blue)),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultTheme: _paintedTheme((FluentBarThemeMode? m) => a ? Colors.red : Colors.blue)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _paint(tester),
  ),
  _Row(
    'theme mode',
    a: 'red',
    b: 'blue',
    base: FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultTheme: _paintedTheme((FluentBarThemeMode? m) => m == FluentBarThemeMode.dark ? Colors.red : Colors.blue)),
    bar: (FluentBarItem<void> i, bool a) => a ? i.dark() : i.light(),
    type: (FluentBarType t, bool a) => t.copyWith(themeMode: a ? FluentBarThemeMode.dark : FluentBarThemeMode.light),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultThemeMode: a ? FluentBarThemeMode.dark : FluentBarThemeMode.light),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _paint(tester),
  ),
  _Row(
    'entrance animation',
    a: <String>['scale'],
    b: <String>[],
    base: const FluentBarConfig(defaultTransitionDuration: Duration(seconds: 1)),
    settles: false,
    bar: (FluentBarItem<void> i, bool a) => i.withEntrance(a ? FluentBarEntranceAnimation.scale : FluentBarEntranceAnimation.fade),
    type: (FluentBarType t, bool a) => t.copyWith(entranceAnimation: a ? FluentBarEntranceAnimation.scale : FluentBarEntranceAnimation.fade),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultEntranceAnimation: a ? FluentBarEntranceAnimation.scale : FluentBarEntranceAnimation.fade),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      return <String>[if (find.descendant(of: findBar('bar'), matching: find.byType(ScaleTransition)).evaluate().isNotEmpty) 'scale'];
    },
  ),
  _Row(
    'transition duration',
    a: FluentBarLifecycleState.showing,
    b: FluentBarLifecycleState.visible,
    settles: false,
    bar: (FluentBarItem<void> i, bool a) => _appearance(i, (FluentBarAppearance<void> x) => x.copyWith(transitionDuration: Duration(milliseconds: a ? 2000 : 100))),
    type: (FluentBarType t, bool a) => t.copyWith(transitionDuration: Duration(milliseconds: a ? 2000 : 100)),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultTransitionDuration: Duration(milliseconds: a ? 2000 : 100)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      return probe!.controller.stateNotifier.value;
    },
  ),
  _Row(
    'duplicate policy',
    a: 'first',
    b: 'Message',
    bar: (FluentBarItem<void> i, bool a) => i.withDuplicatePolicy(a ? FluentBarDuplicatePolicy.ignore : FluentBarDuplicatePolicy.update),
    type: (FluentBarType t, bool a) => t.copyWith(duplicatePolicy: a ? FluentBarDuplicatePolicy.ignore : FluentBarDuplicatePolicy.update),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultDuplicatePolicy: a ? FluentBarDuplicatePolicy.ignore : FluentBarDuplicatePolicy.update),
    prepare: () => FluentBar.success<void>('first', id: 'bar').show(),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await h.settle(tester);
      return find.text('first').evaluate().isNotEmpty ? 'first' : 'Message';
    },
  ),
  _Row(
    'relocation strategy',
    a: 'null/bar',
    b: 'bar/other',
    bar: (FluentBarItem<void> i, bool a) => i.withRelocationStrategy(a ? FluentBarRelocationStrategy.forceReplace : FluentBarRelocationStrategy.ignore),
    type: (FluentBarType t, bool a) => t.copyWith(relocationStrategy: a ? FluentBarRelocationStrategy.forceReplace : FluentBarRelocationStrategy.ignore),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultRelocationStrategy: a ? FluentBarRelocationStrategy.forceReplace : FluentBarRelocationStrategy.ignore),
    baseItem: (FluentBarItem<void> i) => i.atTop(),
    prepare: () => FluentBar.success<void>('other', id: 'other').atBottom().show(),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await h.settle(tester);
      probe!.controller.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
      await h.settle(tester);
      await h.advance(tester, const Duration(milliseconds: 500));
      return '${activeOf(BarRegion.top)?.item.id}/${activeOf(BarRegion.bottom)?.item.id}';
    },
  ),
  _Row(
    'progress theme',
    a: true,
    b: false,
    baseItem: (FluentBarItem<void> i) => i.withProgress(const FluentBarProgressState.value(0.5)),
    bar: (FluentBarItem<void> i, bool a) => _appearance(i, (FluentBarAppearance<void> x) => x.copyWith(progressTheme: FluentBarProgressTheme(showText: a))),
    type: (FluentBarType t, bool a) => t.copyWith(progressTheme: FluentBarProgressTheme(showText: a)),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultProgressTheme: FluentBarProgressTheme(showText: a)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await h.advance(tester, const Duration(seconds: 1));
      return _inBar(find.text('50%')).evaluate().isNotEmpty;
    },
  ),
  _Row(
    'semantics mode',
    a: 'true/false',
    b: 'false/true',
    bar: (FluentBarItem<void> i, bool a) => i.withSemantics(a ? FluentBarSemantics.hidden : FluentBarSemantics.announce),
    type: (FluentBarType t, bool a) => t.copyWith(semantics: a ? FluentBarSemantics.hidden : FluentBarSemantics.announce),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultSemantics: a ? FluentBarSemantics.hidden : FluentBarSemantics.announce),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      final Finder excluded = _inBar(find.byType(ExcludeSemantics)).first;
      final ExcludeSemantics exclude = tester.widget<ExcludeSemantics>(excluded);
      final Semantics semantics = tester.widget<Semantics>(find.descendant(of: excluded, matching: find.byType(Semantics)).first);
      return '${exclude.excluding}/${semantics.properties.liveRegion}';
    },
  ),
  _Row(
    'top inset',
    a: true,
    b: false,
    bar: (FluentBarItem<void> i, bool a) => i.withInsets(top: a ? 100 : 30),
    type: (FluentBarType t, bool a) => t.copyWith(topInset: a ? 100 : 30),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultTopInset: a ? 100 : 30),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _chrome(tester).top >= 100,
  ),
  _Row(
    'bottom inset',
    a: true,
    b: false,
    baseItem: (FluentBarItem<void> i) => i.atBottom(),
    bar: (FluentBarItem<void> i, bool a) => i.withInsets(bottom: a ? 100 : 30),
    type: (FluentBarType t, bool a) => t.copyWith(bottomInset: a ? 100 : 30),
    config: (FluentBarConfig c, bool a) => c.copyWith(defaultBottomInset: a ? 100 : 30),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _chrome(tester).bottom <= 380,
  ),
  _Row(
    'haptic',
    a: <String>['HapticFeedbackType.heavyImpact'],
    b: <String>['HapticFeedbackType.lightImpact'],
    bar: (FluentBarItem<void> i, bool a) => i.withHaptic(a ? FluentBarHapticType.heavy : FluentBarHapticType.light),
    type: (FluentBarType t, bool a) => t.copyWith(haptic: a ? FluentBarHapticType.heavy : FluentBarHapticType.light),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => List<String>.of(_haptics),
  ),
];

Future<Object?> _run(WidgetTester tester, FluentHarness harness, _Row row, {bool? barA, bool? typeA, bool? overrideA, bool? configA}) async {
  _haptics.clear();
  FluentBarConfig config = row.base;
  if (configA != null) config = row.config!(config, configA);
  FluentBarType type = FluentBarType.info;
  if (typeA != null) type = row.type!(type, typeA);
  if (overrideA != null) config = config.copyWith(typeOverrides: <FluentBarType, FluentBarType>{FluentBarType.info: row.type!(FluentBarType.info, overrideA)});

  row.beforeBoot?.call(tester);
  await harness.boot(tester, config: config, size: const Size(320, 480));
  row.prepare?.call();

  FluentBarItem<void> item = FluentBar.custom<void>(type, 'Message', id: 'bar');
  if (row.baseItem != null) item = row.baseItem!(item);
  if (barA != null) item = row.bar!(item, barA);
  final FluentBarEntry<void>? probe = item.show();
  if (row.settles) await harness.settle(tester);

  final Object? seen = await row.observe(tester, harness, probe);
  expect(tester.takeException(), isNull);
  await harness.cleanup(tester);
  return seen;
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  setUp(() {
    _haptics.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      if (call.method == 'HapticFeedback.vibrate') _haptics.add(call.arguments as String);
      return null;
    });
  });

  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

  group('G1: One resolution order', () {
    for (final _Row row in _rows()) {
      group(row.name, () {
        void check(String title, String key, bool Function(_Row r) available, Future<Object?> Function(WidgetTester tester) act, Object? expected) {
          if (!available(row)) return;
          testWidgets(title, (WidgetTester tester) async {
            final Object? seen = await act(tester);
            expect(seen, expected);
          });
        }

        check('is resolved from the bar when only the bar sets it', 'bar', (_Row r) => r.bar != null, (WidgetTester t) => _run(t, harness, row, barA: true), row.a);
        check('is resolved from the type when only the type sets it', 'type', (_Row r) => r.type != null, (WidgetTester t) => _run(t, harness, row, typeA: true), row.a);
        check('is resolved from a type override of the config when only that sets it', 'override', (_Row r) => r.type != null, (WidgetTester t) => _run(t, harness, row, overrideA: true), row.a);
        check('is resolved from the config when only the config sets it', 'config', (_Row r) => r.config != null, (WidgetTester t) => _run(t, harness, row, configA: true), row.a);
        check(
          'prefers the bar over the type and the config',
          'bar-first',
          (_Row r) => r.bar != null && r.type != null && r.config != null,
          (WidgetTester t) => _run(t, harness, row, barA: true, typeA: false, configA: false),
          row.a,
        );
        check(
          'prefers the bar over the config when there is no type level',
          'bar-config',
          (_Row r) => r.bar != null && r.type == null && r.config != null,
          (WidgetTester t) => _run(t, harness, row, barA: true, configA: false),
          row.a,
        );
        check(
          'prefers the bar over the type when there is no config level',
          'bar-type',
          (_Row r) => r.bar != null && r.type != null && r.config == null,
          (WidgetTester t) => _run(t, harness, row, barA: true, typeA: false),
          row.a,
        );
        check('prefers the type over the config', 'type-first', (_Row r) => r.type != null && r.config != null, (WidgetTester t) => _run(t, harness, row, typeA: true, configA: false), row.a);
        check(
          'prefers a type override over the config',
          'override-first',
          (_Row r) => r.type != null && r.config != null,
          (WidgetTester t) => _run(t, harness, row, overrideA: true, configA: false),
          row.a,
        );
      });
    }
  });
}
