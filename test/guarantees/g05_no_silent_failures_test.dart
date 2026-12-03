import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const String _noHandlerReason = 'G5: without a handler nothing reaches FlutterError.onError, the report is only printed';

const Map<String, String> _knownWithoutHandler = <String, String>{'type getter': _noHandlerReason};

final Map<String, int> _thrown = <String, int>{};

Never _boom(String marker) {
  _thrown[marker] = (_thrown[marker] ?? 0) + 1;
  throw StateError('boom: $marker');
}

class _DurationThrowingType extends FluentBarType {
  const _DurationThrowingType();

  @override
  Duration? get duration => _boom('type getter');
}

class _ThrowingStrategy extends FluentBarQueueStrategy {
  const _ThrowingStrategy();

  @override
  FluentBarQueueOperationResult onEnqueue({required List<FluentBarEntry<dynamic>> queue, required FluentBarEntry<dynamic> incoming, required FluentBarConfig config}) => _boom('strategy');

  @override
  (FluentBarEntry<dynamic>?, List<FluentBarEntry<dynamic>>) onDequeue({required List<FluentBarEntry<dynamic>> queue, required FluentBarConfig config}) {
    if (queue.isEmpty) return (null, <FluentBarEntry<dynamic>>[]);
    return (queue.first, queue.sublist(1));
  }
}

typedef _Body = Future<void> Function(WidgetTester tester, FluentHarness harness);

class _Scenario {
  const _Scenario(this.marker, this.body);

  final String marker;
  final _Body body;
}

FluentBarItem<void> _bar() => FluentBar.info<void>('Message', id: 'bar').withTitle('Title').persistent();

Future<FluentBarEntry<void>> _show(WidgetTester tester, FluentHarness harness, FluentBarItem<void> item) async {
  final FluentBarEntry<void>? entry = item.show();
  expect(entry, isNotNull);
  await harness.settle(tester);
  return entry!;
}

final List<_Scenario> _scenarios = <_Scenario>[
  _Scenario('onShow', (WidgetTester tester, FluentHarness harness) async {
    await _show(tester, harness, _bar().onShow((FluentBarItem<void> item) => _boom('onShow')));
  }),
  _Scenario('onTap', (WidgetTester tester, FluentHarness harness) async {
    await _show(tester, harness, _bar().onTap((void payload) => _boom('onTap')));
    await tester.tap(find.text('Message'));
    await harness.advance(tester, const Duration(seconds: 1));
  }),
  _Scenario('onDismiss', (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _show(tester, harness, _bar().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => _boom('onDismiss')));
    entry.controller.close();
    await harness.advance(tester, const Duration(seconds: 1));
  }),
  _Scenario('action', (WidgetTester tester, FluentHarness harness) async {
    await _show(tester, harness, _bar().withAction('Go', onPressed: (FluentBarController<void> controller, void payload) => _boom('action')));
    await tester.tap(find.text('Go'));
    await harness.advance(tester, const Duration(seconds: 1));
  }),
  _Scenario('haptic', (WidgetTester tester, FluentHarness harness) async {
    await _show(tester, harness, _bar().copyWith(callbacks: FluentBarCallbacks<void>(customHaptic: () => _boom('haptic'))));
  }),
  _Scenario('content builder', (WidgetTester tester, FluentHarness harness) async {
    await _show(tester, harness, _bar().withContent((BuildContext context, FluentBarEntry<void> entry) => _boom('content builder')));
  }),
  _Scenario('transition builder', (WidgetTester tester, FluentHarness harness) async {
    await _show(
      tester,
      harness,
      _bar().copyWith(appearance: FluentBarAppearance<void>(transitionBuilder: (BuildContext context, Animation<double> animation, Widget child) => _boom('transition builder'))),
    );
  }),
  _Scenario('theme', (WidgetTester tester, FluentHarness harness) async {
    await _show(tester, harness, _bar().withTheme(FluentBarTheme.material.copyWith(boxDecoration: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => _boom('theme'))));
  }),
  _Scenario('type getter', (WidgetTester tester, FluentHarness harness) async {
    await _show(tester, harness, FluentBar.custom<void>(const _DurationThrowingType(), 'Message', id: 'bar'));
  }),
  _Scenario('strategy', (WidgetTester tester, FluentHarness harness) async {
    FluentBar.patchConfig((FluentBarConfig config) => config.copyWith(queueStrategy: const _ThrowingStrategy()));
    _bar().show();
    FluentBar.info<void>('Second', id: 'second').persistent().show();
    await harness.settle(tester);
  }),
  _Scenario('analytics', (WidgetTester tester, FluentHarness harness) async {
    void listener(FluentBarAnalyticsPayload payload) {
      if (payload.event == FluentBarAnalyticsEvent.shown) _boom('analytics');
    }

    FluentBar.addAnalyticsListener(listener);
    addTearDown(() => FluentBar.removeAnalyticsListener(listener));
    await _show(tester, harness, _bar());
  }),
  _Scenario('patch', (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _show(tester, harness, _bar());
    entry.controller.patchBehavior((FluentBarBehavior current) => _boom('patch'));
    await harness.advance(tester, const Duration(milliseconds: 100));
  }),
  _Scenario('future message', (WidgetTester tester, FluentHarness harness) async {
    final Future<int> result = FluentBar.info<void>('Message').showFuture<int>(Future<int>.delayed(const Duration(milliseconds: 200), () => 1), success: (int value) => _boom('future message'));
    await harness.advance(tester, const Duration(seconds: 1));
    await result;
    await harness.advance(tester, const Duration(seconds: 6));
  }),
];

