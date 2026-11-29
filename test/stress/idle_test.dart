@Tags(<String>['stress'])
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import '../support/probes.dart';
import 'stress_support.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('full queues of persistent bars hold no timer while nothing happens', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimerTracker tracker = TimerTracker();

    await tracker.run(() async {
      for (int i = 0; i < 2 * (stressQueueLimit + 1); i++) {
        FluentBarItem<void> item = FluentBar.info<void>('message $i', id: 'idle-$i').persistent();
        if (i.isOdd) item = item.atBottom();
        silently(item.show);
      }
      await harness.settle(tester);
      await harness.advance(tester, const Duration(minutes: 5));
    });

    expect(tracker.activePeriodic, isEmpty, reason: tracker.describe(tracker.activePeriodic));
    expect(tracker.active, isEmpty, reason: tracker.describe(tracker.active));

    await harness.cleanup(tester);
  });

  testWidgets('updating a visible bar with the same content a thousand times does not rebuild it', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final RebuildCounter counter = RebuildCounter();

    final FluentBarEntry<void>? entry = FluentBar.info<void>('same', id: 'same').persistent().show();
    await harness.settle(tester);
    entry!.update(message: 'same');
    await tester.pump();
    counter.start();
    counter.reset();

    for (int i = 0; i < 1000; i++) {
      entry.update(message: 'same');
      if (i % 10 == 0) await tester.pump();
    }
    await tester.pump();

    expect(counter.total, 0, reason: 'unchanged content rebuilt the bar ${counter.total} times');

    entry.update(message: 'changed');
    await tester.pump();
    expect(counter.total, greaterThan(0), reason: 'the counter sees a real change');

    counter.stop();
    await harness.cleanup(tester);
  });

  testWidgets('time passing for several minutes with full queues and a visible bar of each region leaves nothing pending', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);

    for (int i = 0; i < 2 * (stressQueueLimit + 1); i++) {
      FluentBarItem<void> item = FluentBar.info<void>('message $i', id: 'timed-$i').withDuration(const Duration(seconds: 3));
      if (i.isOdd) item = item.atBottom();
      silently(item.show);
    }
    await harness.settle(tester);
    for (int i = 0; i < 100; i++) {
      await harness.advance(tester, const Duration(seconds: 4));
    }
    await harness.settle(tester);

    expect(queueOf(BarRegion.top), isEmpty);
    expect(queueOf(BarRegion.bottom), isEmpty);
    expect(activeOf(BarRegion.top), isNull);
    expect(activeOf(BarRegion.bottom), isNull);
    checkInvariants(tester, harness);
    harness.expectNoReports();

    await harness.cleanup(tester);
  });
}
