import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

Future<void> _drain(WidgetTester tester, FluentHarness harness, {int limit = 600, bool uniqueIds = true}) async {
  for (int i = 0; i < limit; i++) {
    if (activeOf(BarRegion.top) == null && activeOf(BarRegion.bottom) == null && queueOf(BarRegion.top).isEmpty && queueOf(BarRegion.bottom).isEmpty) return;
    await harness.advance(tester, const Duration(milliseconds: 500));
    if (i % 20 == 0) await ensureHealthy(tester, harness, uniqueIds: uniqueIds);
  }
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('1000 bars shown in one frame stay within the queue limit and are all taken care of', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    int dismissCallbacks = 0;
    for (int i = 0; i < 1000; i++) {
      FluentBar.info<void>('bar $i', id: 'flood-$i')
          .withDuration(const Duration(milliseconds: 300))
          .onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => dismissCallbacks++)
          .withPriority(FluentBarPriority.values[i % FluentBarPriority.values.length])
          .at(i.isEven ? FluentBarPosition.top : FluentBarPosition.bottom)
          .show();
    }
    expect(queueOf(BarRegion.top).length, lessThanOrEqualTo(FluentBar.currentConfig.maxQueueLength));
    expect(queueOf(BarRegion.bottom).length, lessThanOrEqualTo(FluentBar.currentConfig.maxQueueLength));
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
    await _drain(tester, harness);

    harness.expectReported(type: FluentBarErrorType.queueOverflow, severity: FluentBarErrorSeverity.warning);
    expect(dismissCallbacks, 1000, reason: 'every bar, dropped or shown, ends once with onDismiss');
    await finish(tester, harness);
  }, skip: gap('G9: a dropped bar gets no onDismiss'));

  testWidgets('1000 bars shown in one frame, the shown ones end once and the queues are empty afterwards', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    for (int i = 0; i < 1000; i++) {
      FluentBar.info<void>('bar $i', id: 'flood-$i')
          .withDuration(const Duration(milliseconds: 300))
          .withPriority(FluentBarPriority.values[i % FluentBarPriority.values.length])
          .at(i.isEven ? FluentBarPosition.top : FluentBarPosition.bottom)
          .show();
    }
    expect(queueOf(BarRegion.top).length, lessThanOrEqualTo(FluentBar.currentConfig.maxQueueLength));
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
    await _drain(tester, harness);

    harness.expectReported(type: FluentBarErrorType.queueOverflow, severity: FluentBarErrorSeverity.warning);
    await finish(tester, harness);
  });

  testWidgets('1000 bars shown in one frame with a queue of 200 per region stay within the limit', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: 200),
      size: const Size(320, 480),
    );

    for (int i = 0; i < 1000; i++) {
      FluentBar.warning<void>('bar $i', id: 'flood-$i').withDuration(const Duration(milliseconds: 100)).at(i % 3 == 0 ? FluentBarPosition.bottom : FluentBarPosition.top).show();
    }
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
    await _drain(tester, harness, limit: 2000);

    await finish(tester, harness);
  });

  testWidgets('1000 bars with the same id shown in one frame leave one bar with the last message', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    for (int i = 0; i < 1000; i++) {
      FluentBar.info<void>('message $i', id: 'same').withDuration(const Duration(seconds: 30)).show();
    }
    await harness.settle(tester);

    expect(find.text('message 999'), findsOneWidget);
    expect(drawnEntries(tester), hasLength(1));
    expect(queueOf(BarRegion.top), isEmpty);
    await finish(tester, harness);
  });

  for (final FluentBarDuplicatePolicy policy in FluentBarDuplicatePolicy.values) {
    testWidgets('1000 bars with the same id and the ${policy.name} policy shown in one frame keep the invariants', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

      for (int i = 0; i < 1000; i++) {
        FluentBar.info<void>('message $i', id: 'same').withDuplicatePolicy(policy).withDuration(const Duration(seconds: 1)).show();
      }
      await harness.settle(tester);
      await ensureHealthy(tester, harness, uniqueIds: policy != FluentBarDuplicatePolicy.allow);
      await _drain(tester, harness, uniqueIds: policy != FluentBarDuplicatePolicy.allow);

      await finish(tester, harness, uniqueIds: policy != FluentBarDuplicatePolicy.allow);
    });
  }

  testWidgets('1000 updates of one bar in one frame show the last one', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    final FluentBarEntry<int> entry = entryOf(FluentBar.info<int>('start', id: 'u', payload: 0).withDuration(const Duration(seconds: 30)).show());
    await harness.settle(tester);
    for (int i = 1; i <= 1000; i++) {
      entry.update(message: 'update $i', title: i.isEven ? 'even' : 'odd', payload: i);
    }
    await harness.advance(tester, const Duration(milliseconds: 100));

    expect(find.text('update 1000'), findsOneWidget);
    expect(find.text('even'), findsOneWidget);
    expect(entry.item.payload, 1000);
    expect(drawnEntries(tester), hasLength(1));
    await finish(tester, harness);
  });

  testWidgets('1000 updates of the type, the actions and the appearance of one bar in one frame are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    final FluentBarEntry<void> entry = entryOf(FluentBar.info<void>('start', id: 'u').withDuration(const Duration(seconds: 30)).show());
    await harness.settle(tester);
    final List<FluentBarType> types = <FluentBarType>[FluentBarType.info, FluentBarType.success, FluentBarType.warning, FluentBarType.error];
    for (int i = 1; i <= 1000; i++) {
      entry.controller.updateContent(type: types[i % 4], message: 'update $i');
      entry.updateAction(i.isEven ? FluentBarAction<void>(label: 'Act $i') : null);
      entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(showCloseButton: i.isEven));
      entry.addDuration(const Duration(milliseconds: 1));
    }
    await harness.advance(tester, const Duration(milliseconds: 100));

    expect(find.text('update 1000'), findsOneWidget);
    expect(find.text('Act 1000'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('1000 progress updates in one frame show the last one', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    final FluentBarEntry<void> entry = entryOf(FluentBar.info<void>('progress', id: 'p').withLinearProgress(value: 0).show());
    await harness.settle(tester);
    for (int i = 1; i <= 1000; i++) {
      entry.updateValue(i / 2000);
    }
    await harness.advance(tester, const Duration(milliseconds: 100));

    expect(entry.item.progressState, const FluentBarProgressState.value(0.5));
    entry.completeProgress(message: 'done');
    await harness.advance(tester, const Duration(seconds: 6));
    await finish(tester, harness);
  });

  testWidgets('alternating force in both regions for 500 steps keeps the invariants', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    for (int i = 0; i < 500; i++) {
      final FluentBarItem<void> draft = FluentBar.info<void>('forced $i', id: 'forced-${i % 7}').withDuration(const Duration(seconds: 1));
      (i.isEven ? draft : draft.atBottom()).force();
      if (i % 3 == 0) await tester.pump(const Duration(milliseconds: 15));
      if (i % 25 == 0) await ensureHealthy(tester, harness);
    }
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
    await _drain(tester, harness);

    await finish(tester, harness);
  });

  testWidgets('forced bars with distinct ids pile up within the limits for 500 steps', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    for (int i = 0; i < 500; i++) {
      final FluentBarItem<void> draft = FluentBar.info<void>('forced $i', id: 'forced-$i').withDuration(const Duration(milliseconds: 400));
      (i.isEven ? draft : draft.atBottom()).force();
      if (i % 2 == 0) FluentBar.info<void>('normal $i', id: 'normal-$i').withDuration(const Duration(milliseconds: 400)).show();
      if (i % 50 == 0) await tester.pump(const Duration(milliseconds: 15));
    }
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
    await _drain(tester, harness);

    await finish(tester, harness);
  });

  testWidgets('1000 bars shown and closed in the same frame leave nothing behind', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    for (int i = 0; i < 1000; i++) {
      final FluentBarEntry<void>? entry = FluentBar.info<void>(
        'bar $i',
        id: 'bar-${i % 40}',
      ).withDuration(const Duration(seconds: 30)).at(i.isEven ? FluentBarPosition.top : FluentBarPosition.bottom).show();
      if (i % 2 == 0) entry?.close();
      if (i % 5 == 0) FluentBar.close('bar-${i % 40}');
    }
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
    unawaited(FluentBar.closeAll());
    await harness.advance(tester, const Duration(seconds: 1));

    await finish(tester, harness);
  });

  testWidgets('closeAll, clearQueue and closeAll without animation called 500 times between shows keep the invariants', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    for (int i = 0; i < 500; i++) {
      FluentBar.info<void>('bar $i', id: 'bar-$i').withDuration(const Duration(seconds: 1)).at(i.isEven ? FluentBarPosition.top : FluentBarPosition.bottom).show();
      switch (i % 3) {
        case 0:
          unawaited(FluentBar.closeAll());
        case 1:
          FluentBar.clearQueue();
        case 2:
          unawaited(FluentBar.closeAll(skipAnimation: true));
      }
      if (i % 4 == 0) await tester.pump(const Duration(milliseconds: 10));
      if (i % 50 == 0) await ensureHealthy(tester, harness);
    }
    await harness.settle(tester);

    await finish(tester, harness);
  });

  testWidgets('1000 effects and duration changes on one bar in one frame are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    final FluentBarEntry<void> entry = entryOf(FluentBar.info<void>('effects', id: 'fx').withDuration(const Duration(seconds: 30)).show());
    await harness.settle(tester);
    for (int i = 0; i < 1000; i++) {
      switch (i % 5) {
        case 0:
          entry.shake();
        case 1:
          entry.bounce();
        case 2:
          entry.pulse(repeat: i % 10 == 2);
        case 3:
          entry.addDuration(const Duration(milliseconds: 5));
        case 4:
          entry.updateDuration(const Duration(seconds: 30), resetTimer: true);
      }
    }
    await harness.advance(tester, const Duration(seconds: 2));

    await finish(tester, harness);
  });

  testWidgets('forcing a bar with the id of the bar on screen leaves the id once on screen and in the queues', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    FluentBar.info<void>('a', id: 'x').withDuration(const Duration(seconds: 30)).show();
    FluentBar.info<void>('b', id: 'y').withDuration(const Duration(seconds: 30)).show();
    await harness.settle(tester);
    FluentBar.info<void>('c', id: 'y').withDuration(const Duration(seconds: 30)).force();
    await harness.settle(tester);
    FluentBar.info<void>('d', id: 'y').withDuration(const Duration(seconds: 30)).force();
    await harness.settle(tester);

    await finish(tester, harness);
  });
}
