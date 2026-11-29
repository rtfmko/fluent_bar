@Tags(<String>['stress'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import '../support/probes.dart';
import 'stress_support.dart';

const Duration _frame = Duration(milliseconds: 16);
const int _frames = 3750;
const int _window = 500;

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('progress updated on every frame for sixty seconds on two visible bars does not grow in cost or rebuilds', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimingTable table = TimingTable();
    final RebuildCounter counter = RebuildCounter();

    final FluentBarEntry<void>? top = FluentBar.loading<void>('top job', id: 'top-job', linear: true).show();
    final FluentBarEntry<void>? bottom = FluentBar.loading<void>('bottom job', id: 'bottom-job').atBottom().show();
    await harness.settle(tester);
    expect(top, isNotNull);
    expect(bottom, isNotNull);
    counter.start();

    int firstRebuilds = 0;
    int lastRebuilds = 0;
    final Stopwatch updateWatch = Stopwatch();

    for (int frame = 0; frame < _frames; frame++) {
      final double value = frame / _frames;
      updateWatch.start();
      top!.updateValue(value);
      bottom!.updateValue(1 - value);
      updateWatch.stop();
      await tester.pump(_frame);
      if (frame == _window - 1) {
        firstRebuilds = counter.total;
        counter.reset();
      }
      if (frame == _frames - _window) counter.reset();
      if (frame == _frames - 1) lastRebuilds = counter.total;
    }
    table.add('updateValue + pump, two bars', 2, updateWatch.elapsedMicroseconds / 1000, _frames * 2);
    table.print('progress per frame');
    debugPrint('rebuilds in the first $_window frames: $firstRebuilds, in the last $_window frames: $lastRebuilds');

    expect(findBar('top-job'), findsOneWidget);
    expect(findBar('bottom-job'), findsOneWidget);
    expect(lastRebuilds, lessThanOrEqualTo(firstRebuilds * 1.2 + 10), reason: 'rebuilds per frame grew over time');
    expect(tester.takeException(), isNull);
    harness.expectNoReports();
    checkInvariants(tester, harness);

    counter.stop();
    await harness.cleanup(tester);
  });

  testWidgets('a bar whose progress does not change is not rebuilt by progress updates of another bar', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final RebuildCounter counter = RebuildCounter();

    int calmBuilds = 0;
    FluentBar.info<void>('calm', id: 'calm').persistent().withContent((BuildContext context, FluentBarEntry<void> entry) {
      calmBuilds++;
      return const Text('calm bar');
    }).show();
    final FluentBarEntry<void>? busy = FluentBar.loading<void>('busy job', id: 'busy-job', linear: true).atBottom().show();
    await harness.settle(tester);
    counter.start();
    final int before = calmBuilds;

    for (int frame = 0; frame < 600; frame++) {
      busy!.updateValue(frame / 600);
      await tester.pump(_frame);
    }

    expect(calmBuilds, before, reason: 'the calm bar was rebuilt by progress of another bar');
    expect(counter.texts['calm bar'] ?? 0, 0);
    expect(counter.total, greaterThan(0), reason: 'the counter sees the busy bar');
    expect(tester.takeException(), isNull);

    counter.stop();
    await harness.cleanup(tester);
  });

  testWidgets('no timer is pending after progress bars are cleaned up', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);

    final FluentBarEntry<void>? top = FluentBar.loading<void>('top job', id: 'top-job', linear: true).show();
    final FluentBarEntry<void>? bottom = FluentBar.loading<void>('bottom job', id: 'bottom-job').atBottom().show();
    await harness.settle(tester);
    for (int frame = 0; frame < 300; frame++) {
      top!.updateValue(frame / 300);
      bottom!.updateFraction(frame, 300);
      await tester.pump(_frame);
    }
    top!.completeProgress();
    bottom!.failProgress();
    await harness.advance(tester, const Duration(seconds: 10));
    await harness.settle(tester);

    await harness.cleanup(tester);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
