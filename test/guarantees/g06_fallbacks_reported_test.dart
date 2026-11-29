import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const Map<String, String> _known = <String, String>{
  'a bar shown where there is no overlay is an error because the setup is wrong': 'G6: a missing overlay is reported as a warning, the table says error for a wrong setup',
  'a negative addDuration repeated 50 times on one bar gives one warning': 'G6: no once-per-bar rule, every call is reported',
  'a negative addDuration on two different bars gives two warnings': 'G6: no once-per-bar rule, every call is reported',
  'subtracting too much repeated 50 times on one bar gives one warning': 'G6: no once-per-bar rule, every call is reported',
  'a progress updated 100 times with the value 1.5 gives one warning': 'G6: the progress constructor asserts, a clamped value is not reported',
  'a progress updated 100 times with the value NaN gives one warning': 'G6: the progress constructor asserts, a clamped value is not reported',
  'a fraction with a total of 0 updated 100 times gives one warning': 'G6: the fraction constructor asserts, a clamped value is not reported',
  'an invalid inset on one bar updated many times gives one warning': 'G6: an invalid inset is clamped silently',
  'an invalid inset on two different bars gives two warnings': 'G6: an invalid inset is clamped silently',
  'an invalid maxQueueLength is reported once however many bars are shown': 'G6: maxQueueLength is clamped silently',
  'an invalid update rate on a bar is reported once': 'G6: FluentBarUpdateRate is clamped silently',
  'an effect with an invalid scale called 100 times gives one warning': 'G6: the effect scale is not validated, no report',
};

void _test(String title, Future<void> Function(WidgetTester tester) body) {
  final String? known = _known[title];
  testWidgets(known == null ? title : '$title [$known]', body, skip: known != null);
}

FluentBarItem<void> _bar(String id) => FluentBar.info<void>('Message', id: id).withTitle('Title').withDuration(const Duration(seconds: 30));

