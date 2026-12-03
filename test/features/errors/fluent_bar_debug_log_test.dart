import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();
  final List<String> printed = <String>[];
  void capture(String description, Future<void> Function(WidgetTester tester) body) {
    testWidgets(description, (WidgetTester tester) async {
      printed.clear();
      final DebugPrintCallback original = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) => printed.add(message ?? '');
      try {
        await body(tester);
      } finally {
        debugPrint = original;
      }
    });
  }

  void warn() => FluentBar.info<void>('a', id: 'a').withProgress(const FluentBarProgressState.value(0.5)).show()!.updateValue(double.nan);

  Future<void> boot(WidgetTester tester, FluentBarConfig config) async {
    await harness.boot(tester, config: config);
    await harness.settle(tester);
  }

  capture('without a filter or a logger a report is printed with debugPrint', (WidgetTester tester) async {
    await boot(tester, quickConfig);
    warn();

    expect(printed.where((String line) => line.contains('[FluentBar]')), hasLength(1));
    expect(printed, hasLength(6));
    expect(printed.where((String line) => line.contains(' -> ')), hasLength(1), reason: 'the title names where the report comes from');
    await harness.cleanup(tester);
  });

  capture('a filter that returns false prints nothing, the handlers still get the report', (WidgetTester tester) async {
    await boot(tester, quickConfig.copyWith(debugLogFilter: (FluentBarException error) => false));
    warn();

    expect(printed, isEmpty);
    harness.expectReported(severity: FluentBarErrorSeverity.warning);
    await harness.cleanup(tester);
  });

  capture('a filter can keep out warnings and let errors through', (WidgetTester tester) async {
    await boot(tester, quickConfig.copyWith(debugLogFilter: (FluentBarException error) => !error.severity.isWarning));
    warn();
    expect(printed, isEmpty);

    FluentBar.info<void>('c', id: 'c').atBottom().onShow((FluentBarItem<void> item) => throw StateError('boom')).show();
    await harness.settle(tester);
    expect(printed.where((String line) => line.contains('[FluentBar]')), isNotEmpty);
    await harness.cleanup(tester);
  });

  capture('a logger gets every line instead of debugPrint', (WidgetTester tester) async {
    final List<String> logged = <String>[];
    await boot(tester, quickConfig.copyWith(debugLogger: logged.add));
    warn();

    expect(logged, hasLength(6));
    expect(logged[1], contains('WARNING'));
    expect(printed, isEmpty);
    await harness.cleanup(tester);
  });

  capture('a throwing filter is printed and the report is printed too', (WidgetTester tester) async {
    await boot(tester, quickConfig.copyWith(debugLogFilter: (FluentBarException error) => throw StateError('filter')));
    warn();

    expect(printed.first, contains('debugLogFilter threw'));
    expect(printed.where((String line) => line.contains('[WARNING]')), hasLength(1));
    harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
    await harness.cleanup(tester);
  });

  capture('a throwing logger falls back to debugPrint for each line', (WidgetTester tester) async {
    await boot(tester, quickConfig.copyWith(debugLogger: (String line) => throw StateError('logger')));
    warn();

    expect(printed.where((String line) => line.contains('debugLogger threw')), hasLength(6));
    expect(printed.where((String line) => line.contains('[WARNING]')), hasLength(1));
    harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 1);
    await harness.cleanup(tester);
  });

  capture('a report caused by the logger itself is printed with debugPrint, not lost and not looped', (WidgetTester tester) async {
    final List<String> logged = <String>[];
    bool isFirst = true;
    await boot(
      tester,
      quickConfig.copyWith(
        debugLogger: (String line) {
          logged.add(line);
          if (!isFirst) return;
          isFirst = false;
          FluentBar.info<void>('b', id: 'b').withProgress(const FluentBarProgressState.value(0.5)).show()!.updateValue(double.nan);
        },
      ),
    );
    warn();

    expect(logged, hasLength(6));
    expect(printed.where((String line) => line.contains('[WARNING]')), hasLength(1));
    harness.expectReported(severity: FluentBarErrorSeverity.warning, count: 2);
    await harness.cleanup(tester);
  });

  capture('a new filter given by updateConfig is used', (WidgetTester tester) async {
    await boot(tester, quickConfig);
    FluentBar.updateConfig(FluentBar.currentConfig.copyWith(debugLogFilter: (FluentBarException error) => false));
    warn();

    expect(printed, isEmpty);
    await harness.cleanup(tester);
  });

  test('copyWith keeps the filter and the logger, the clear flags remove them', () {
    bool filter(FluentBarException error) => true;
    void logger(String line) {}
    final FluentBarConfig config = FluentBarConfig(debugLogFilter: filter, debugLogger: logger);

    expect(config.copyWith(maxQueueLength: 3).debugLogFilter, same(filter));
    expect(config.copyWith(maxQueueLength: 3).debugLogger, same(logger));
    expect(config.copyWith(clearDebugLogFilter: true).debugLogFilter, isNull);
    expect(config.copyWith(clearDebugLogger: true).debugLogger, isNull);
    expect(config, const FluentBarConfig(), reason: 'functions are not part of ==');
    expect(config.hasSameDebugLogAs(const FluentBarConfig()), isFalse);
  });
}