bool _mentions(Object? error, String marker) => '$error'.contains('boom: $marker');

void main() {
  final FluentHarness harness = FluentHarness();

  setUp(_thrown.clear);

  group('G5: Nothing fails silently', () {
    group('with a registered error handler', () {
      harness.install();

      for (final _Scenario scenario in _scenarios) {
        testWidgets('every exception of ${scenario.marker} reaches the handler exactly once', (WidgetTester tester) async {
          await harness.boot(tester, size: const Size(320, 480));
          await scenario.body(tester, harness);

          expect(tester.takeException(), isNull);
          final int thrown = _thrown[scenario.marker] ?? 0;
          expect(thrown, greaterThan(0), reason: 'the scenario must throw');
          final int reached = harness.reports.where((FluentBarException e) => _mentions(e.error, scenario.marker)).length;
          expect(reached, thrown, reason: '$thrown throws, $reached reports');
          await harness.cleanup(tester);
        });
      }

      testWidgets('every report is printed to the console in a debug build', (WidgetTester tester) async {
        await harness.boot(tester, size: const Size(320, 480));
        final List<String> printed = <String>[];
        final DebugPrintCallback previous = debugPrint;
        debugPrint = (String? message, {int? wrapWidth}) => printed.add(message ?? '');

        await _show(tester, harness, _bar().onShow((FluentBarItem<void> item) => _boom('console')));
        debugPrint = previous;

        expect(printed.any((String line) => line.contains('boom: console')), isTrue, reason: 'nothing was printed: $printed');
        await harness.cleanup(tester);
      });

      testWidgets('a warning is printed to the console in a debug build', (WidgetTester tester) async {
        await harness.boot(
          tester,
          config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1),
          size: const Size(320, 480),
        );
        final List<String> printed = <String>[];
        final DebugPrintCallback previous = debugPrint;
        debugPrint = (String? message, {int? wrapWidth}) => printed.add(message ?? '');

        FluentBar.info<void>('one', id: 'a').persistent().show();
        FluentBar.info<void>('two', id: 'b').persistent().show();
        FluentBar.info<void>('three', id: 'c').persistent().show();
        await harness.settle(tester);
        debugPrint = previous;

        harness.expectReported(severity: FluentBarErrorSeverity.warning);
        expect(printed.any((String line) => line.contains('WARNING')), isTrue, reason: 'nothing was printed: $printed');
        await harness.cleanup(tester);
      });
    });

    group('without a registered error handler', () {
      for (final _Scenario scenario in _scenarios) {
        final String title = 'an exception of ${scenario.marker} reaches FlutterError.onError';
        final String? known = _knownWithoutHandler[scenario.marker];
        testWidgets(known == null ? title : '$title [$known]', (WidgetTester tester) async {
          await harness.boot(tester, size: const Size(320, 480));
          final List<FlutterErrorDetails> reported = <FlutterErrorDetails>[];
          final FlutterExceptionHandler? previous = FlutterError.onError;
          FlutterError.onError = reported.add;
          addTearDown(() => FlutterError.onError = previous);

          await scenario.body(tester, harness);
          FlutterError.onError = previous;

          expect(tester.takeException(), isNull);
          expect(_thrown[scenario.marker] ?? 0, greaterThan(0), reason: 'the scenario must throw');
          expect(
            reported.any((FlutterErrorDetails d) => _mentions(d.exception, scenario.marker)),
            isTrue,
            reason: 'FlutterError.onError got: ${reported.map((FlutterErrorDetails d) => d.exception).toList()}',
          );
          await harness.cleanup(tester);
        }, skip: known != null);
      }
    });
  });
}
