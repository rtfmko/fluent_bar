@Tags(<String>['stress'])
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import '../support/probes.dart';
import 'stress_support.dart';

const int _operations = 5000;
const int _pingPongs = 2000;
const int _closeRounds = 100;
const int _measuredOperations = 1500;

void _fillBoth(int perRegion, {String prefix = 'q', Set<String> tags = const <String>{}}) {
  for (int i = 0; i < perRegion * 2; i++) {
    FluentBarItem<void> item = FluentBar.info<void>('message $i', id: '$prefix-$i').persistent().withTags(tags);
    if (i.isOdd) item = item.atBottom();
    silently(item.show);
  }
}

int _mixedOperations(int count, int perRegion, Random random) {
  silently(() {
    for (int i = 0; i < count; i++) {
      final String id = 'q-${random.nextInt(perRegion * 2)}';
      switch (i % 3) {
        case 0:
          FluentBar.forceQueued(id: id);
        case 1:
          FluentBar.setPriority(id: id, newPriority: FluentBarPriority.values[random.nextInt(FluentBarPriority.values.length)]);
        default:
          FluentBar.force<void>(FluentBar.warning<void>('forced $i', id: 'f-${i % 7}').persistent().atBottom().forced());
      }
    }
  });
  return count;
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('five thousand force, force from queue and priority changes across both regions keep the queues consistent', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimingTable table = TimingTable();
    final Random random = Random(7);

    _fillBoth(stressQueueLimit ~/ 2);
    await tester.pump();

    final Stopwatch watch = Stopwatch()..start();
    for (int block = 0; block < _operations ~/ 50; block++) {
      _mixedOperations(50, stressQueueLimit ~/ 2, random);
      await tester.pump();
    }
    watch.stop();
    table.add('force / forceFromQueue / priority', stressQueueLimit, watch.elapsedMicroseconds / 1000, _operations);
    table.print('mixed operations');

    expect(tester.takeException(), isNull);
    expect(harness.errors, isEmpty);
    checkInvariants(tester, harness, uniqueIds: false);
    await expectRecovers(tester, harness);
  });

  testWidgets('the cost of a mixed queue operation grows less than linearly with the queue length', (WidgetTester tester) async {
    final Map<int, double> micros = <int, double>{};
    final TimingTable table = TimingTable();

    for (final int limit in <int>[10, 100]) {
      await harness.boot(tester, config: stressConfigWith(limit));
      _fillBoth(limit ~/ 2);
      await tester.pump();
      final Random random = Random(3);
      micros[limit] = measureMicros(() {}, () => _mixedOperations(_measuredOperations, limit ~/ 2, random));
      table.add('mixed queue operation', limit, micros[limit]! * _measuredOperations / 1000, _measuredOperations);
      await harness.cleanup(tester);
    }
    table.print('mixed operations complexity');

    expectLinearBound(micros[10]!, micros[100]!, 'mixed queue operation');
  });

  testWidgets('one bar moved between the regions two thousand times stays one bar', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimingTable table = TimingTable();

    final FluentBarEntry<void>? entry = FluentBar.info<void>('traveller', id: 'traveller').persistent().show();
    await harness.settle(tester);
    expect(entry, isNotNull);

    final Stopwatch watch = Stopwatch();
    for (int i = 0; i < _pingPongs; i++) {
      final FluentBarPosition target = i.isEven ? FluentBarPosition.bottom : FluentBarPosition.top;
      watch.start();
      entry!.patchBehavior((FluentBarBehavior b) => b.copyWith(position: target));
      watch.stop();
      await tester.pump();
    }
    table.add('relocate one bar', 1, watch.elapsedMicroseconds / 1000, _pingPongs);
    table.print('relocation ping-pong');

    await harness.settle(tester);
    expect(findBar('traveller'), findsOneWidget);
    expect(regionOf(entry!), BarRegion.top);
    expect(activeOf(BarRegion.top)?.item.id, 'traveller');
    expect(harness.dismissalsOf(entry), isEmpty);
    expect(tester.takeException(), isNull);
    checkInvariants(tester, harness);
    harness.expectNoReports();

    await harness.cleanup(tester);
  });

  testWidgets('a bar moved between busy regions two thousand times keeps the queues within the limit', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);

    _fillBoth(stressQueueLimit ~/ 2);
    final FluentBarEntry<void>? entry = silently(FluentBar.info<void>('traveller', id: 'traveller').persistent().show);
    await harness.settle(tester);
    expect(entry, isNotNull);

    for (int i = 0; i < _pingPongs; i++) {
      final FluentBarPosition target = i.isEven ? FluentBarPosition.bottom : FluentBarPosition.top;
      silently(() => entry!.patchBehavior((FluentBarBehavior b) => b.copyWith(position: target)));
      await tester.pump();
      if (i % 100 == 0) checkInvariants(tester, harness);
    }

    expect(tester.takeException(), isNull);
    expect(harness.errors, isEmpty);
    expect(harness.dismissalsOf(entry!).length, lessThanOrEqualTo(1));
    checkInvariants(tester, harness);
    await expectRecovers(tester, harness);
  });

  testWidgets('closeTag and closeAll on full queues, a hundred times over, leave nothing behind', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimingTable table = TimingTable();
    double closeTagMs = 0;
    double closeAllMs = 0;

    for (int round = 0; round < _closeRounds; round++) {
      _fillBoth(stressQueueLimit, tags: const <String>{'bulk'});
      await tester.pump();
      final Stopwatch tagWatch = Stopwatch()..start();
      final int closed = silently(() => FluentBar.closeTag('bulk'));
      tagWatch.stop();
      closeTagMs += tagWatch.elapsedMicroseconds / 1000;
      expect(closed, greaterThan(0));
      await tester.pump();

      _fillBoth(stressQueueLimit);
      await tester.pump();
      final Stopwatch allWatch = Stopwatch()..start();
      final Future<void> closing = silently(FluentBar.closeAll);
      allWatch.stop();
      closeAllMs += allWatch.elapsedMicroseconds / 1000;
      await closing;
      await harness.settle(tester);

      expect(queueOf(BarRegion.top), isEmpty, reason: 'round $round');
      expect(queueOf(BarRegion.bottom), isEmpty, reason: 'round $round');
      expect(activeOf(BarRegion.top), isNull, reason: 'round $round');
      expect(activeOf(BarRegion.bottom), isNull, reason: 'round $round');
    }
    table.add('closeTag on full queues', stressQueueLimit, closeTagMs, _closeRounds);
    table.add('closeAll on full queues', stressQueueLimit, closeAllMs, _closeRounds);
    table.print('close');

    expect(harness.errors, isEmpty);
    checkInvariants(tester, harness);
    await expectRecovers(tester, harness);
  });

  testWidgets('the cost of closeTag grows less than linearly with the queue length', (WidgetTester tester) async {
    final Map<int, double> micros = <int, double>{};

    for (final int limit in <int>[10, 100]) {
      await harness.boot(tester, config: stressConfigWith(limit));
      int closedTotal = 0;
      double total = 0;
      for (int round = 0; round < 20; round++) {
        _fillBoth(limit, tags: const <String>{'bulk'});
        await tester.pump();
        final Stopwatch watch = Stopwatch()..start();
        closedTotal += silently(() => FluentBar.closeTag('bulk'));
        watch.stop();
        total += watch.elapsedMicroseconds;
        await tester.pump();
      }
      micros[limit] = total / closedTotal;
      await harness.cleanup(tester);
    }

    expectLinearBound(micros[10]!, micros[100]!, 'closeTag per closed bar');
  });
}
