import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fluent_harness.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('a bar is shown, counted down and dismissed once', (WidgetTester tester) async {
    await harness.boot(tester);

    final FluentBarEntry<void>? entry = FluentBar.info<void>('Saved', id: 'saved').withDuration(const Duration(seconds: 2)).show();
    await harness.settle(tester);

    expect(entry, isNotNull);
    expect(findBar('saved'), findsOneWidget);
    expect(activeOf(BarRegion.top)?.item.id, 'saved');
    checkInvariants(tester, harness);

    await harness.advance(tester, const Duration(seconds: 3));

    expect(findBar('saved'), findsNothing);
    expect(harness.dismissalsOf(entry!), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
    checkInvariants(tester, harness);
    harness.expectNoReports();
    await harness.cleanup(tester);
  });

  testWidgets('waiting bars are visible in the queue of their region', (WidgetTester tester) async {
    await harness.boot(tester);

    FluentBar.info<void>('one', id: 'a').show();
    FluentBar.info<void>('two', id: 'b').show();
    FluentBar.info<void>('three', id: 'c').atBottom().show();
    await harness.settle(tester);

    expect(activeOf(BarRegion.top)?.item.id, 'a');
    expect(queueIds(BarRegion.top), <String?>['b']);
    expect(activeOf(BarRegion.bottom)?.item.id, 'c');
    expect(regionOf(activeOf(BarRegion.bottom)!), BarRegion.bottom);
    checkInvariants(tester, harness);
    await harness.cleanup(tester);
  });

  testWidgets('reports are collected and can be matched by type and severity', (WidgetTester tester) async {
    await harness.boot(tester, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1));

    FluentBar.info<void>('one', id: 'a').show();
    FluentBar.info<void>('two', id: 'b').show();
    FluentBar.info<void>('three', id: 'c').show();
    await harness.settle(tester);

    harness.expectReportedOnce(type: FluentBarErrorType.queueOverflow, severity: FluentBarErrorSeverity.warning);
    expect(harness.drops.values.expand((List<FluentBarDismissReason> r) => r), <FluentBarDismissReason>[FluentBarDismissReason.dropped]);
    checkInvariants(tester, harness);
    await harness.cleanup(tester);
  });

  testWidgets('the app can be booted on a small screen, right to left, with large text', (WidgetTester tester) async {
    await harness.boot(tester, size: const Size(320, 480), textDirection: TextDirection.rtl, textScale: 2.0);

    FluentBar.info<void>('A long message that has to wrap on a small screen', id: 'long').withTitle('Title').show();
    await harness.settle(tester);

    final Rect rect = barRect(tester, 'long');
    expect(rect.width, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
    await harness.cleanup(tester);
  });
}
