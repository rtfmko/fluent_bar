@Tags(<String>['stress'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'stress_support.dart';

const int _bars = 200;
const int _updatesPerBar = 1000;
const int _smallBars = 20;
const int _measuredRounds = 100;

List<FluentBarEntry<void>> _showBars(int count, {String prefix = 'bar'}) {
  final List<FluentBarEntry<void>> entries = <FluentBarEntry<void>>[];
  for (int i = 0; i < count; i++) {
    FluentBarItem<void> item = FluentBar.info<void>('message $i', id: '$prefix-$i').persistent();
    if (i.isOdd) item = item.atBottom();
    final FluentBarEntry<void>? entry = silently(item.show);
    if (entry != null) entries.add(entry);
  }
  return entries;
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('two hundred bars are each updated a thousand times through their entry', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimingTable table = TimingTable();

    final List<FluentBarEntry<void>> entries = _showBars(_bars);
    await tester.pump();
    expect(entries, hasLength(_bars));

    final Stopwatch watch = Stopwatch()..start();
    for (int round = 0; round < _updatesPerBar; round++) {
      for (final FluentBarEntry<void> entry in entries) {
        entry.update(message: 'round $round');
      }
    }
    watch.stop();
    table.add('entry.update on shown and queued', _bars, watch.elapsedMicroseconds / 1000, _bars * _updatesPerBar);
    table.print('updates through entry');

    await tester.pump();
    expect(find.text('round ${_updatesPerBar - 1}'), findsNWidgets(2));
    expect(queueOf(BarRegion.top), hasLength(_bars ~/ 2 - 1));
    expect(queueOf(BarRegion.bottom), hasLength(_bars ~/ 2 - 1));
    for (final FluentBarEntry<void> entry in entries) {
      expect(entry.item.message, 'round ${_updatesPerBar - 1}');
    }
    checkInvariants(tester, harness);
    harness.expectNoReports();

    await harness.cleanup(tester);
  });

  testWidgets('two hundred bars are each shown again a thousand times with the same id', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimingTable table = TimingTable();

    final List<FluentBarEntry<void>> entries = _showBars(_bars);
    await tester.pump();
    harness.clear();

    final Stopwatch watch = Stopwatch()..start();
    for (int round = 0; round < _updatesPerBar; round++) {
      for (int i = 0; i < _bars; i++) {
        FluentBarItem<void> item = FluentBar.info<void>('again $round', id: 'bar-$i').persistent();
        if (i.isOdd) item = item.atBottom();
        item.show();
      }
    }
    watch.stop();
    table.add('show again with the same id', _bars, watch.elapsedMicroseconds / 1000, _bars * _updatesPerBar);
    table.print('duplicate updates');

    await tester.pump();
    expect(queueOf(BarRegion.top), hasLength(_bars ~/ 2 - 1));
    expect(queueOf(BarRegion.bottom), hasLength(_bars ~/ 2 - 1));
    expect(find.text('again ${_updatesPerBar - 1}'), findsNWidgets(2));
    for (final FluentBarEntry<void> entry in entries) {
      expect(entry.item.message, 'again ${_updatesPerBar - 1}');
    }
    checkInvariants(tester, harness);
    harness.expectNoReports();

    await harness.cleanup(tester);
  });

  testWidgets('the cost of an update does not grow with the number of bars', (WidgetTester tester) async {
    final Map<int, double> micros = <int, double>{};
    final TimingTable table = TimingTable();

    for (final int count in <int>[_smallBars, _bars]) {
      await harness.boot(tester, config: stressConfig);
      final List<FluentBarEntry<void>> entries = _showBars(count);
      await tester.pump();
      micros[count] = measureMicros(() {}, () {
        for (int round = 0; round < _measuredRounds; round++) {
          for (final FluentBarEntry<void> entry in entries) {
            entry.update(message: 'measure $round');
          }
        }
        return _measuredRounds * entries.length;
      });
      table.add('entry.update', count, micros[count]! * _measuredRounds * count / 1000, _measuredRounds * count);

      micros[-count] = measureMicros(() {}, () {
        for (int round = 0; round < _measuredRounds; round++) {
          for (int i = 0; i < count; i++) {
            FluentBarItem<void> item = FluentBar.info<void>('measure $round', id: 'bar-$i').persistent();
            if (i.isOdd) item = item.atBottom();
            item.show();
          }
        }
        return _measuredRounds * count;
      });
      table.add('show again with the same id', count, micros[-count]! * _measuredRounds * count / 1000, _measuredRounds * count);
      await harness.cleanup(tester);
    }
    table.print('update complexity');

    expectLinearBound(micros[_smallBars]!, micros[_bars]!, 'entry.update');
    expectLinearBound(micros[-_smallBars]!, micros[-_bars]!, 'show again with the same id');
  });

  testWidgets('updates of other bars do not rebuild a visible bar', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);

    int stillBuilds = 0;
    int queuedBuilds = 0;
    FluentBar.info<void>('still', id: 'still').persistent().withContent((BuildContext context, FluentBarEntry<void> entry) {
      stillBuilds++;
      return const Text('still bar');
    }).show();
    FluentBar.info<void>('queued', id: 'queued').persistent().withContent((BuildContext context, FluentBarEntry<void> entry) {
      queuedBuilds++;
      return const Text('queued bar');
    }).show();
    final FluentBarEntry<void>? busy = FluentBar.info<void>('busy', id: 'busy').persistent().atBottom().show();
    await harness.settle(tester);
    final List<FluentBarEntry<void>> others = _showBars(20, prefix: 'other');
    await harness.settle(tester);

    final int stillBefore = stillBuilds;
    for (int round = 0; round < 500; round++) {
      busy!.update(message: 'busy $round');
      for (final FluentBarEntry<void> entry in others.skip(1)) {
        entry.update(message: 'other $round');
      }
      if (round % 10 == 0) await tester.pump();
    }
    await harness.settle(tester);

    expect(find.text('still bar'), findsOneWidget);
    expect(stillBuilds, stillBefore, reason: 'the visible bar was rebuilt by updates of other bars');
    expect(queuedBuilds, 0, reason: 'a queued bar was built');
    harness.expectNoReports();

    await harness.cleanup(tester);
  });
}
