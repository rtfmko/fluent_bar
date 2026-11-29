import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const int stressQueueLimit = 100;

const double linearBoundForTenfold = 20;

final FluentBarConfig stressConfig = const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero).copyWith(maxQueueLength: stressQueueLimit);

FluentBarConfig stressConfigWith(int maxQueueLength) => stressConfig.copyWith(maxQueueLength: maxQueueLength);

class TimingRow {
  TimingRow(this.scenario, this.size, this.totalMs, this.operations);

  final String scenario;
  final int size;
  final double totalMs;
  final int operations;

  double get microsPerOperation => operations == 0 ? 0 : totalMs * 1000 / operations;
}

class TimingTable {
  final List<TimingRow> rows = <TimingRow>[];

  void add(String scenario, int size, double totalMs, int operations) => rows.add(TimingRow(scenario, size, totalMs, operations));

  void print(String title) {
    final StringBuffer buffer = StringBuffer('stress timings: $title\nscenario | N | total ms | us per op\n');
    for (final TimingRow row in rows) {
      buffer.writeln('${row.scenario} | ${row.size} | ${row.totalMs.toStringAsFixed(1)} | ${row.microsPerOperation.toStringAsFixed(1)}');
    }
    debugPrint(buffer.toString());
  }
}

double measureMicros(void Function() prepare, int Function() body, {int runs = 3}) {
  double best = double.infinity;
  for (int run = 0; run < runs; run++) {
    prepare();
    final Stopwatch watch = Stopwatch()..start();
    final int operations = body();
    watch.stop();
    final double perOperation = watch.elapsedMicroseconds / operations;
    if (perOperation < best) best = perOperation;
  }
  return best;
}

void expectLinearBound(double small, double large, String what, {double bound = linearBoundForTenfold}) {
  final double ratio = large / (small <= 0 ? 0.001 : small);
  debugPrint('ratio $what: ${ratio.toStringAsFixed(2)} (small ${small.toStringAsFixed(1)} us, large ${large.toStringAsFixed(1)} us)');
  expect(ratio, lessThan(bound), reason: '$what: per-operation time grew ${ratio.toStringAsFixed(1)}x for a 10x size');
}

T silently<T>(T Function() body) {
  final DebugPrintCallback previous = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {};
  try {
    return body();
  } finally {
    debugPrint = previous;
  }
}
