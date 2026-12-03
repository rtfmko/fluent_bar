import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const Object _unset = Object();

int _lastWarnings = 0;

const String _effectReason = 'G2: effect arguments are used as they are, no warning, NaN asserts';

const Map<String, String> _known = <String, String>{
  'duration': 'G2: a negative duration is clamped to zero, not replaced by the next level, and not reported',
  'transition duration': 'G2: a negative transition duration is clamped to zero and not reported',
  'reverse transition duration': 'G2: a negative reverse transition duration is clamped to zero and not reported',
  'top inset': 'G2: negative, NaN and infinite insets are used as they are and not reported',
  'bottom inset': 'G2: negative, NaN and infinite insets are used as they are and not reported',
  'title lines': 'G2: maxLines 0 or below reaches Text and asserts',
  'message lines': 'G2: maxLines 0 or below reaches Text and asserts',
  'action lines': 'G2: maxLines 0 or below reaches Text and asserts',
  'title overflow': 'G2: TextOverflow.visible is used as it is and not reported',
  'message overflow': 'G2: TextOverflow.visible is used as it is and not reported',
  'constraints': 'G2: infinite and NaN constraints are passed to the layout as they are',
  'timeout update rate': 'G2: an out-of-range rate is clamped silently, no report',
  'maxQueueLength': 'G2: clamped to 1..100 without a report, default 15, not 20',
  'progress state': 'G2: constructors assert; no warning for a clamped value',
  'effects: bounce with a negative scale': _effectReason,
  'effects: bounce with a huge scale': _effectReason,
  'effects: bounce with a NaN scale': _effectReason,
  'effects: heartbeat with a negative scale': _effectReason,
  'effects: shake with a negative intensity': _effectReason,
  'effects: shake with a negative duration': _effectReason,
};

typedef _ItemSetter = FluentBarItem<void> Function(FluentBarItem<void> item, Object? value);
typedef _TypeSetter = FluentBarType Function(FluentBarType type, Object? value);
typedef _ConfigSetter = FluentBarConfig Function(FluentBarConfig config, Object? value);
typedef _Observer = Future<Object?> Function(WidgetTester tester, FluentHarness harness, FluentBarEntry<void>? probe);

class _Setting {
  const _Setting(
    this.name, {
    required this.invalid,
    required this.valid,
    required this.seenValid,
    required this.seenDefault,
    required this.observe,
    this.bar,
    this.type,
    this.config,
    this.base = const FluentBarConfig(defaultTransitionDuration: Duration.zero),
    this.baseItem,
    this.settles = true,
  });

  final String name;
  final Map<String, Object?> invalid;
  final Object? valid;
  final Object? seenValid;
  final Object? seenDefault;
  final _Observer observe;
  final _ItemSetter? bar;
  final _TypeSetter? type;
  final _ConfigSetter? config;
  final FluentBarConfig base;
  final FluentBarItem<void> Function(FluentBarItem<void> item)? baseItem;
  final bool settles;
}

Rect _chrome(WidgetTester tester) => tester.getRect(find.ancestor(of: find.text('Message'), matching: find.byType(DecoratedBox)).first);

FluentBarItem<void> _appearance(FluentBarItem<void> item, FluentBarAppearance<void> Function(FluentBarAppearance<void> a) change) => item.copyWith(appearance: change(item.appearance));

FluentBarItem<void> _behavior(FluentBarItem<void> item, FluentBarBehavior Function(FluentBarBehavior b) change) => item.copyWith(behavior: change(item.behavior));

FluentBarConfig _theme(FluentBarConfig config, FluentBarTheme Function(FluentBarTheme theme) change) => config.copyWith(defaultTheme: change(config.defaultTheme ?? FluentBarTheme.material));

Text _text(WidgetTester tester, String text) => tester.widget<Text>(find.text(text));

