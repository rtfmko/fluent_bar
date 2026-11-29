@Tags(<String>['stress'])
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'stress_support.dart';

const int _floodSize = 10000;
const int _measuredShows = 2000;

int _serial = 0;

void _show(String prefix, {bool bottom = false, FluentBarPriority priority = FluentBarPriority.normal}) {
  final int n = _serial++;
  FluentBarItem<void> item = FluentBar.info<void>('message $n', id: '$prefix-$n').persistent().withPriority(priority);
  if (bottom) item = item.atBottom();
  silently(item.show);
}

void _fill(int limit) {
  for (int i = 0; i < limit + 1; i++) {
    _show('fill');
    _show('fill', bottom: true);
  }
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('both queues are filled to the limit and ten thousand more shows are turned away within the limit', (WidgetTester tester) async {
    await harness.boot(tester, config: stressConfig);
    final TimingTable table = TimingTable();

    _fill(stressQueueLimit);
    await tester.pump();
    expect(queueOf(BarRegion.top), hasLength(stressQueueLimit));
    expect(queueOf(BarRegion.bottom), hasLength(stressQueueLimit));
    harness.clear();

    final Stopwatch watch = Stopwatch()..start();
    for (int i = 0; i < _floodSize; i++) {
      _show('flood', bottom: i.isOdd, priority: FluentBarPriority.values[i % FluentBarPriority.values.length]);
    }
    watch.stop();
    table.add('overflow shows, mixed priority', stressQueueLimit, watch.elapsedMicroseconds / 1000, _floodSize);
    table.print('overflow');

    expect(queueOf(BarRegion.top).length, lessThanOrEqualTo(stressQueueLimit));
    expect(queueOf(BarRegion.bottom).length, lessThanOrEqualTo(stressQueueLimit));
    expect(activeOf(BarRegion.top), isNotNull);
    expect(activeOf(BarRegion.bottom), isNotNull);
    expect(harness.drops.length, greaterThan(_floodSize ~/ 2), reason: 'bars that did not fit were reported as dropped');
    checkInvariants(tester, harness);
    expect(harness.errors, isEmpty);
    expect(harness.warnings.every((FluentBarException e) => e.type == FluentBarErrorType.queueOverflow), isTrue, reason: 'only overflow warnings are reported');

    await harness.cleanup(tester);
  });

  testWidgets('the cost of a show into a full queue grows less than linearly with the queue length', (WidgetTester tester) async {
    final Map<int, double> micros = <int, double>{};
    final TimingTable table = TimingTable();

    for (final int limit in <int>[10, 100]) {
      await harness.boot(tester, config: stressConfigWith(limit));
      _fill(limit);
      await tester.pump();
      micros[limit] = measureMicros(() {}, () {
        for (int i = 0; i < _measuredShows; i++) {
          _show('measure', bottom: i.isOdd);
        }
        return _measuredShows;
      });
      table.add('show into full queue', limit, micros[limit]! * _measuredShows / 1000, _measuredShows);
      await harness.cleanup(tester);
    }
    table.print('overflow complexity');

    expectLinearBound(micros[10]!, micros[100]!, 'show into a full queue');
  });

  testWidgets('a high priority show into a full queue of low priority bars is not slower than linear', (WidgetTester tester) async {
    final Map<int, double> micros = <int, double>{};

    for (final int limit in <int>[10, 100]) {
      await harness.boot(tester, config: stressConfigWith(limit));
      for (int i = 0; i < limit + 1; i++) {
        _show('low', priority: FluentBarPriority.low);
      }
      await tester.pump();
      micros[limit] = measureMicros(() {}, () {
        for (int i = 0; i < _measuredShows; i++) {
          _show('urgent', priority: FluentBarPriority.critical);
        }
        return _measuredShows;
      });
      expect(queueOf(BarRegion.top).length, lessThanOrEqualTo(limit));
      await harness.cleanup(tester);
    }

    expectLinearBound(micros[10]!, micros[100]!, 'critical show into a full queue');
  });
}
