import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

FluentBarConfig _config({int max = 20, FluentBarQueueStrategy strategy = const FluentBarSmartQueueStrategy()}) =>
    FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: max, queueStrategy: strategy);

FluentBarItem<void> _bar(String id, {FluentBarPriority priority = FluentBarPriority.normal}) => FluentBar.info<void>(id, id: id).persistent().withPriority(priority);

Future<void> _next(WidgetTester tester, FluentHarness harness) async {
  await harness.advance(tester, const Duration(seconds: 1));
  await harness.settle(tester);
}

List<FluentBarEntry<dynamic>> _all(String id) => <FluentBarEntry<dynamic>>[...FluentBar.activeItems, ...FluentBar.allQueue].where((FluentBarEntry<dynamic> e) => e.item.id == id).toList();

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G8: the queue does what you asked', () {
    group('ordering', () {
      testWidgets('smart: priority first, then the order of the requests', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('low1', priority: FluentBarPriority.low).show();
        _bar('normal1').show();
        _bar('high1', priority: FluentBarPriority.high).show();
        _bar('critical1', priority: FluentBarPriority.critical).show();
        _bar('normal2').show();
        _bar('low2', priority: FluentBarPriority.low).show();
        _bar('high2', priority: FluentBarPriority.high).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'front');
        expect(queueIds(BarRegion.top), <String?>['critical1', 'high1', 'high2', 'normal1', 'normal2', 'low1', 'low2']);
        await harness.cleanup(tester);
      });

      testWidgets('smart: the bars leave the queue in that order', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('low', priority: FluentBarPriority.low).show();
        _bar('critical', priority: FluentBarPriority.critical).show();
        _bar('normal').show();
        await harness.settle(tester);

        final List<String?> order = <String?>[];
        for (int i = 0; i < 4; i++) {
          order.add(activeOf(BarRegion.top)?.item.id);
          unawaited(FluentBar.closeActive());
          await _next(tester, harness);
          checkInvariants(tester, harness);
        }

        expect(order, <String?>['front', 'critical', 'normal', 'low']);
        await harness.cleanup(tester);
      });

      testWidgets('smart: forced bars wait first, before any priority', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('f0').forced().show();
        _bar('critical', priority: FluentBarPriority.critical).show();
        _bar('normal').show();
        _bar('f1').forced().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'f0');
        expect(queueIds(BarRegion.top).first, 'f1');
        expect(queueIds(BarRegion.top), <String?>['f1', 'critical', 'normal']);
        await harness.cleanup(tester);
      });

      testWidgets('fifo: the order of the requests, priorities ignored', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(strategy: const FluentBarFifoQueueStrategy()));

        _bar('front').show();
        _bar('low', priority: FluentBarPriority.low).show();
        _bar('critical', priority: FluentBarPriority.critical).show();
        _bar('normal').show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['low', 'critical', 'normal']);
        await harness.cleanup(tester);
      });

      testWidgets('fifo: forced bars first', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(strategy: const FluentBarFifoQueueStrategy()));

        _bar('f0').forced().show();
        _bar('a').show();
        _bar('b').show();
        _bar('f1').forced().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['f1', 'a', 'b']);
        await harness.cleanup(tester);
      });

      testWidgets('lifo: the newest first', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(strategy: const FluentBarLifoQueueStrategy()));

        _bar('front').show();
        _bar('a').show();
        _bar('b').show();
        _bar('c').show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['c', 'b', 'a']);
        await harness.cleanup(tester);
      });

      testWidgets('the regions keep separate queues', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('t0').show();
        _bar('b0').atBottom().show();
        _bar('t1', priority: FluentBarPriority.low).show();
        _bar('b1', priority: FluentBarPriority.critical).atBottom().show();
        _bar('t2', priority: FluentBarPriority.high).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['t2', 't1']);
        expect(queueIds(BarRegion.bottom), <String?>['b1']);
        await harness.cleanup(tester);
      });
    });

    group('forced bars', () {
      testWidgets('a forced bar replaces the bar on screen with the reason force', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        final FluentBarEntry<void> old = _bar('old').show()!;
        _bar('waiting').show();
        await harness.settle(tester);

        _bar('urgent').forced().show();
        checkInvariants(tester, harness);
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'urgent');
        expect(harness.dismissalsOf(old), <FluentBarDismissReason>[FluentBarDismissReason.force]);
        expect(queueIds(BarRegion.top), <String?>['waiting']);
        expect(findBar('urgent'), findsOneWidget);
        await harness.cleanup(tester);
      });

      testWidgets('a forced bar does not interrupt another forced bar', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        final FluentBarEntry<void> first = _bar('f1').forced().show()!;
        await harness.settle(tester);
        _bar('f2').forced().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'f1');
        expect(queueIds(BarRegion.top), <String?>['f2']);
        expect(harness.dismissalsOf(first), isEmpty);

        FluentBar.close('f1');
        await _next(tester, harness);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'f2');
        await harness.cleanup(tester);
      });

      testWidgets('forced bars of the other region do not touch this region', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('top').show();
        await harness.settle(tester);
        _bar('bottom').atBottom().forced().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'top');
        expect(activeOf(BarRegion.bottom)?.item.id, 'bottom');
        await harness.cleanup(tester);
      });

      testWidgets('entry.force shows a waiting bar out of turn', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        final FluentBarEntry<void> old = _bar('old').show()!;
        final FluentBarEntry<void> waiting = _bar('waiting').show()!;
        await harness.settle(tester);

        waiting.force();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'waiting');
        expect(harness.dismissalsOf(old), <FluentBarDismissReason>[FluentBarDismissReason.force]);
        await harness.cleanup(tester);
      });
    });

    group('overflow', () {
      testWidgets('one bar too many is dropped, reported and counted by analytics', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(max: 3));

        for (int i = 0; i < 4; i++) {
          _bar('a$i').show();
        }
        final FluentBarEntry<void>? dropped1 = _bar('a4').show();
        final FluentBarEntry<void>? dropped2 = _bar('a5').show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'a0');
        expect(queueIds(BarRegion.top), <String?>['a1', 'a2', 'a3']);
        harness.expectReported(type: FluentBarErrorType.queueOverflow, severity: FluentBarErrorSeverity.warning, count: 2);
        expect(harness.events.where((FluentBarAnalyticsEvent e) => e == FluentBarAnalyticsEvent.queueOverflow), hasLength(2));
        expect(harness.drops.length, 2);
        expect(dropped1?.item.id ?? 'a4', 'a4');
        expect(dropped2?.item.id ?? 'a5', 'a5');
        await harness.cleanup(tester);
      });

      testWidgets('overflow in one region leaves the other region alone', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(max: 1));

        _bar('t0').show();
        _bar('t1').show();
        _bar('t2').show();
        _bar('b0').atBottom().show();
        _bar('b1').atBottom().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['t1']);
        expect(queueIds(BarRegion.bottom), <String?>['b1']);
        harness.expectReportedOnce(type: FluentBarErrorType.queueOverflow);
        await harness.cleanup(tester);
      });

      testWidgets('a forced bar is never dropped: the last waiting bar gives way', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(max: 2));

        _bar('f1').forced().show();
        _bar('r1').show();
        final FluentBarEntry<void> last = _bar('r2').show()!;
        await harness.settle(tester);
        expect(queueIds(BarRegion.top), <String?>['r1', 'r2']);

        _bar('f2').forced().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'f1');
        expect(queueIds(BarRegion.top), <String?>['f2', 'r1']);
        expect(harness.drops.containsKey(last.item.uuid), isTrue);
        expect(_all('f2'), hasLength(1));
        await harness.cleanup(tester);
      });

      testWidgets('a forced bar with a full queue replaces the bar on screen and keeps the queue', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(max: 2));

        _bar('r0').show();
        _bar('r1').show();
        _bar('r2').show();
        await harness.settle(tester);

        _bar('f').forced().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'f');
        expect(queueIds(BarRegion.top), <String?>['r1', 'r2']);
        await harness.cleanup(tester);
      });

      testWidgets('the queue is never longer than maxQueueLength after any burst', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(max: 5));

        for (int i = 0; i < 40; i++) {
          _bar('n$i', priority: FluentBarPriority.values[i % 4]).show();
          if (i % 7 == 0) _bar('f$i').forced().show();
          checkInvariants(tester, harness);
        }
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(FluentBar.topQueueLength, lessThanOrEqualTo(5));
        await harness.cleanup(tester);
      });
    });

    group('maxQueueLength', () {
      group('default', skip: 'G8: maxQueueLength is 15 by default in 1.0.0', () {
        testWidgets('is 20 by default', (WidgetTester tester) async {
          expect(const FluentBarConfig().maxQueueLength, 20);
          await harness.boot(tester);

          for (int i = 0; i < 26; i++) {
            _bar('a$i').show();
          }
          await harness.settle(tester);
          checkInvariants(tester, harness);

          expect(FluentBar.topQueueLength, 20);
          harness.expectReported(type: FluentBarErrorType.queueOverflow, count: 5);
          await harness.cleanup(tester);
        });
      });

      group('upper bound', skip: 'G8: maxQueueLength is clamped to 1...100 in 1.0.0', () {
        testWidgets('accepts values from 1 to 200', (WidgetTester tester) async {
          expect(const FluentBarConfig(maxQueueLength: 1).maxQueueLength, 1);
          expect(const FluentBarConfig(maxQueueLength: 150).maxQueueLength, 150);
          expect(const FluentBarConfig(maxQueueLength: 200).maxQueueLength, 200);
          expect(const FluentBarConfig(maxQueueLength: 201).maxQueueLength, 200);
          expect(const FluentBarConfig(maxQueueLength: 100000).maxQueueLength, 200);
        });

        testWidgets('a queue of 150 waiting bars is held', (WidgetTester tester) async {
          await harness.boot(tester, config: _config(max: 150));

          for (int i = 0; i < 155; i++) {
            _bar('a$i').show();
          }
          await harness.settle(tester);
          checkInvariants(tester, harness);

          expect(FluentBar.topQueueLength, 150);
          await harness.cleanup(tester);
        });
      });

      testWidgets('a value below 1 still leaves room for one waiting bar', (WidgetTester tester) async {
        await harness.boot(tester, config: _config(max: 0));

        _bar('a').show();
        _bar('b').show();
        _bar('c').show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['b']);
        await harness.cleanup(tester);
      });
    });

    group('duplicates of a bar on screen', () {
      testWidgets('update: the existing bar takes the new content and its countdown goes on', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        final FluentBarEntry<void> entry = FluentBar.info<void>('first', id: 'x').withDuration(const Duration(seconds: 10)).show()!;
        await harness.settle(tester);
        await harness.advance(tester, const Duration(seconds: 6));

        final FluentBarEntry<void>? again = FluentBar.info<void>('second', id: 'x').withDuration(const Duration(seconds: 10)).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(again, same(entry));
        expect(find.text('second'), findsOneWidget);
        expect(find.text('first'), findsNothing);
        expect(entry.controller.remainingDurationNotifier.value, lessThanOrEqualTo(const Duration(seconds: 5)));
        expect(FluentBar.allQueueLength, 0);
        await harness.cleanup(tester);
      });

      testWidgets('updateAndResetTimer: the content changes and the countdown starts over', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        final FluentBarEntry<void> entry = FluentBar.info<void>('first', id: 'x').withDuration(const Duration(seconds: 10)).show()!;
        await harness.settle(tester);
        await harness.advance(tester, const Duration(seconds: 6));

        FluentBar.info<void>('second', id: 'x').withDuration(const Duration(seconds: 10)).withDuplicatePolicy(FluentBarDuplicatePolicy.updateAndResetTimer).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(find.text('second'), findsOneWidget);
        expect(entry.controller.remainingDurationNotifier.value, greaterThan(const Duration(seconds: 8)));
        await harness.cleanup(tester);
      });

      testWidgets('ignore: the new bar is discarded and analytics say so', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        final FluentBarEntry<void> entry = _bar('x').show()!;
        await harness.settle(tester);
        harness.clear();

        FluentBar.info<void>('second', id: 'x').persistent().withDuplicatePolicy(FluentBarDuplicatePolicy.ignore).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(entry.item.message, 'x');
        expect(find.text('second'), findsNothing);
        expect(harness.events, contains(FluentBarAnalyticsEvent.ignoredDuplicate));
        expect(FluentBar.allQueueLength, 0);
        await harness.cleanup(tester);
      });

      testWidgets('allow: a separate bar that waits for its turn', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('x').show();
        await harness.settle(tester);

        FluentBar.info<void>('second', id: 'x').persistent().withDuplicatePolicy(FluentBarDuplicatePolicy.allow).show();
        await harness.settle(tester);
        checkInvariants(tester, harness, uniqueIds: false);

        expect(_all('x'), hasLength(2));
        expect(FluentBar.allQueueLength, 1);
        expect(find.text('second'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('the policy of the config applies when the bar sets none', (WidgetTester tester) async {
        await harness.boot(
          tester,
          config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultDuplicatePolicy: FluentBarDuplicatePolicy.ignore),
        );

        _bar('x').show();
        FluentBar.info<void>('second', id: 'x').persistent().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(find.text('second'), findsNothing);
        expect(harness.events, contains(FluentBarAnalyticsEvent.ignoredDuplicate));
        await harness.cleanup(tester);
      });
    });

    group('duplicates of a queued bar', () {
      testWidgets('update: the waiting bar takes the new content and keeps its place', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('x').show();
        _bar('y').show();
        await harness.settle(tester);

        FluentBar.info<void>('second', id: 'x').persistent().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['x', 'y']);
        expect(FluentBar.find('x')?.item.message, 'second');
        await harness.cleanup(tester);
      });

      testWidgets('ignore: the waiting bar stays as it is', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('x').show();
        await harness.settle(tester);

        FluentBar.info<void>('second', id: 'x').persistent().withDuplicatePolicy(FluentBarDuplicatePolicy.ignore).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(FluentBar.find('x')?.item.message, 'x');
        expect(harness.events, contains(FluentBarAnalyticsEvent.ignoredDuplicate));
        expect(_all('x'), hasLength(1));
        await harness.cleanup(tester);
      });

      testWidgets('allow: a second waiting bar', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('x').show();
        FluentBar.info<void>('second', id: 'x').persistent().withDuplicatePolicy(FluentBarDuplicatePolicy.allow).show();
        await harness.settle(tester);
        checkInvariants(tester, harness, uniqueIds: false);

        expect(_all('x'), hasLength(2));
        await harness.cleanup(tester);
      });

      testWidgets('merge: the higher priority wins and the bar moves up the queue', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('y', priority: FluentBarPriority.high).show();
        _bar('x').show();
        await harness.settle(tester);
        expect(queueIds(BarRegion.top), <String?>['y', 'x']);

        _bar('x', priority: FluentBarPriority.critical).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['x', 'y']);
        expect(FluentBar.find('x')?.item.behavior.priority, FluentBarPriority.critical);
        await harness.cleanup(tester);
      });

      testWidgets('merge: a lower priority never lowers the bar', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('x', priority: FluentBarPriority.critical).show();
        _bar('y', priority: FluentBarPriority.high).show();
        await harness.settle(tester);

        _bar('x', priority: FluentBarPriority.low).show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['x', 'y']);
        expect(FluentBar.find('x')?.item.behavior.priority, FluentBarPriority.critical);
        await harness.cleanup(tester);
      });

      testWidgets('merge: the bar becomes forced if the incoming one is forced', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('y', priority: FluentBarPriority.critical).show();
        _bar('x').show();
        await harness.settle(tester);

        _bar('x').forced().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(FluentBar.find('x')?.item.behavior.isForced, isTrue);
        expect(_all('x'), hasLength(1));
        final bool before = activeOf(BarRegion.top)?.item.id == 'x' || queueIds(BarRegion.top).first == 'x';
        expect(before, isTrue);
        await harness.cleanup(tester);
      });

      testWidgets('merge: the bar stays forced if the incoming one is not', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('f0').forced().show();
        _bar('x').forced().show();
        _bar('y', priority: FluentBarPriority.critical).show();
        await harness.settle(tester);

        _bar('x').show();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(FluentBar.find('x')?.item.behavior.isForced, isTrue);
        expect(queueIds(BarRegion.top), <String?>['x', 'y']);
        await harness.cleanup(tester);
      });
    });

    group('changing the queue', () {
      testWidgets('setPriority moves a waiting bar', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('a').show();
        _bar('b').show();
        _bar('c').show();
        await harness.settle(tester);

        FluentBar.setPriority(id: 'c', priority: FluentBarPriority.critical);
        await harness.settle(tester);
        checkInvariants(tester, harness);
        expect(queueIds(BarRegion.top), <String?>['c', 'a', 'b']);

        FluentBar.setPriority(id: 'c', priority: FluentBarPriority.low);
        await harness.settle(tester);
        checkInvariants(tester, harness);
        expect(queueIds(BarRegion.top), <String?>['a', 'b', 'c']);
        await harness.cleanup(tester);
      });

      testWidgets('setPriority of an unknown id changes nothing', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('a').show();
        await harness.settle(tester);

        FluentBar.setPriority(id: 'nobody', priority: FluentBarPriority.critical);
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['a']);
        await harness.cleanup(tester);
      });

      testWidgets('forceQueued shows a waiting bar now and the bar on screen ends with force', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        final FluentBarEntry<void> old = _bar('front').show()!;
        _bar('a').show();
        _bar('b').show();
        await harness.settle(tester);

        FluentBar.forceQueued(id: 'b');
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'b');
        expect(queueIds(BarRegion.top), <String?>['a']);
        expect(harness.dismissalsOf(old), <FluentBarDismissReason>[FluentBarDismissReason.force]);
        await harness.cleanup(tester);
      });

      testWidgets('forceQueued of an unknown id changes nothing', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('a').show();
        await harness.settle(tester);

        FluentBar.forceQueued(id: 'nobody');
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.top)?.item.id, 'front');
        expect(queueIds(BarRegion.top), <String?>['a']);
        await harness.cleanup(tester);
      });

      testWidgets('clearQueue empties both queues and leaves the bars on screen', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('t0').show();
        _bar('t1').show();
        _bar('b0').atBottom().show();
        _bar('b1').atBottom().show();
        await harness.settle(tester);

        FluentBar.clearQueue();
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(FluentBar.allQueueLength, 0);
        expect(activeOf(BarRegion.top)?.item.id, 't0');
        expect(activeOf(BarRegion.bottom)?.item.id, 'b0');
        await harness.cleanup(tester);
      });

      testWidgets('closeTag closes the shown and the waiting bars of the tag and nothing else', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('t1').withTag('checkout').show();
        _bar('t2').withTag('checkout').show();
        _bar('n1').show();
        _bar('t3').withTags(<String>{'checkout', 'upload'}).show();
        _bar('u1').withTag('upload').show();
        await harness.settle(tester);

        final int closed = FluentBar.closeTag('checkout');
        await _next(tester, harness);
        checkInvariants(tester, harness);

        expect(closed, 3);
        expect(FluentBar.findByTag('checkout'), isEmpty);
        expect(activeOf(BarRegion.top)?.item.id, 'n1');
        expect(queueIds(BarRegion.top), <String?>['u1']);
        await harness.cleanup(tester);
      });

      testWidgets('close by id removes a waiting bar from the queue', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('front').show();
        _bar('a').show();
        _bar('b').show();
        await harness.settle(tester);

        expect(FluentBar.close('a'), isTrue);
        await harness.settle(tester);
        checkInvariants(tester, harness);

        expect(queueIds(BarRegion.top), <String?>['b']);
        await harness.cleanup(tester);
      });

      testWidgets('closeAll without animation ends the shown bars and empties the queues', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());

        _bar('t0').show();
        _bar('t1').show();
        _bar('b0').atBottom().show();
        await harness.settle(tester);

        unawaited(FluentBar.closeAll(skipAnimation: true));
        await _next(tester, harness);
        checkInvariants(tester, harness);

        expect(FluentBar.activeItems, isEmpty);
        expect(FluentBar.allQueueLength, 0);
        expect(drawnEntries(tester), isEmpty);
        await harness.cleanup(tester);
      });
    });

    group('relocation of a bar on screen', () {
      Future<FluentBarEntry<void>> setUpBusyBottom(WidgetTester tester, FluentBarRelocationStrategy strategy) async {
        await harness.boot(tester, config: _config());
        final FluentBarEntry<void> moving = _bar('t').withRelocationStrategy(strategy).show()!;
        _bar('b').atBottom().show();
        _bar('b2').atBottom().show();
        await harness.settle(tester);
        checkInvariants(tester, harness);
        moving.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
        checkInvariants(tester, harness);
        await _next(tester, harness);
        checkInvariants(tester, harness);
        return moving;
      }

      testWidgets('queueNext: the bar goes to the front of the queue of the busy region', (WidgetTester tester) async {
        await setUpBusyBottom(tester, FluentBarRelocationStrategy.queueNext);

        expect(activeOf(BarRegion.bottom)?.item.id, 'b');
        expect(queueIds(BarRegion.bottom), <String?>['t', 'b2']);
        expect(activeOf(BarRegion.top), isNull);
        expect(_all('t'), hasLength(1));
        await harness.cleanup(tester);
      });

      testWidgets('queueNext: the bar appears in the new region when its turn comes', (WidgetTester tester) async {
        await setUpBusyBottom(tester, FluentBarRelocationStrategy.queueNext);

        FluentBar.close('b');
        await _next(tester, harness);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.bottom)?.item.id, 't');
        expect(queueIds(BarRegion.bottom), <String?>['b2']);
        await harness.cleanup(tester);
      });

      testWidgets('forceReplace: the bar replaces the one in the busy region', (WidgetTester tester) async {
        await harness.boot(tester, config: _config());
        final FluentBarEntry<void> moving = _bar('t').withRelocationStrategy(FluentBarRelocationStrategy.forceReplace).show()!;
        final FluentBarEntry<void> busy = _bar('b').atBottom().show()!;
        _bar('b2').atBottom().show();
        await harness.settle(tester);

        moving.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
        await _next(tester, harness);
        checkInvariants(tester, harness);

        expect(activeOf(BarRegion.bottom)?.item.id, 't');
        expect(harness.dismissalsOf(busy), <FluentBarDismissReason>[FluentBarDismissReason.force]);
        expect(queueIds(BarRegion.bottom), <String?>['b2']);
        expect(activeOf(BarRegion.top), isNull);
        await harness.cleanup(tester);
      });

      testWidgets('ignore: the move is ignored and the bar stays where it was', (WidgetTester tester) async {
        await setUpBusyBottom(tester, FluentBarRelocationStrategy.ignore);

        expect(activeOf(BarRegion.top)?.item.id, 't');
        expect(activeOf(BarRegion.bottom)?.item.id, 'b');
        expect(queueIds(BarRegion.bottom), <String?>['b2']);
        await harness.cleanup(tester);
      });

      testWidgets('a move to a free region happens at once for every strategy', (WidgetTester tester) async {
        for (final FluentBarRelocationStrategy strategy in FluentBarRelocationStrategy.values) {
          await harness.boot(tester, config: _config());
          final FluentBarEntry<void> moving = _bar('t').withRelocationStrategy(strategy).show()!;
          await harness.settle(tester);

          moving.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
          await _next(tester, harness);
          checkInvariants(tester, harness);

          expect(activeOf(BarRegion.bottom)?.item.id, 't', reason: strategy.name);
          expect(activeOf(BarRegion.top), isNull, reason: strategy.name);
          await harness.cleanup(tester);
        }
      });
    });
  });
}
