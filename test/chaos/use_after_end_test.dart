import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

final List<(String, void Function(FluentBarEntry<void> entry))> _calls = <(String, void Function(FluentBarEntry<void> entry))>[
  ('update', (FluentBarEntry<void> e) => e.update(message: 'late', title: 'late')),
  ('updateContent with a new type', (FluentBarEntry<void> e) => e.controller.updateContent(message: 'late', type: FluentBarType.error)),
  ('updateAction', (FluentBarEntry<void> e) => e.updateAction(const FluentBarAction<void>(label: 'late'))),
  ('removeAction', (FluentBarEntry<void> e) => e.removeAction()),
  ('updateValue', (FluentBarEntry<void> e) => e.updateValue(0.5)),
  ('updateBytes', (FluentBarEntry<void> e) => e.updateBytes(1, 2)),
  ('updateProgress', (FluentBarEntry<void> e) => e.updateProgress(const FluentBarProgressState.indeterminate())),
  ('completeProgress', (FluentBarEntry<void> e) => e.completeProgress(message: 'late')),
  ('failProgress with retry', (FluentBarEntry<void> e) => e.failProgress(message: 'late', retryLabel: 'Retry', onRetry: () {})),
  ('cancelProgress with dismiss', (FluentBarEntry<void> e) => e.cancelProgress(dismiss: true)),
  ('close', (FluentBarEntry<void> e) => e.close()),
  ('close with another reason', (FluentBarEntry<void> e) => e.close(reason: FluentBarDismissReason.force)),
  ('patchAppearance', (FluentBarEntry<void> e) => e.patchAppearance((FluentBarAppearance<void> a) => a)),
  ('patchBehavior', (FluentBarEntry<void> e) => e.patchBehavior((FluentBarBehavior b) => b)),
  ('updateBehavior', (FluentBarEntry<void> e) => e.controller.makePersistent()),
  ('updateAppearance', (FluentBarEntry<void> e) => e.controller.patchAppearance((FluentBarAppearance<void> current) => const FluentBarAppearance<void>())),
  ('addDuration', (FluentBarEntry<void> e) => e.addDuration(const Duration(seconds: 5))),
  ('subtractDuration', (FluentBarEntry<void> e) => e.subtractDuration(const Duration(seconds: 1))),
  ('updateDuration with a reset', (FluentBarEntry<void> e) => e.updateDuration(const Duration(seconds: 5), resetTimer: true)),
  ('makePersistent', (FluentBarEntry<void> e) => e.makePersistent()),
  ('pause', (FluentBarEntry<void> e) => e.pause()),
  ('resume', (FluentBarEntry<void> e) => e.resume()),
  ('shake', (FluentBarEntry<void> e) => e.shake(repeat: true)),
  ('bounce', (FluentBarEntry<void> e) => e.bounce(repeat: true)),
  ('pulse', (FluentBarEntry<void> e) => e.pulse(repeat: true)),
  ('heartbeat', (FluentBarEntry<void> e) => e.heartbeat(repeat: true)),
  ('customEffect', (FluentBarEntry<void> e) => e.customEffect(repeat: true)),
  ('triggerEffect', (FluentBarEntry<void> e) => e.triggerEffect(FluentBarEffect.shake, repeat: true)),
  ('setLoading', (FluentBarEntry<void> e) => e.controller.setLoading(isLoading: true)),
  ('handleAction', (FluentBarEntry<void> e) => unawaited(e.controller.handleAction(onPressed: (FluentBarController<void> c, void p) {}))),
];

Future<void> _callEverything(WidgetTester tester, FluentHarness harness, FluentBarEntry<void> entry) async {
  for (final (String, void Function(FluentBarEntry<void>)) call in _calls) {
    expect(() => call.$2(entry), returnsNormally, reason: call.$1);
    await tester.pump();
  }
  await harness.advance(tester, const Duration(seconds: 1));
}

