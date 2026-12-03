import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

typedef _Interference = Future<void> Function(WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held);

class _Case {
  const _Case(this.name, this.run);

  final String name;
  final _Interference run;
}

FluentBarItem<void> _heldDraft() => FluentBar.info<void>('held', id: 'held').withDuration(const Duration(seconds: 5)).withTimeoutBar().dismissOnTap(false);

final List<_Case> _cases = <_Case>[
  _Case('another bar is forced in the same region', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    FluentBar.warning<void>('forced', id: 'forced').withDuration(const Duration(seconds: 2)).force();
    await tester.pump();
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('another bar is forced in the other region', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    FluentBar.warning<void>('forced', id: 'forced').atBottom().withDuration(const Duration(seconds: 2)).force();
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('a queued bar is forced from the queue', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    FluentBar.warning<void>('queued', id: 'queued').withDuration(const Duration(seconds: 2)).show();
    FluentBar.forceQueued(id: 'queued');
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the held bar is updated again and again', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    for (int i = 0; i < 20; i++) {
      held.update(message: 'update $i', title: i.isEven ? 'title' : null, clearTitle: i.isOdd);
      await tester.pump(const Duration(milliseconds: 20));
    }
  }),
  _Case('the held bar gets another type and content', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    held.controller.updateContent(type: FluentBarType.error, message: 'now an error');
    held.updateAction(const FluentBarAction<void>(label: 'Late'));
    held.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(showCloseButton: true));
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the held bar is closed', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    held.close();
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the held bar is closed by id with another reason', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    FluentBar.close('held', reason: FluentBarDismissReason.force);
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the position of the held bar is changed to the other region', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    held.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the position of the held bar is changed back and forth', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    for (int i = 0; i < 6; i++) {
      held.patchBehavior((FluentBarBehavior b) => b.copyWith(position: i.isEven ? FluentBarPosition.bottom : FluentBarPosition.top));
      await tester.pump(const Duration(milliseconds: 30));
    }
  }),
  _Case('closeAll is called', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    unawaited(FluentBar.closeAll());
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('closeAll without animation is called', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    unawaited(FluentBar.closeAll(skipAnimation: true));
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('closeActive is called', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    unawaited(FluentBar.closeActive());
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the scope is removed', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox.expand())));
    await tester.pump(const Duration(milliseconds: 300));
  }),
  _Case('the scope is removed and recreated', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox.expand())));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(harness.app(config: quickConfig));
    await tester.pump(const Duration(milliseconds: 300));
  }),
  _Case('the config is replaced and patched', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    FluentBar.updateConfig(quickConfig.copyWith(defaultDuration: const Duration(seconds: 1), defaultShowCloseButton: true));
    FluentBar.patchConfig((FluentBarConfig c) => c.copyWith(enableMultiRegion: false));
    await harness.advance(tester, const Duration(milliseconds: 300));
    FluentBar.updateConfig(quickConfig);
  }),
  _Case('the duration is changed and the countdown paused, resumed and made persistent', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    held.addDuration(const Duration(seconds: 3));
    held.subtractDuration(const Duration(seconds: 1));
    held.updateDuration(const Duration(seconds: 2), resetTimer: true);
    held.pause();
    held.resume();
    held.makePersistent();
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the progress of the held bar is completed', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    held.updateValue(0.5);
    held.completeProgress(message: 'done');
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the progress of the held bar fails with a retry button', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    held.failProgress(message: 'failed', retryLabel: 'Retry', onRetry: () {});
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('effects are started on the held bar', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    held.shake();
    held.bounce(repeat: true);
    held.pulse();
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('the bar is shown again with the same id and the update policy', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    FluentBar.info<void>('replacement', id: 'held').withDuration(const Duration(seconds: 5)).show();
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
  _Case('many bars are shown and forced', (WidgetTester tester, FluentHarness harness, FluentBarEntry<void> held) async {
    for (int i = 0; i < 30; i++) {
      final FluentBarItem<void> draft = FluentBar.info<void>('flood $i', id: 'flood-$i').withDuration(const Duration(seconds: 1));
      if (i % 5 == 0) {
        draft.force();
      } else {
        draft.show();
      }
    }
    await harness.advance(tester, const Duration(milliseconds: 300));
  }),
];

void main() {
  final FluentHarness harness = FluentHarness()..install();

  for (final _Case c in _cases) {
    testWidgets('while a bar is held with a finger, ${c.name}', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

      final FluentBarEntry<void> held = entryOf(_heldDraft().show());
      await harness.settle(tester);
      final TestGesture gesture = await tester.startGesture(tester.getCenter(find.descendant(of: findBar('held'), matching: find.byType(Text)).first));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      await c.run(tester, harness, held);
      await ensureHealthy(tester, harness);
      await harness.advance(tester, const Duration(seconds: 1));
      await ensureHealthy(tester, harness);
      await gesture.up();
      await tester.pumpWidget(harness.app(config: quickConfig));
      await harness.advance(tester, const Duration(milliseconds: 300));
      await ensureHealthy(tester, harness);
      await harness.advance(tester, const Duration(seconds: 10));
      await harness.settle(tester);

      await finish(tester, harness, uniqueIds: false);
    });
  }

  testWidgets('a held bar that is cancelled by the system after the scope was removed is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    _heldDraft().show();
    await harness.settle(tester);
    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.descendant(of: findBar('held'), matching: find.byType(Text)).first));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox.expand())));
    await gesture.cancel();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    await harness.cleanup(tester);
  });

  testWidgets('a held bar counts down only after the finger is lifted', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    final FluentBarEntry<void> held = entryOf(_heldDraft().show());
    await harness.settle(tester);
    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.descendant(of: findBar('held'), matching: find.byType(Text)).first));
    await harness.advance(tester, const Duration(seconds: 8));
    expect(findBar('held'), findsOneWidget);
    expect(harness.dismissalsOf(held), isEmpty);
    await gesture.up();
    await harness.advance(tester, const Duration(seconds: 6));
    await harness.settle(tester);

    expect(harness.dismissalsOf(held), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
    await finish(tester, harness);
  });
}
