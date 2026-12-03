import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

const Widget _plainApp = MaterialApp(home: Scaffold(body: SizedBox.expand()));

class _Run {
  _Run(this.tester, this.harness, int seed) : random = Random(seed);

  final WidgetTester tester;
  final FluentHarness harness;
  final Random random;
  final List<FluentBarEntry<dynamic>> entries = <FluentBarEntry<dynamic>>[];
  final List<String> log = <String>[];
  int counter = 0;
  bool scopeRemoved = false;

  T pick<T>(List<T> values) => values[random.nextInt(values.length)];

  String poolId() => 'id-${random.nextInt(10)}';

  FluentBarEntry<dynamic>? someEntry() => entries.isEmpty ? null : pick(entries);

  FluentBarItem<void> draft(String id) {
    FluentBarItem<void> item =
        FluentBar.custom<void>(
              pick(<FluentBarType>[FluentBarType.info, FluentBarType.success, FluentBarType.warning, FluentBarType.error]),
              'm ${counter++}',
              title: random.nextBool() ? 'title' : null,
              id: id,
            )
            .withDuration(Duration(milliseconds: 500 + random.nextInt(3500)))
            .withPriority(pick(FluentBarPriority.values))
            .at(random.nextBool() ? FluentBarPosition.top : FluentBarPosition.bottom)
            .withDuplicatePolicy(pick(<FluentBarDuplicatePolicy>[FluentBarDuplicatePolicy.update, FluentBarDuplicatePolicy.ignore, FluentBarDuplicatePolicy.updateAndResetTimer]));
    if (random.nextInt(6) == 0) item = item.onShow((FluentBarItem<void> i) => boom('onShow'));
    if (random.nextInt(6) == 0) item = item.onDismiss((FluentBarItem<void> i, FluentBarMetrics m) => boom('onDismiss'));
    if (random.nextInt(8) == 0) item = item.withContent((BuildContext c, FluentBarEntry<void> e) => boom('builder'));
    if (random.nextInt(8) == 0) item = item.withLinearProgress(value: random.nextDouble());
    if (random.nextInt(8) == 0) item = item.withAction('Act', closeOnAction: random.nextBool(), onPressed: (FluentBarController<void> c, void p) => random.nextBool() ? boom('action') : null);
    if (random.nextInt(10) == 0) item = item.withCloseButton();
    return item;
  }

  Future<void> step(int index) async {
    if (scopeRemoved && random.nextInt(2) == 0) {
      await tester.pumpWidget(harness.app(config: quickConfig));
      scopeRemoved = false;
      log.add('$index recreate scope');
      return;
    }
    final int op = random.nextInt(22);
    switch (op) {
      case 0 || 1 || 2:
        final FluentBarEntry<void>? entry = draft(poolId()).show();
        if (entry != null) entries.add(entry);
        log.add('$index show');
      case 3:
        final FluentBarEntry<void>? entry = draft('forced-${counter++}').force();
        if (entry != null) entries.add(entry);
        log.add('$index force');
      case 4 || 5:
        final FluentBarEntry<dynamic>? entry = someEntry();
        entry?.controller.updateContent(message: 'u ${counter++}', title: random.nextBool() ? 'ut' : null, clearTitle: random.nextBool());
        log.add('$index update');
      case 6 || 7:
        someEntry()?.controller.close(reason: pick(<FluentBarDismissReason>[FluentBarDismissReason.manual, FluentBarDismissReason.force, FluentBarDismissReason.swipe]));
        log.add('$index close');
      case 8:
        FluentBar.close(poolId());
        log.add('$index close by id');
      case 9:
        someEntry()?.controller.patchBehavior((FluentBarBehavior b) => b.copyWith(position: random.nextBool() ? FluentBarPosition.top : FluentBarPosition.bottom));
        log.add('$index move');
      case 10:
        if (random.nextInt(4) == 0) unawaited(FluentBar.closeAll());
        log.add('$index closeAll');
      case 11:
        if (random.nextInt(3) == 0) FluentBar.clearQueue();
        log.add('$index clearQueue');
      case 12:
        if (random.nextInt(6) == 0) unawaited(FluentBar.closeAll(skipAnimation: true));
        log.add('$index closeAll without animation');
      case 13 || 14 || 15:
        await tester.pump(Duration(milliseconds: 20 + random.nextInt(2500)));
        log.add('$index time');
      case 16:
        FluentBar.setPriority(id: poolId(), priority: pick(FluentBarPriority.values));
        log.add('$index priority');
      case 17:
        final FluentBarEntry<dynamic>? entry = someEntry();
        entry?.controller.updateProgress(FluentBarProgressState.value(random.nextDouble()));
        if (random.nextInt(4) == 0) entry?.controller.completeProgress(message: 'done');
        log.add('$index progress');
      case 18:
        final FluentBarEntry<dynamic>? entry = someEntry();
        switch (random.nextInt(5)) {
          case 0:
            entry?.controller.addDuration(const Duration(seconds: 1));
          case 1:
            entry?.controller.pause();
          case 2:
            entry?.controller.resume();
          case 3:
            entry?.controller.shake();
          case 4:
            entry?.controller.updateDuration(const Duration(seconds: 2), resetTimer: true);
        }
        log.add('$index timer or effect');
      case 19:
        final Finder texts = find.byType(Text);
        if (texts.evaluate().isNotEmpty) {
          await tester.tap(texts.at(random.nextInt(texts.evaluate().length)), warnIfMissed: false);
        }
        log.add('$index tap');
      case 20:
        FluentBar.updateConfig(
          quickConfig.copyWith(
            defaultDuration: Duration(seconds: 1 + random.nextInt(4)),
            defaultShowTimeoutBar: random.nextBool(),
          ),
        );
        log.add('$index config');
      case 21:
        if (random.nextInt(5) == 0 && !scopeRemoved) {
          await tester.pumpWidget(_plainApp);
          scopeRemoved = true;
          log.add('$index remove scope');
        } else {
          tester.view.viewInsets = FakeViewPadding(bottom: random.nextBool() ? 0 : 250);
          log.add('$index keyboard');
        }
    }
    await tester.pump();
  }
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  for (int seed = 1; seed <= 20; seed++) {
    testWidgets('a random mix of calls with seed $seed keeps the invariants and recovers', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: const Size(320, 480));
      addTearDown(tester.view.resetViewInsets);
      final _Run run = _Run(tester, harness, seed);

      for (int i = 0; i < 200; i++) {
        await run.step(i);
        try {
          await ensureHealthy(tester, harness);
        } catch (_) {
          debugPrint('seed $seed failed at step $i, last steps: ${run.log.reversed.take(8).toList().reversed.join(' | ')}');
          rethrow;
        }
      }

      tester.view.resetViewInsets();
      await tester.pumpWidget(harness.app(config: quickConfig));
      FluentBar.updateConfig(quickConfig);
      await finish(tester, harness);
    });
  }
}