void _expectLeftAlone(WidgetTester tester, FluentHarness harness, FluentBarEntry<void> entry, {List<FluentBarDismissReason>? reasons}) {
  expect(harness.dismissalsOf(entry), reasons ?? hasLength(1), reason: 'the bar ends once');
  expect(findBar(entry.item.id ?? ''), findsNothing, reason: 'the bar does not come back');
  for (final BarRegion region in BarRegion.values) {
    expect(activeOf(region), isNull, reason: '${region.name} has no active bar');
    expect(queueOf(region), isEmpty, reason: '${region.name} queue is empty');
  }
}

FluentBarEntry<void> _show(String id, {bool progress = true}) {
  final FluentBarItem<void> draft = FluentBar.info<void>('subject', id: id).withDuration(const Duration(seconds: 2));
  return entryOf((progress ? draft.withLinearProgress(value: 0.3) : draft).show());
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('every call on a bar that timed out is ignored', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject', progress: false);
    await harness.settle(tester);
    await harness.advance(tester, const Duration(seconds: 3));
    await harness.settle(tester);
    expect(harness.dismissalsOf(entry), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
    await _callEverything(tester, harness, entry);

    _expectLeftAlone(tester, harness, entry, reasons: <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
    await finish(tester, harness);
  });

  testWidgets('every call on a bar that was closed by hand is ignored', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    entry.close();
    await harness.advance(tester, const Duration(seconds: 1));
    await _callEverything(tester, harness, entry);

    _expectLeftAlone(tester, harness, entry, reasons: <FluentBarDismissReason>[FluentBarDismissReason.manual]);
    await finish(tester, harness);
  });

  testWidgets('every call on a bar removed by closeAll without animation is ignored', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    final FluentBarEntry<void> queued = entryOf(FluentBar.info<void>('queued', id: 'queued').show());
    await harness.settle(tester);
    unawaited(FluentBar.closeAll(skipAnimation: true));
    await harness.advance(tester, const Duration(seconds: 1));
    await _callEverything(tester, harness, entry);
    await _callEverything(tester, harness, queued);

    expect(harness.dismissalsOf(entry), hasLength(1));
    expect(harness.dismissalsOf(queued), hasLength(1));
    expect(activeOf(BarRegion.top), isNull);
    expect(queueOf(BarRegion.top), isEmpty);
    await finish(tester, harness);
  });

  testWidgets('every call on a bar ended by closeAll is ignored', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    unawaited(FluentBar.closeAll());
    await harness.advance(tester, const Duration(seconds: 1));
    await _callEverything(tester, harness, entry);

    _expectLeftAlone(tester, harness, entry);
    await finish(tester, harness);
  });

  testWidgets('every call on a bar whose controller was disposed is ignored', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    (entry.controller as FluentBarControllerImpl<void>).dispose();
    await _callEverything(tester, harness, entry);
    await harness.advance(tester, const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
    checkInvariants(tester, harness);
    await recover(tester, harness);
    await harness.cleanup(tester);
  });

  testWidgets('a controller disposed twice and used afterwards is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    final FluentBarControllerImpl<void> controller = entry.controller as FluentBarControllerImpl<void>;
    controller.dispose();
    expect(controller.dispose, returnsNormally);
    expect(controller.stateNotifier.value.isDismissed || controller.isDisposed, isTrue);
    await _callEverything(tester, harness, entry);

    await recover(tester, harness);
    await harness.cleanup(tester);
  });

  testWidgets('every call on a bar whose scope was removed is ignored or survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    FluentBar.info<void>('queued', id: 'queued').show();
    await harness.settle(tester);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox.expand())));
    await tester.pump();
    await _callEverything(tester, harness, entry);
    FluentBar.close('queued');
    unawaited(FluentBar.closeAll(skipAnimation: true));
    await tester.pump(const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
    expect(FluentBar.topActiveItem, isNull);
    await harness.cleanup(tester);
  });

  testWidgets('a bar that was closed twice ends once', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    entry.close();
    entry.close(reason: FluentBarDismissReason.force);
    FluentBar.close('subject', reason: FluentBarDismissReason.swipe);
    await harness.advance(tester, const Duration(milliseconds: 1));
    entry.close();
    await harness.advance(tester, const Duration(seconds: 1));
    entry.close();
    FluentBar.close('subject');

    expect(harness.dismissalsOf(entry), hasLength(1));
    await finish(tester, harness);
  });

  testWidgets('a dismissed bar that is forced does not come back', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    entry.close();
    await harness.advance(tester, const Duration(seconds: 1));
    entry.force();
    FluentBar.force(entry.item);
    await harness.settle(tester);
    await harness.advance(tester, const Duration(seconds: 3));

    expect(harness.dismissalsOf(entry), hasLength(1));
    expect(drawnEntries(tester).where((FluentBarEntry<dynamic> e) => identical(e, entry)), isEmpty);
    expect(activeOf(BarRegion.top)?.controller, isNot(same(entry.controller)));
    await finish(tester, harness);
  });

  testWidgets('a dismissed bar that is forced from the queue by id does not come back', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    entry.close();
    await harness.advance(tester, const Duration(seconds: 1));
    FluentBar.forceQueued(id: 'subject');
    FluentBar.setPriority(id: 'subject', priority: FluentBarPriority.critical);
    await harness.settle(tester);

    expect(findBar('subject'), findsNothing);
    expect(harness.dismissalsOf(entry), hasLength(1));
    await finish(tester, harness);
  });

  testWidgets('a bar that was forced twice is not shown twice', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('occupant', id: 'occupant').withDuration(const Duration(seconds: 30)).show();
    final FluentBarEntry<void> queued = entryOf(FluentBar.info<void>('queued', id: 'queued').withDuration(const Duration(seconds: 30)).show());
    await harness.settle(tester);
    queued.force();
    queued.force();
    FluentBar.forceQueued(id: 'queued');
    await harness.settle(tester);

    expect(findBar('queued'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('a bar dropped by a full queue ends at once and ignores every call', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: 1),
    );

    FluentBar.info<void>('a', id: 'a').withDuration(const Duration(seconds: 30)).show();
    FluentBar.info<void>('b', id: 'b').withDuration(const Duration(seconds: 30)).show();
    int ended = 0;
    final FluentBarEntry<void>? dropped = FluentBar.info<void>('c', id: 'c').onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => ended++).show();
    await harness.settle(tester);

    expect(dropped, isNotNull);
    expect(ended, 1);
    await _callEverything(tester, harness, dropped!);
    expect(ended, 1);
    await finish(tester, harness);
  }, skip: gap('G9: show() returns null for a dropped bar and it gets no onDismiss'));

  testWidgets('notifiers of an ended bar can still be listened to and removed', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = _show('subject');
    await harness.settle(tester);
    int notified = 0;
    void listener() => notified++;
    entry.controller.stateNotifier.addListener(listener);
    entry.controller.remainingDurationNotifier.addListener(listener);
    entry.close();
    await harness.advance(tester, const Duration(seconds: 1));
    entry.controller.stateNotifier.removeListener(listener);
    entry.controller.remainingDurationNotifier.removeListener(listener);
    entry.controller.itemNotifier.addListener(listener);
    entry.controller.itemNotifier.removeListener(listener);

    expect(tester.takeException(), isNull);
    expect(notified, greaterThan(0));
    await finish(tester, harness);
  });

  testWidgets('FluentBar static calls on ids that no longer exist return false or nothing', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    expect(FluentBar.close('missing'), isFalse);
    expect(FluentBar.find('missing'), isNull);
    expect(FluentBar.closeTag('missing'), 0);
    expect(FluentBar.findByTag('missing'), isEmpty);
    expect(() => FluentBar.forceQueued(id: 'missing'), returnsNormally);
    expect(() => FluentBar.setPriority(id: 'missing', priority: FluentBarPriority.critical), returnsNormally);
    unawaited(FluentBar.closeActive());
    FluentBar.clearQueue();
    unawaited(FluentBar.closeAll(skipAnimation: true));
    await harness.settle(tester);

    await finish(tester, harness);
  });
}