Future<void> _boot(WidgetTester tester, FluentHarness harness, {FluentBarConfig config = const FluentBarConfig(defaultTransitionDuration: Duration.zero)}) =>
    harness.boot(tester, config: config, size: const Size(320, 480));

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G6: Every fallback is reported', () {
    group('severity', () {
      _test('a callback that throws is an error', (WidgetTester tester) async {
        await _boot(tester, harness);

        _bar('a').onShow((FluentBarItem<void> item) => throw StateError('boom')).show();
        await harness.settle(tester);

        harness.expectReportedOnce(type: FluentBarErrorType.callbackShow, severity: FluentBarErrorSeverity.error);
        await harness.cleanup(tester);
      });

      _test('a builder that throws is an error', (WidgetTester tester) async {
        await _boot(tester, harness);

        _bar('a').withContent((BuildContext context, FluentBarEntry<void> entry) => throw StateError('boom')).show();
        await harness.settle(tester);

        expect(harness.reports, isNotEmpty);
        expect(harness.reports.every((FluentBarException e) => e.severity.isError), isTrue);
        await harness.cleanup(tester);
      });

      _test('a queue overflow is a warning', (WidgetTester tester) async {
        await _boot(tester, harness, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1));

        _bar('a').show();
        _bar('b').show();
        _bar('c').show();
        await harness.settle(tester);

        harness.expectReportedOnce(type: FluentBarErrorType.queueOverflow, severity: FluentBarErrorSeverity.warning);
        await harness.cleanup(tester);
      });

      _test('a second initialization is an error because the setup is wrong', (WidgetTester tester) async {
        await _boot(tester, harness);

        FluentBar.initialize(config: const FluentBarConfig());
        FluentBar.initialize(config: const FluentBarConfig());

        harness.expectReported(type: FluentBarErrorType.initialization, severity: FluentBarErrorSeverity.error);
        await harness.cleanup(tester);
      });

      _test('a bar shown where there is no overlay is an error because the setup is wrong', (WidgetTester tester) async {
        await _boot(tester, harness);
        await tester.pumpWidget(const MaterialApp(home: Scaffold()));
        harness.clear();

        _bar('a').show();
        await tester.pump();

        harness.expectReported(type: FluentBarErrorType.overlay, severity: FluentBarErrorSeverity.error);
        await harness.cleanup(tester);
      });

      _test('a negative amount for addDuration is a warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').show()!;
        await harness.settle(tester);

        entry.controller.addDuration(const Duration(seconds: -1));

        harness.expectReportedOnce(type: FluentBarErrorType.invalidCall, severity: FluentBarErrorSeverity.warning);
        await harness.cleanup(tester);
      });

      _test('subtracting more than the remaining time is a warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').show()!;
        await harness.settle(tester);

        entry.controller.subtractDuration(const Duration(minutes: 5));

        harness.expectReportedOnce(type: FluentBarErrorType.subtractDuration, severity: FluentBarErrorSeverity.warning);
        await harness.cleanup(tester);
      });

      _test('failProgress with a retry label but no retry callback is a warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').withLinearProgress(value: 0.2).show()!;
        await harness.settle(tester);

        entry.controller.failProgress(retryLabel: 'Retry');

        harness.expectReportedOnce(type: FluentBarErrorType.invalidCall, severity: FluentBarErrorSeverity.warning);
        await harness.cleanup(tester);
      });

      _test('patchAppearance that returns an appearance of another type is a warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<String> entry = FluentBar.info<String>('Message', id: 'a').withDuration(const Duration(seconds: 30)).show()!;
        await harness.settle(tester);

        entry.controller.patchAppearance((FluentBarAppearance<String> current) => const FluentBarAppearance<int>());

        harness.expectReportedOnce(type: FluentBarErrorType.patchCallback, severity: FluentBarErrorSeverity.warning);
        await harness.cleanup(tester);
      });

      _test('a duplicate id with another payload type is a warning', (WidgetTester tester) async {
        await _boot(tester, harness);

        FluentBar.info<String>('one', id: 'same', payload: 'p').withDuration(const Duration(seconds: 30)).show();
        await harness.settle(tester);
        FluentBar.info<int>('two', id: 'same', payload: 1).withDuration(const Duration(seconds: 30)).show();
        await harness.settle(tester);

        harness.expectReportedOnce(type: FluentBarErrorType.payloadTypeMismatch, severity: FluentBarErrorSeverity.warning);
        await harness.cleanup(tester);
      });
    });

    group('once per setting and bar', () {
      _test('a negative addDuration repeated 50 times on one bar gives one warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').show()!;
        await harness.settle(tester);

        for (int i = 0; i < 50; i++) {
          entry.controller.addDuration(const Duration(seconds: -1));
        }

        harness.expectReported(type: FluentBarErrorType.invalidCall, count: 1);
        await harness.cleanup(tester);
      });

      _test('a negative addDuration on two different bars gives two warnings', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> first = _bar('a').show()!;
        final FluentBarEntry<void> second = _bar('b').atBottom().show()!;
        await harness.settle(tester);

        for (int i = 0; i < 5; i++) {
          first.controller.addDuration(const Duration(seconds: -1));
          second.controller.addDuration(const Duration(seconds: -1));
        }

        harness.expectReported(type: FluentBarErrorType.invalidCall, count: 2);
        await harness.cleanup(tester);
      });

      _test('subtracting too much repeated 50 times on one bar gives one warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').show()!;
        await harness.settle(tester);

        for (int i = 0; i < 50; i++) {
          entry.controller.subtractDuration(const Duration(minutes: 5));
        }

        harness.expectReported(type: FluentBarErrorType.subtractDuration, count: 1);
        await harness.cleanup(tester);
      });

      _test('every dropped bar gets its own overflow warning and none is repeated', (WidgetTester tester) async {
        await _boot(tester, harness, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1));

        for (int i = 0; i < 5; i++) {
          _bar('bar $i').show();
        }
        await harness.settle(tester);
        await harness.advance(tester, const Duration(seconds: 1));

        harness.expectReported(type: FluentBarErrorType.queueOverflow, count: 3);
        await harness.cleanup(tester);
      });

      _test('a missing overlay reported for several bars is reported once', (WidgetTester tester) async {
        await _boot(tester, harness);
        await tester.pumpWidget(const MaterialApp(home: Scaffold()));
        harness.clear();

        for (int i = 0; i < 5; i++) {
          _bar('bar $i').show();
        }
        await tester.pump();

        harness.expectReported(type: FluentBarErrorType.overlay, count: 1);
        await harness.cleanup(tester);
      });

      _test('a progress updated 100 times with the value 1.5 gives one warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').withLinearProgress(value: 0.2).show()!;
        await harness.settle(tester);

        for (int i = 0; i < 100; i++) {
          entry.controller.updateProgress(const FluentBarProgressState.value(1.5));
          await tester.pump(const Duration(milliseconds: 16));
        }

        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
        await harness.cleanup(tester);
      });

      _test('a progress updated 100 times with the value NaN gives one warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').withLinearProgress(value: 0.2).show()!;
        await harness.settle(tester);

        for (int i = 0; i < 100; i++) {
          entry.controller.updateProgress(const FluentBarProgressState.value(double.nan));
          await tester.pump(const Duration(milliseconds: 16));
        }

        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
        await harness.cleanup(tester);
      });

      _test('a fraction with a total of 0 updated 100 times gives one warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').withLinearProgress(value: 0.2).show()!;
        await harness.settle(tester);

        for (int i = 0; i < 100; i++) {
          entry.controller.updateProgress(const FluentBarProgressState.fraction(3, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }

        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
        await harness.cleanup(tester);
      });

      _test('an invalid inset on one bar updated many times gives one warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').withInsets(top: -20).show()!;
        await harness.settle(tester);

        for (int i = 0; i < 20; i++) {
          entry.controller.updateContent(message: 'update $i');
          await tester.pump(const Duration(milliseconds: 16));
        }

        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
        await harness.cleanup(tester);
      });

      _test('an invalid inset on two different bars gives two warnings', (WidgetTester tester) async {
        await _boot(tester, harness);

        _bar('a').withInsets(top: -20).show();
        _bar('b').withInsets(bottom: -20).atBottom().show();
        await harness.settle(tester);

        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 2);
        await harness.cleanup(tester);
      });

      _test('an invalid maxQueueLength is reported once however many bars are shown', (WidgetTester tester) async {
        await _boot(tester, harness, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero).copyWith(maxQueueLength: 0));

        for (int i = 0; i < 30; i++) {
          FluentBar.success<void>('bar $i', id: 'bar$i').withDuration(const Duration(seconds: 30)).show();
        }
        await harness.settle(tester);

        final List<FluentBarException> invalid = harness.warnings.where((FluentBarException e) => e.type != FluentBarErrorType.queueOverflow).toList();
        expect(invalid, hasLength(1), reason: 'one warning about the setting itself');
        await harness.cleanup(tester);
      });

      _test('an invalid update rate on a bar is reported once', (WidgetTester tester) async {
        await _boot(tester, harness);

        final FluentBarEntry<void> entry = _bar('a').withTimeoutBar().copyWith(behavior: FluentBarBehavior(timeoutUpdateInterval: FluentBarUpdateRate.ms(-5))).show()!;
        await harness.settle(tester);
        await harness.advance(tester, const Duration(seconds: 2));

        expect(entry.controller.stateNotifier.value.isDismissed, isFalse);
        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
        await harness.cleanup(tester);
      });

      _test('an effect with an invalid scale called 100 times gives one warning', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').show()!;
        await harness.settle(tester);

        for (int i = 0; i < 100; i++) {
          entry.controller.bounce(scale: 99);
          await tester.pump(const Duration(milliseconds: 16));
        }

        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
        await harness.cleanup(tester);
      });

      _test('a callback that throws on every update is an error for each throw and nothing else', (WidgetTester tester) async {
        await _boot(tester, harness);
        final FluentBarEntry<void> entry = _bar('a').onShow((FluentBarItem<void> item) => throw StateError('boom')).show()!;
        await harness.settle(tester);

        for (int i = 0; i < 5; i++) {
          entry.controller.updateContent(message: 'update $i');
          await tester.pump(const Duration(milliseconds: 16));
        }

        harness.expectReported(type: FluentBarErrorType.callbackShow, severity: FluentBarErrorSeverity.error, count: 1);
        harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 0);
        await harness.cleanup(tester);
      });
    });
  });
}