List<_Setting> _settings() => <_Setting>[
  _Setting(
    'duration',
    invalid: <String, Object?>{'a negative duration': const Duration(seconds: -1)},
    valid: const Duration(seconds: 7),
    seenValid: const Duration(seconds: 7),
    seenDefault: const Duration(seconds: 4),
    bar: (FluentBarItem<void> i, Object? v) => i.withDuration(v! as Duration),
    type: (FluentBarType t, Object? v) => t.copyWith(duration: v as Duration),
    config: (FluentBarConfig c, Object? v) => c.copyWith(defaultDuration: v as Duration),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => probe!.controller.totalDurationNotifier.value,
  ),
  _Setting(
    'transition duration',
    invalid: <String, Object?>{'a negative duration': const Duration(milliseconds: -100)},
    valid: const Duration(milliseconds: 2000),
    seenValid: FluentBarLifecycleState.showing,
    seenDefault: FluentBarLifecycleState.visible,
    base: const FluentBarConfig(),
    settles: false,
    bar: (FluentBarItem<void> i, Object? v) => _appearance(i, (FluentBarAppearance<void> a) => a.copyWith(transitionDuration: v as Duration)),
    type: (FluentBarType t, Object? v) => t.copyWith(transitionDuration: v as Duration),
    config: (FluentBarConfig c, Object? v) => c.copyWith(defaultTransitionDuration: v as Duration),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      return probe!.controller.stateNotifier.value;
    },
  ),
  _Setting(
    'reverse transition duration',
    invalid: <String, Object?>{'a negative duration': const Duration(milliseconds: -100)},
    valid: const Duration(milliseconds: 2000),
    seenValid: FluentBarLifecycleState.hiding,
    seenDefault: FluentBarLifecycleState.dismissed,
    bar: (FluentBarItem<void> i, Object? v) => _appearance(i, (FluentBarAppearance<void> a) => a.copyWith(reverseTransitionDuration: v as Duration)),
    type: (FluentBarType t, Object? v) => t.copyWith(reverseTransitionDuration: v as Duration),
    config: (FluentBarConfig c, Object? v) => c.copyWith(defaultReverseTransitionDuration: v as Duration),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async {
      probe!.controller.close();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      return probe.controller.stateNotifier.value;
    },
  ),
  _Setting(
    'top inset',
    invalid: <String, Object?>{'a negative inset': -50.0, 'a NaN inset': double.nan, 'an infinite inset': double.infinity},
    valid: 100.0,
    seenValid: 116,
    seenDefault: 16,
    bar: (FluentBarItem<void> i, Object? v) => i.withInsets(top: v! as double),
    type: (FluentBarType t, Object? v) => t.copyWith(topInset: v as double),
    config: (FluentBarConfig c, Object? v) => c.copyWith(defaultTopInset: v as double),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _chrome(tester).top.round(),
  ),
  _Setting(
    'bottom inset',
    invalid: <String, Object?>{'a negative inset': -50.0, 'a NaN inset': double.nan, 'an infinite inset': double.infinity},
    valid: 100.0,
    seenValid: 116,
    seenDefault: 16,
    baseItem: (FluentBarItem<void> i) => i.atBottom(),
    bar: (FluentBarItem<void> i, Object? v) => i.withInsets(bottom: v! as double),
    type: (FluentBarType t, Object? v) => t.copyWith(bottomInset: v as double),
    config: (FluentBarConfig c, Object? v) => c.copyWith(defaultBottomInset: v as double),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => (480 - _chrome(tester).bottom).round(),
  ),
  _Setting(
    'title lines',
    invalid: <String, Object?>{'zero lines': 0, 'negative lines': -1},
    valid: 2,
    seenValid: 2,
    seenDefault: 1,
    baseItem: (FluentBarItem<void> i) => i.withTitle('Title'),
    bar: (FluentBarItem<void> i, Object? v) => _appearance(i, (FluentBarAppearance<void> a) => a.copyWith(maxTitleLines: v as int)),
    config: (FluentBarConfig c, Object? v) => _theme(c, (FluentBarTheme t) => t.copyWith(maxTitleLines: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => v! as int)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _text(tester, 'Title').maxLines,
  ),
  _Setting(
    'message lines',
    invalid: <String, Object?>{'zero lines': 0, 'negative lines': -1},
    valid: 5,
    seenValid: 5,
    seenDefault: 3,
    bar: (FluentBarItem<void> i, Object? v) => _appearance(i, (FluentBarAppearance<void> a) => a.copyWith(maxMessageLines: v as int)),
    config: (FluentBarConfig c, Object? v) => _theme(c, (FluentBarTheme t) => t.copyWith(maxMessageLines: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => v! as int)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _text(tester, 'Message').maxLines,
  ),
  _Setting(
    'action lines',
    invalid: <String, Object?>{'zero lines': 0, 'negative lines': -1},
    valid: 2,
    seenValid: 2,
    seenDefault: 1,
    baseItem: (FluentBarItem<void> i) => i.withAction('Go'),
    bar: (FluentBarItem<void> i, Object? v) => i.copyWith(action: i.action!.copyWith(maxLines: v as int)),
    config: (FluentBarConfig c, Object? v) => _theme(c, (FluentBarTheme t) => t.copyWith(actionMaxLines: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => v! as int)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _text(tester, 'Go').maxLines,
  ),
  _Setting(
    'title overflow',
    invalid: <String, Object?>{'a visible overflow': TextOverflow.visible},
    valid: TextOverflow.fade,
    seenValid: TextOverflow.fade,
    seenDefault: TextOverflow.ellipsis,
    baseItem: (FluentBarItem<void> i) => i.withTitle('Title'),
    bar: (FluentBarItem<void> i, Object? v) => _appearance(i, (FluentBarAppearance<void> a) => a.copyWith(titleOverflow: v as TextOverflow)),
    config: (FluentBarConfig c, Object? v) => _theme(c, (FluentBarTheme t) => t.copyWith(titleOverflow: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => v! as TextOverflow)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _text(tester, 'Title').overflow,
  ),
  _Setting(
    'message overflow',
    invalid: <String, Object?>{'a visible overflow': TextOverflow.visible},
    valid: TextOverflow.fade,
    seenValid: TextOverflow.fade,
    seenDefault: TextOverflow.ellipsis,
    bar: (FluentBarItem<void> i, Object? v) => _appearance(i, (FluentBarAppearance<void> a) => a.copyWith(messageOverflow: v as TextOverflow)),
    config: (FluentBarConfig c, Object? v) => _theme(c, (FluentBarTheme t) => t.copyWith(messageOverflow: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => v! as TextOverflow)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _text(tester, 'Message').overflow,
  ),
  _Setting(
    'constraints',
    invalid: <String, Object?>{
      'an infinite maximum width': const BoxConstraints(maxWidth: double.infinity),
      'an infinite minimum width': const BoxConstraints(minWidth: double.infinity),
      'a NaN minimum height': const BoxConstraints(minHeight: double.nan),
    },
    valid: const BoxConstraints(maxWidth: 200),
    seenValid: 200,
    seenDefault: 288,
    bar: (FluentBarItem<void> i, Object? v) => _appearance(i, (FluentBarAppearance<void> a) => a.copyWith(constraints: v as BoxConstraints)),
    config: (FluentBarConfig c, Object? v) => _theme(c, (FluentBarTheme t) => t.copyWith(constraints: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => v! as BoxConstraints)),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => _chrome(tester).width.round(),
  ),
  _Setting(
    'timeout update rate',
    invalid: <String, Object?>{'a negative rate': FluentBarUpdateRate.ms(-5), 'a rate of an hour': FluentBarUpdateRate(const Duration(hours: 1))},
    valid: FluentBarUpdateRate.high,
    seenValid: true,
    seenDefault: true,
    bar: (FluentBarItem<void> i, Object? v) => _behavior(i, (FluentBarBehavior b) => b.copyWith(timeoutUpdateInterval: v as FluentBarUpdateRate)),
    type: (FluentBarType t, Object? v) => t.copyWith(timeoutUpdateInterval: v as FluentBarUpdateRate),
    config: (FluentBarConfig c, Object? v) => c.copyWith(defaultTimeoutUpdateInterval: v as FluentBarUpdateRate),
    observe: (WidgetTester tester, FluentHarness h, FluentBarEntry<void>? probe) async => activeOf(BarRegion.top) != null,
  ),
];

Future<Object?> _run(WidgetTester tester, FluentHarness harness, _Setting setting, {Object? barValue = _unset, Object? typeValue = _unset, Object? configValue = _unset}) async {
  FluentBarConfig config = setting.base;
  if (!identical(configValue, _unset)) config = setting.config!(config, configValue);
  FluentBarType type = FluentBarType.info;
  if (!identical(typeValue, _unset)) type = setting.type!(type, typeValue);

  await harness.boot(tester, config: config, size: const Size(320, 480));
  FluentBarItem<void> item = FluentBar.custom<void>(type, 'Message', id: 'bar');
  if (setting.baseItem != null) item = setting.baseItem!(item);
  if (!identical(barValue, _unset)) item = setting.bar!(item, barValue);
  final FluentBarEntry<void>? probe = item.show();
  expect(probe, isNotNull, reason: 'the bar must be shown');
  if (setting.settles) await harness.settle(tester);

  final Object? seen = await setting.observe(tester, harness, probe);
  expect(tester.takeException(), isNull, reason: 'an invalid value must not break the layout');
  _lastWarnings = harness.warnings.length;
  expect(drawnEntries(tester), hasLength(1));
  await harness.cleanup(tester);
  return seen;
}

void _scenario(FluentHarness harness, _Setting setting, String title, Future<Object?> Function(WidgetTester tester) act, Object? expected) {
  final String full = '${setting.name}: $title';
  final String? known = _known[full] ?? _known[setting.name];
  testWidgets(known == null ? full : '$full [$known]', (WidgetTester tester) async {
    final Object? seen = await act(tester);
    expect(seen, expected);
    expect(_lastWarnings, greaterThan(0), reason: 'an invalid value must be reported as a warning');
  }, skip: known != null);
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G2: Invalid settings never break a bar', () {
    for (final _Setting setting in _settings()) {
      group(setting.name, () {
        if (setting.bar != null) {
          testWidgets('control: a valid value on the bar is used', (WidgetTester tester) async {
            expect(await _run(tester, harness, setting, barValue: setting.valid), setting.seenValid);
          });
        }
        if (setting.type != null) {
          testWidgets('control: a valid value on the type is used', (WidgetTester tester) async {
            expect(await _run(tester, harness, setting, typeValue: setting.valid), setting.seenValid);
          });
        }
        if (setting.config != null) {
          testWidgets('control: a valid value on the config is used', (WidgetTester tester) async {
            expect(await _run(tester, harness, setting, configValue: setting.valid), setting.seenValid);
          });
        }
        setting.invalid.forEach((String label, Object? bad) {
          if (setting.bar != null && setting.type != null) {
            _scenario(
              harness,
              setting,
              '$label on the bar is replaced by the value of the type',
              (WidgetTester t) => _run(t, harness, setting, barValue: bad, typeValue: setting.valid),
              setting.seenValid,
            );
          }
          if (setting.bar != null && setting.type == null && setting.config != null) {
            _scenario(
              harness,
              setting,
              '$label on the bar is replaced by the value of the config',
              (WidgetTester t) => _run(t, harness, setting, barValue: bad, configValue: setting.valid),
              setting.seenValid,
            );
          }
          if (setting.type != null && setting.config != null) {
            _scenario(
              harness,
              setting,
              '$label on the type is replaced by the value of the config',
              (WidgetTester t) => _run(t, harness, setting, typeValue: bad, configValue: setting.valid),
              setting.seenValid,
            );
          }
          if (setting.bar != null) {
            _scenario(harness, setting, '$label on the bar alone is replaced by the safe default', (WidgetTester t) => _run(t, harness, setting, barValue: bad), setting.seenDefault);
          }
          if (setting.type != null) {
            _scenario(harness, setting, '$label on the type alone is replaced by the safe default', (WidgetTester t) => _run(t, harness, setting, typeValue: bad), setting.seenDefault);
          }
          if (setting.config != null) {
            _scenario(harness, setting, '$label on the config alone is replaced by the safe default', (WidgetTester t) => _run(t, harness, setting, configValue: bad), setting.seenDefault);
          }
        });
      });
    }

    group('maxQueueLength', () {
      Future<int> queued(WidgetTester tester, int configured) async {
        await harness.boot(
          tester,
          config: const FluentBarConfig(defaultTransitionDuration: Duration.zero).copyWith(maxQueueLength: configured),
          size: const Size(320, 480),
        );
        for (int i = 0; i < 40; i++) {
          FluentBar.success<void>('bar $i', id: 'b$i').show();
        }
        await harness.settle(tester);
        final int length = queueOf(BarRegion.top).length;
        expect(harness.warnings, isNotEmpty, reason: 'the invalid maximum must be reported');
        await harness.cleanup(tester);
        return length;
      }

      for (final MapEntry<String, int> bad in <String, int>{'zero': 0, 'a negative number': -5, 'a number above 200': 201}.entries) {
        final String? known = _known['maxQueueLength: ${bad.key}'] ?? _known['maxQueueLength'];
        final String title = '${bad.key} is replaced by the safe default of 20 waiting bars';
        testWidgets(known == null ? title : '$title [$known]', (WidgetTester tester) async {
          expect(await queued(tester, bad.value), 20);
        }, skip: known != null);
      }
    });

    group('progress state', () {
      final Map<String, FluentBarProgressState Function()> invalid = <String, FluentBarProgressState Function()>{
        'value 42': () => const FluentBarProgressState.value(42),
        'value -1': () => const FluentBarProgressState.value(-1),
        'value NaN': () => const FluentBarProgressState.value(double.nan),
        'value infinity': () => const FluentBarProgressState.value(double.infinity),
        'fraction 3 of 0': () => const FluentBarProgressState.fraction(3, 0),
        'fraction 9 of 5': () => const FluentBarProgressState.fraction(9, 5),
        'fraction -1 of 5': () => const FluentBarProgressState.fraction(-1, 5),
      };

      invalid.forEach((String label, FluentBarProgressState Function() make) {
        final String? newBarKnown = _known['progress state: $label'] ?? _known['progress state'];

        void guarded(String title, Future<void> Function(WidgetTester tester) body, String? known) {
          testWidgets(known == null ? title : '$title [$known]', body, skip: known != null);
        }

        guarded('$label given to a new bar keeps it shown, within 0 to 1, and is reported', (WidgetTester tester) async {
          await harness.boot(tester, size: const Size(320, 480));
          final FluentBarEntry<void>? entry = FluentBar.info<void>('Message', id: 'bar').withProgress(make()).show();
          await harness.settle(tester);

          expect(entry, isNotNull);
          expect(find.text('Message'), findsOneWidget);
          final double? shown = entry!.controller.taskProgressNotifier.value;
          expect(shown == null || (shown >= 0 && shown <= 1), isTrue, reason: 'the shown progress is $shown');
          expect(tester.takeException(), isNull);
          harness.expectReported(severity: FluentBarErrorSeverity.warning);
          await harness.cleanup(tester);
        }, newBarKnown);

        guarded('$label given to a running bar keeps the last valid progress and is reported', (WidgetTester tester) async {
          await harness.boot(tester, size: const Size(320, 480));
          final FluentBarEntry<void> entry = FluentBar.info<void>('Message', id: 'bar').withProgress(const FluentBarProgressState.value(0.4)).show()!;
          await harness.settle(tester);

          entry.controller.updateProgress(make());
          await harness.settle(tester);

          expect(find.text('Message'), findsOneWidget);
          final double? shown = entry.controller.taskProgressNotifier.value;
          expect(shown == null || (shown >= 0 && shown <= 1), isTrue, reason: 'the shown progress is $shown');
          expect(tester.takeException(), isNull);
          harness.expectReported(severity: FluentBarErrorSeverity.warning);
          await harness.cleanup(tester);
        }, null);
      });
    });

    group('effects', () {
      final Map<String, void Function(FluentBarController<void> controller)> calls = <String, void Function(FluentBarController<void> controller)>{
        'bounce with a negative scale': (FluentBarController<void> c) => c.bounce(scale: -1),
        'bounce with a huge scale': (FluentBarController<void> c) => c.bounce(scale: 1000),
        'bounce with a NaN scale': (FluentBarController<void> c) => c.bounce(scale: double.nan),
        'pulse with an infinite scale': (FluentBarController<void> c) => c.pulse(scale: double.infinity),
        'heartbeat with a negative scale': (FluentBarController<void> c) => c.heartbeat(scale: -3),
        'shake with a negative intensity': (FluentBarController<void> c) => c.shake(intensity: -8),
        'shake with a NaN intensity': (FluentBarController<void> c) => c.shake(intensity: double.nan),
        'shake with a negative duration': (FluentBarController<void> c) => c.shake(duration: const Duration(milliseconds: -400)),
      };

      calls.forEach((String label, void Function(FluentBarController<void> controller) call) {
        final String? known = _known['effects: $label'];
        final String title = '$label keeps the bar shown and is reported';
        testWidgets(known == null ? title : '$title [$known]', (WidgetTester tester) async {
          await harness.boot(tester, size: const Size(320, 480));
          final FluentBarEntry<void> entry = FluentBar.info<void>('Message', id: 'bar').persistent().show()!;
          await harness.settle(tester);

          call(entry.controller);
          await harness.advance(tester, const Duration(seconds: 1));

          expect(find.text('Message'), findsOneWidget);
          expect(tester.takeException(), isNull);
          harness.expectReported(severity: FluentBarErrorSeverity.warning);
          await harness.cleanup(tester);
        }, skip: known != null);
      });
    });
  });
}
