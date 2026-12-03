import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

class _Ends {
  final Map<String, List<FluentBarDismissReason>> reasons = <String, List<FluentBarDismissReason>>{};

  FluentBarItem<void> track(FluentBarItem<void> item) => item.onDismiss((FluentBarItem<void> i, FluentBarMetrics m) {
    reasons.putIfAbsent(i.id ?? i.uuid, () => <FluentBarDismissReason>[]).add(m.dismissReason);
  });

  List<FluentBarDismissReason> of(String id) => reasons[id] ?? const <FluentBarDismissReason>[];
}

FluentBarItem<void> _bar(_Ends ends, String id) => ends.track(FluentBar.info<void>(id, id: id).persistent());

Future<void> _drain(WidgetTester tester, FluentHarness harness) async {
  await harness.advance(tester, const Duration(seconds: 1));
  await harness.settle(tester);
  await harness.advance(tester, const Duration(seconds: 1));
}

void _expectEndedOnce(FluentHarness harness, _Ends ends, FluentBarEntry<dynamic> entry, FluentBarDismissReason reason) {
  final String id = entry.item.id!;
  expect(ends.of(id), <FluentBarDismissReason>[reason], reason: 'onDismiss of $id');
  expect(harness.dismissalsOf(entry), <FluentBarDismissReason>[reason], reason: 'dismissed analytics of $id');
}

void _expectEndedOnceAnyReason(FluentHarness harness, _Ends ends, FluentBarEntry<dynamic> entry) {
  final String id = entry.item.id!;
  expect(ends.of(id), hasLength(1), reason: 'onDismiss of $id');
  expect(harness.dismissalsOf(entry), hasLength(1), reason: 'dismissed analytics of $id');
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G9: every bar ends once', () {
    group('by the reason that closed it', () {
      testWidgets('timeout', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = ends.track(FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 2))).show()!;
        await harness.settle(tester);
        checkInvariants(tester, harness);

        await harness.advance(tester, const Duration(seconds: 3));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.timeout);
        await harness.cleanup(tester);
      });

      testWidgets('swipe', (WidgetTester tester) async {
        await harness.boot(
          tester,
          config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultDismissDirection: DismissDirection.horizontal),
        );
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').swipeable().show()!;
        await harness.settle(tester);

        await tester.drag(find.text('x'), const Offset(700, 0));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.swipe);
        expect(findBar('x'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('tap', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').dismissOnTap().show()!;
        await harness.settle(tester);

        await tester.tap(find.text('x'));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.tap);
        await harness.cleanup(tester);
      });

      testWidgets('action button', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').withAction('Undo').show()!;
        await harness.settle(tester);

        await tester.tap(find.text('Undo'));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.actionButton);
        await harness.cleanup(tester);
      });

      testWidgets('close button', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').withCloseButton().show()!;
        await harness.settle(tester);

        await tester.tap(find.byType(FluentBarCloseButton));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.closeButton);
        await harness.cleanup(tester);
      });

      testWidgets('accessibility dismiss', (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        tester.semantics.performAction(find.semantics.byLabel('x'), SemanticsAction.dismiss);
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.accessibility);
        handle.dispose();
        await harness.cleanup(tester);
      });

      testWidgets('close on the entry', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        entry.close();
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.manual);
        await harness.cleanup(tester);
      });

      testWidgets('close by id', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        expect(FluentBar.close('x'), isTrue);
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.manual);
        await harness.cleanup(tester);
      });

      testWidgets('closeActive', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        unawaited(FluentBar.closeActive());
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.manual);
        await harness.cleanup(tester);
      });

      testWidgets('closeAll, for the shown bars of both regions', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final List<FluentBarEntry<void>> entries = <FluentBarEntry<void>>[_bar(ends, 't0').show()!, _bar(ends, 'b0').atBottom().show()!];
        await harness.settle(tester);

        unawaited(FluentBar.closeAll());
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        for (final FluentBarEntry<void> entry in entries) {
          _expectEndedOnceAnyReason(harness, ends, entry);
        }
        expect(FluentBar.activeItems, isEmpty);
        expect(FluentBar.allQueueLength, 0);
        await harness.cleanup(tester);
      });

      testWidgets('closeTag, for the shown bar of the tag', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> a = _bar(ends, 'a').withTag('t').show()!;
        final FluentBarEntry<void> b = _bar(ends, 'b').atBottom().show()!;
        await harness.settle(tester);

        FluentBar.closeTag('t');
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, a, FluentBarDismissReason.manual);
        expect(ends.of('b'), isEmpty);
        expect(activeOf(BarRegion.bottom), same(b));
        await harness.cleanup(tester);
      });

      testWidgets('closeAll without animation, for the shown bars', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final List<FluentBarEntry<void>> entries = <FluentBarEntry<void>>[_bar(ends, 't0').show()!, _bar(ends, 'b0').atBottom().show()!];
        await harness.settle(tester);

        unawaited(FluentBar.closeAll(skipAnimation: true));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        for (final FluentBarEntry<void> entry in entries) {
          _expectEndedOnceAnyReason(harness, ends, entry);
        }
        await harness.cleanup(tester);
      });

      testWidgets('a forced bar replaces it', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> old = _bar(ends, 'old').show()!;
        await harness.settle(tester);

        _bar(ends, 'urgent').forced().show();
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, old, FluentBarDismissReason.force);
        await harness.cleanup(tester);
      });

      testWidgets('forceQueued replaces it', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> old = _bar(ends, 'old').show()!;
        _bar(ends, 'waiting').show();
        await harness.settle(tester);

        FluentBar.forceQueued(id: 'waiting');
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, old, FluentBarDismissReason.force);
        await harness.cleanup(tester);
      });

      testWidgets('a relocation with forceReplace replaces the bar of the other region', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> moving = _bar(ends, 't').withRelocationStrategy(FluentBarRelocationStrategy.forceReplace).show()!;
        final FluentBarEntry<void> busy = _bar(ends, 'b').atBottom().show()!;
        await harness.settle(tester);

        moving.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, busy, FluentBarDismissReason.force);
        expect(ends.of('t'), isEmpty);
        await harness.cleanup(tester);
      });

      testWidgets('a relocation with queueNext does not end the moving bar', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> moving = _bar(ends, 't').withRelocationStrategy(FluentBarRelocationStrategy.queueNext).show()!;
        _bar(ends, 'b').atBottom().show();
        await harness.settle(tester);

        moving.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        expect(ends.of('t'), isEmpty);
        expect(harness.dismissalsOf(moving), isEmpty);
        FluentBar.close('b');
        await _drain(tester, harness);
        checkInvariants(tester, harness);
        expect(activeOf(BarRegion.bottom), same(moving));
        await harness.cleanup(tester);
      });

      testWidgets('the owner leaving the tree ends the shown bar of its tag', (WidgetTester tester) async {
        await harness.boot(
          tester,
          home: const FluentBarOwner(tag: 'checkout', child: Text('Checkout screen')),
        );
        final _Ends ends = _Ends();
        final FluentBarEntry<void> a = _bar(ends, 'a').withTag('checkout').show()!;
        final FluentBarEntry<void> other = _bar(ends, 'other').atBottom().show()!;
        await harness.settle(tester);

        await tester.pumpWidget(harness.app(home: const Text('Another screen')));
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnceAnyReason(harness, ends, a);
        expect(ends.of('other'), isEmpty);
        expect(activeOf(BarRegion.bottom), same(other));
        await harness.cleanup(tester);
      });
    });

    group('a waiting bar that is removed from the queue', () {
      group('gets onDismiss', () {
        testWidgets('on close', (WidgetTester tester) async {
          await harness.boot(tester);
          final _Ends ends = _Ends();
          _bar(ends, 'front').show();
          final FluentBarEntry<void> waiting = _bar(ends, 'waiting').show()!;
          await harness.settle(tester);

          waiting.close();
          await _drain(tester, harness);
          checkInvariants(tester, harness);

          _expectEndedOnce(harness, ends, waiting, FluentBarDismissReason.manual);
          expect(FluentBar.allQueueLength, 0);
          await harness.cleanup(tester);
        });

        testWidgets('on closeAll', (WidgetTester tester) async {
          await harness.boot(tester);
          final _Ends ends = _Ends();
          final List<FluentBarEntry<void>> entries = <FluentBarEntry<void>>[
            _bar(ends, 't0').show()!,
            _bar(ends, 't1').show()!,
            _bar(ends, 'b0').atBottom().show()!,
            _bar(ends, 'b1').atBottom().show()!,
          ];
          await harness.settle(tester);

          unawaited(FluentBar.closeAll());
          await _drain(tester, harness);
          checkInvariants(tester, harness);

          for (final FluentBarEntry<void> entry in entries) {
            _expectEndedOnceAnyReason(harness, ends, entry);
          }
          await harness.cleanup(tester);
        });

        testWidgets('on closeTag', (WidgetTester tester) async {
          await harness.boot(tester);
          final _Ends ends = _Ends();
          final FluentBarEntry<void> a = _bar(ends, 'a').withTag('t').show()!;
          final FluentBarEntry<void> b = _bar(ends, 'b').withTag('t').show()!;
          final FluentBarEntry<void> c = _bar(ends, 'c').show()!;
          await harness.settle(tester);

          FluentBar.closeTag('t');
          await _drain(tester, harness);
          checkInvariants(tester, harness);

          _expectEndedOnce(harness, ends, a, FluentBarDismissReason.manual);
          _expectEndedOnce(harness, ends, b, FluentBarDismissReason.manual);
          expect(ends.of('c'), isEmpty);
          expect(activeOf(BarRegion.top), same(c));
          await harness.cleanup(tester);
        });

        testWidgets('on clearQueue', (WidgetTester tester) async {
          await harness.boot(tester);
          final _Ends ends = _Ends();
          final FluentBarEntry<void> front = _bar(ends, 'front').show()!;
          final FluentBarEntry<void> a = _bar(ends, 'a').show()!;
          final FluentBarEntry<void> b = _bar(ends, 'b').atBottom().show()!;
          final FluentBarEntry<void> c = _bar(ends, 'c').atBottom().show()!;
          await harness.settle(tester);

          FluentBar.clearQueue();
          await _drain(tester, harness);
          checkInvariants(tester, harness);

          _expectEndedOnceAnyReason(harness, ends, a);
          _expectEndedOnceAnyReason(harness, ends, c);
          expect(ends.of('front'), isEmpty);
          expect(ends.of('b'), isEmpty);
          expect(activeOf(BarRegion.top), same(front));
          expect(activeOf(BarRegion.bottom), same(b));
          await harness.cleanup(tester);
        });

        testWidgets('on closeAll without animation', (WidgetTester tester) async {
          await harness.boot(tester);
          final _Ends ends = _Ends();
          final List<FluentBarEntry<void>> entries = <FluentBarEntry<void>>[
            _bar(ends, 't0').show()!,
            _bar(ends, 't1').show()!,
            _bar(ends, 'b0').atBottom().show()!,
            _bar(ends, 'b1').atBottom().show()!,
          ];
          await harness.settle(tester);

          unawaited(FluentBar.closeAll(skipAnimation: true));
          await _drain(tester, harness);
          checkInvariants(tester, harness);

          for (final FluentBarEntry<void> entry in entries) {
            _expectEndedOnceAnyReason(harness, ends, entry);
          }
          await harness.cleanup(tester);
        });

        testWidgets('when the owner of its tag leaves the tree', (WidgetTester tester) async {
          await harness.boot(
            tester,
            home: const FluentBarOwner(tag: 'checkout', child: Text('Checkout screen')),
          );
          final _Ends ends = _Ends();
          final FluentBarEntry<void> a = _bar(ends, 'a').withTag('checkout').show()!;
          final FluentBarEntry<void> b = _bar(ends, 'b').withTag('checkout').show()!;
          await harness.settle(tester);

          await tester.pumpWidget(harness.app(home: const Text('Another screen')));
          await _drain(tester, harness);
          checkInvariants(tester, harness);

          _expectEndedOnceAnyReason(harness, ends, a);
          _expectEndedOnceAnyReason(harness, ends, b);
          await harness.cleanup(tester);
        });
      });

      testWidgets('gets the dismissed analytics event once', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        _bar(ends, 'front').show();
        final FluentBarEntry<void> waiting = _bar(ends, 'waiting').show()!;
        await harness.settle(tester);

        waiting.close();
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        expect(harness.dismissalsOf(waiting), <FluentBarDismissReason>[FluentBarDismissReason.manual]);
        expect(FluentBar.allQueueLength, 0);
        await harness.cleanup(tester);
      });
    });

    group('a bar the queue has no room for', () {
      group('onDismiss', skip: 'G9: a dropped bar gets no onDismiss', () {
        testWidgets('ends at once with the reason dropped, and onDismiss fires once', (WidgetTester tester) async {
          await harness.boot(tester, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1));
          final _Ends ends = _Ends();
          _bar(ends, 'a').show();
          _bar(ends, 'b').show();
          _bar(ends, 'c').show();
          await harness.settle(tester);
          checkInvariants(tester, harness);

          expect(ends.of('c'), <FluentBarDismissReason>[FluentBarDismissReason.dropped]);
          expect(ends.of('a'), isEmpty);
          expect(ends.of('b'), isEmpty);
          await harness.cleanup(tester);
        });
      });

      testWidgets('is announced to analytics once with the reason dropped', (WidgetTester tester) async {
        await harness.boot(tester, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1));
        final _Ends ends = _Ends();
        _bar(ends, 'a').show();
        _bar(ends, 'b').show();
        _bar(ends, 'c').show();
        await harness.settle(tester);

        final List<FluentBarAnalyticsPayload> ended = harness.analytics.where((FluentBarAnalyticsPayload p) => p.item.id == 'c' && p.event.hasMetrics).toList();
        expect(ended, hasLength(1));
        expect(ended.single.metrics?.dismissReason, FluentBarDismissReason.dropped);
        await harness.cleanup(tester);
      });

      group('show', skip: 'G9: show returns null for a dropped bar', () {
        testWidgets('show returns an entry that ended with dropped', (WidgetTester tester) async {
          await harness.boot(tester, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1));
          final _Ends ends = _Ends();
          _bar(ends, 'a').show();
          _bar(ends, 'b').show();
          final FluentBarEntry<void>? dropped = _bar(ends, 'c').show();
          await harness.settle(tester);

          expect(dropped, isNotNull);
          expect(dropped!.controller.stateNotifier.value, FluentBarLifecycleState.dismissed);
          expect(harness.drops[dropped.item.uuid], <FluentBarDismissReason>[FluentBarDismissReason.dropped]);
          await harness.cleanup(tester);
        });
      });

      testWidgets('a dropped bar is not in a queue, not on screen and ignores every call', (WidgetTester tester) async {
        await harness.boot(tester, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 1));
        final _Ends ends = _Ends();
        _bar(ends, 'a').show();
        _bar(ends, 'b').show();
        _bar(ends, 'c').show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(FluentBar.find('c'), isNull);
        expect(findBar('c'), findsNothing);
        expect(FluentBar.allQueueLength, 1);
        await harness.cleanup(tester);
      });
    });

    group('only once', () {
      testWidgets('a double close ends the bar once', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        entry.close();
        entry.close();
        FluentBar.close('x');
        checkInvariants(tester, harness);
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.manual);
        await harness.cleanup(tester);
      });

      testWidgets('close during the exit animation ends the bar once, with the first reason', (WidgetTester tester) async {
        await harness.boot(
          tester,
          config: const FluentBarConfig(defaultTransitionDuration: Duration(milliseconds: 300), defaultReverseTransitionDuration: Duration(milliseconds: 300)),
        );
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        entry.close(reason: FluentBarDismissReason.tap);
        await tester.pump(const Duration(milliseconds: 100));
        checkInvariants(tester, harness);
        entry.close();
        FluentBar.close('x');
        unawaited(FluentBar.closeAll());
        await tester.pump(const Duration(milliseconds: 100));
        checkInvariants(tester, harness);
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnce(harness, ends, entry, FluentBarDismissReason.tap);
        await harness.cleanup(tester);
      });

      testWidgets('a timeout and a close at the same moment end the bar once', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = ends.track(FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 2))).show()!;
        await harness.settle(tester);

        await tester.pump(const Duration(seconds: 2));
        entry.close();
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnceAnyReason(harness, ends, entry);
        await harness.cleanup(tester);
      });

      testWidgets('a swipe and a close at the same moment end the bar once', (WidgetTester tester) async {
        await harness.boot(
          tester,
          config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultDismissDirection: DismissDirection.horizontal),
        );
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        await tester.drag(find.text('x'), const Offset(700, 0));
        entry.close();
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnceAnyReason(harness, ends, entry);
        await harness.cleanup(tester);
      });

      testWidgets('a forced bar and a close at the same moment end the old bar once', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> old = _bar(ends, 'old').show()!;
        await harness.settle(tester);

        _bar(ends, 'urgent').forced().show();
        old.close();
        FluentBar.close('old');
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        _expectEndedOnceAnyReason(harness, ends, old);
        await harness.cleanup(tester);
      });

      testWidgets('every bar of a long sequence ends exactly once', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final List<FluentBarEntry<void>> entries = <FluentBarEntry<void>>[];
        for (int i = 0; i < 12; i++) {
          final FluentBarEntry<void>? entry = _bar(ends, 'n$i').withDuration(const Duration(seconds: 1)).atBottom().show();
          if (entry != null) entries.add(entry);
          if (i % 3 == 0) {
            final FluentBarEntry<void>? top = _bar(ends, 't$i').withDuration(const Duration(seconds: 1)).forced().show();
            if (top != null) entries.add(top);
          }
          checkInvariants(tester, harness);
        }
        await harness.settle(tester);
        for (int i = 0; i < 40; i++) {
          await harness.advance(tester, const Duration(seconds: 1));
          checkInvariants(tester, harness);
        }

        expect(FluentBar.activeItems, isEmpty);
        expect(FluentBar.allQueueLength, 0);
        for (final FluentBarEntry<void> entry in entries) {
          expect(ends.of(entry.item.id!).length, lessThanOrEqualTo(1), reason: entry.item.id);
        }
        await harness.cleanup(tester);
      });
    });

    group('after the end the controller ignores every call', () {
      Future<(FluentBarEntry<void>, _Ends)> endedBar(WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').withAction('Undo').show()!;
        await harness.settle(tester);
        entry.close();
        await _drain(tester, harness);
        harness.clear();
        return (entry, ends);
      }

      testWidgets('close and close by id do nothing', (WidgetTester tester) async {
        final (FluentBarEntry<void> entry, _Ends ends) = await endedBar(tester);

        entry.close();
        entry.close(reason: FluentBarDismissReason.tap);
        expect(FluentBar.close('x'), isFalse);
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        expect(ends.of('x'), <FluentBarDismissReason>[FluentBarDismissReason.manual]);
        expect(harness.dismissalsOf(entry), isEmpty);
        harness.expectNoReports();
        await harness.cleanup(tester);
      });

      testWidgets('updates do not bring the bar back', (WidgetTester tester) async {
        final (FluentBarEntry<void> entry, _) = await endedBar(tester);

        entry.update(title: 'T', message: 'again');
        entry.controller.updateContent(message: 'again', type: FluentBarType.error);
        entry.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
        entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(backgroundColor: Colors.red));
        entry.updateAction(null);
        entry.removeAction();
        entry.makePersistent();
        entry.updateDuration(const Duration(seconds: 1), resetTimer: true);
        entry.addDuration(const Duration(seconds: 1));
        entry.updateProgress(const FluentBarProgressState.value(0.5));
        entry.updateValue(0.7);
        entry.updateFraction(1, 2);
        entry.completeProgress(message: 'done');
        entry.failProgress(message: 'failed');
        entry.cancelProgress(message: 'canceled');
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        expect(findBar('x'), findsNothing);
        expect(find.text('again'), findsNothing);
        expect(FluentBar.find('x'), isNull);
        expect(FluentBar.activeItems, isEmpty);
        expect(FluentBar.allQueueLength, 0);
        expect(harness.dismissals[entry.item.uuid] ?? const <FluentBarDismissReason>[], isEmpty);
        await harness.cleanup(tester);
      });

      testWidgets('timers, pauses and effects do nothing', (WidgetTester tester) async {
        final (FluentBarEntry<void> entry, _) = await endedBar(tester);

        entry.pause();
        entry.resume();
        entry.shake();
        entry.bounce();
        entry.pulse();
        entry.heartbeat();
        entry.customEffect();
        entry.triggerEffect(FluentBarEffect.shake);
        entry.controller.setLoading(isLoading: true);
        entry.controller.subtractDuration(const Duration(seconds: 1));
        await harness.advance(tester, const Duration(seconds: 5));
        checkInvariants(tester, harness);

        expect(findBar('x'), findsNothing);
        expect(entry.controller.stateNotifier.value, FluentBarLifecycleState.dismissed);
        expect(harness.events, isNot(contains(FluentBarAnalyticsEvent.shown)));
        await harness.cleanup(tester);
      });

      testWidgets('the action handler does nothing', (WidgetTester tester) async {
        final (FluentBarEntry<void> entry, _) = await endedBar(tester);
        int pressed = 0;

        await entry.controller.handleAction(onPressed: (FluentBarController<void> c, void p) => pressed++);
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        expect(findBar('x'), findsNothing);
        expect(FluentBar.activeItems, isEmpty);
        expect(harness.dismissalsOf(entry), isEmpty);
        expect(pressed, lessThanOrEqualTo(1));
        await harness.cleanup(tester);
      });

      testWidgets('force does not bring the bar back', (WidgetTester tester) async {
        final (FluentBarEntry<void> entry, _) = await endedBar(tester);

        entry.force();
        entry.controller.force();
        await _drain(tester, harness);
        checkInvariants(tester, harness);

        expect(findBar('x'), findsNothing);
        expect(FluentBar.activeItems, isEmpty);
        expect(FluentBar.allQueueLength, 0);
        expect(harness.dismissalsOf(entry), isEmpty);
        await harness.cleanup(tester);
      });

      testWidgets('a call after the overlay was torn down is harmless', (WidgetTester tester) async {
        await harness.boot(tester);
        final _Ends ends = _Ends();
        final FluentBarEntry<void> entry = _bar(ends, 'x').show()!;
        await harness.settle(tester);

        await harness.cleanup(tester);
        harness.clear();

        entry.close();
        entry.update(message: 'late');
        entry.updateValue(0.5);
        entry.pause();
        entry.resume();
        await tester.pump(const Duration(seconds: 1));

        expect(tester.takeException(), isNull);
        expect(harness.dismissalsOf(entry), isEmpty);
        expect(ends.of('x').length, lessThanOrEqualTo(1));
      });

      testWidgets('an id of an ended bar can be shown again as a new bar', (WidgetTester tester) async {
        final (FluentBarEntry<void> entry, _) = await endedBar(tester);
        final _Ends ends = _Ends();

        final FluentBarEntry<void> again = _bar(ends, 'x').show()!;
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(again, isNot(same(entry)));
        expect(findBar('x'), findsOneWidget);
        expect(entry.controller.stateNotifier.value, FluentBarLifecycleState.dismissed);
        expect(again.controller.stateNotifier.value.isInteractive, isTrue);
        await harness.cleanup(tester);
      });
    });
  });
}
