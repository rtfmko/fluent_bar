import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

int _drawn(WidgetTester tester, String id) => findBar(id).evaluate().length;

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G7: one bar per region, one bar per identity', () {
    testWidgets('rapid shows in both regions leave one bar per region and queue the rest', (WidgetTester tester) async {
      await harness.boot(tester);

      for (int i = 0; i < 6; i++) {
        FluentBar.info<void>('top $i', id: 't$i').persistent().show();
        checkInvariants(tester, harness);
        FluentBar.info<void>('bottom $i', id: 'b$i').persistent().atBottom().show();
        checkInvariants(tester, harness);
      }
      await harness.settle(tester);

      expect(activeOf(BarRegion.top)?.item.id, 't0');
      expect(activeOf(BarRegion.bottom)?.item.id, 'b0');
      expect(queueIds(BarRegion.top), <String?>['t1', 't2', 't3', 't4', 't5']);
      expect(queueIds(BarRegion.bottom), <String?>['b1', 'b2', 'b3', 'b4', 'b5']);
      expect(drawnEntries(tester), hasLength(2));
      checkInvariants(tester, harness);
      harness.expectNoReports();
      await harness.cleanup(tester);
    });

    testWidgets('top, left, right and center share one region', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('top', id: 'top').persistent().atTop().show();
      FluentBar.info<void>('left', id: 'left').persistent().at(FluentBarPosition.centerLeft).show();
      FluentBar.info<void>('right', id: 'right').persistent().at(FluentBarPosition.centerRight).show();
      FluentBar.info<void>('center', id: 'center').persistent().atCenter().show();
      await harness.settle(tester);

      expect(activeOf(BarRegion.top)?.item.id, 'top');
      expect(queueIds(BarRegion.top), <String?>['left', 'right', 'center']);
      expect(activeOf(BarRegion.bottom), isNull);
      expect(drawnEntries(tester), hasLength(1));
      checkInvariants(tester, harness);

      await harness.cleanup(tester);
    });

    testWidgets('each shared position waits for the bar on screen and takes its turn', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('left', id: 'left').withDuration(const Duration(seconds: 2)).at(FluentBarPosition.centerLeft).show();
      FluentBar.info<void>('right', id: 'right').withDuration(const Duration(seconds: 2)).at(FluentBarPosition.centerRight).show();
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(findBar('left'), findsOneWidget);
      expect(findBar('right'), findsNothing);

      await harness.advance(tester, const Duration(seconds: 3));
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(findBar('left'), findsNothing);
      expect(findBar('right'), findsOneWidget);
      await harness.cleanup(tester);
    });

    testWidgets('with enableMultiRegion off a bottom bar waits behind a top bar', (WidgetTester tester) async {
      await harness.boot(tester, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, enableMultiRegion: false));

      FluentBar.info<void>('top', id: 'top').persistent().show();
      FluentBar.info<void>('bottom', id: 'bottom').persistent().atBottom().show();
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(FluentBar.allQueueLength, 1);
      expect(findBar('top'), findsOneWidget);
      expect(findBar('bottom'), findsNothing);
      expect(drawnEntries(tester), hasLength(1));

      FluentBar.close('top');
      await harness.advance(tester, const Duration(seconds: 1));
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(findBar('bottom'), findsOneWidget);
      await harness.cleanup(tester);
    });

    testWidgets('a visible id shown again in the other region moves and is never doubled', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('first', id: 'x').persistent().show();
      await harness.settle(tester);
      checkInvariants(tester, harness);
      expect(activeOf(BarRegion.top)?.item.id, 'x');

      FluentBar.info<void>('second', id: 'x').persistent().atBottom().show();
      checkInvariants(tester, harness);
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(_drawn(tester, 'x'), 1);
      expect(activeOf(BarRegion.top), isNull);
      expect(activeOf(BarRegion.bottom)?.item.id, 'x');
      expect(FluentBar.activeItems.where((FluentBarEntry<dynamic> e) => e.item.id == 'x'), hasLength(1));
      expect(find.text('second'), findsOneWidget);
      expect(find.text('first'), findsNothing);
      await harness.cleanup(tester);
    });

    testWidgets('a queued id shown again in the other region exists once', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('front', id: 'front').persistent().show();
      FluentBar.info<void>('queued', id: 'x').persistent().show();
      await harness.settle(tester);
      checkInvariants(tester, harness);

      FluentBar.info<void>('queued again', id: 'x').persistent().atBottom().show();
      await harness.settle(tester);
      checkInvariants(tester, harness);

      final int copies = <FluentBarEntry<dynamic>>[...FluentBar.allQueue, ...FluentBar.activeItems].where((FluentBarEntry<dynamic> e) => e.item.id == 'x').length;
      expect(copies, 1);
      await harness.cleanup(tester);
    });

    testWidgets('an id shown again while its bar is leaving is never on screen twice for good', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: const FluentBarConfig(defaultTransitionDuration: Duration(milliseconds: 300), defaultReverseTransitionDuration: Duration(milliseconds: 300)),
      );

      final FluentBarEntry<void> first = FluentBar.info<void>('first', id: 'x').persistent().show()!;
      await harness.settle(tester);
      checkInvariants(tester, harness);

      first.close();
      await tester.pump(const Duration(milliseconds: 100));
      checkInvariants(tester, harness);
      FluentBar.info<void>('again', id: 'x').persistent().show();
      checkInvariants(tester, harness, uniqueIds: false);
      expect(_drawn(tester, 'x'), 1);

      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        checkInvariants(tester, harness, uniqueIds: false);
        expect(_drawn(tester, 'x'), 1);
      }
      checkInvariants(tester, harness);

      expect(_drawn(tester, 'x'), 1);
      expect(FluentBar.find('x'), isNotNull);
      expect(find.text('again'), findsOneWidget);
      expect(harness.dismissalsOf(first), hasLength(1));
      await harness.cleanup(tester);
    });

    testWidgets('an id shown again while its bar is held by a finger updates the same bar', (WidgetTester tester) async {
      await harness.boot(tester);

      final FluentBarEntry<void> first = FluentBar.info<void>('first', id: 'x').withDuration(const Duration(seconds: 30)).pauseOnTouch().dismissOnTap(false).show()!;
      await harness.settle(tester);

      final TestGesture gesture = await tester.startGesture(tester.getCenter(find.text('first')));
      await tester.pump(const Duration(seconds: 1));
      checkInvariants(tester, harness);

      final FluentBarEntry<void>? again = FluentBar.info<void>('again', id: 'x').withDuration(const Duration(seconds: 30)).show();
      await tester.pump();
      checkInvariants(tester, harness);

      expect(again, same(first));
      expect(_drawn(tester, 'x'), 1);
      expect(FluentBar.allQueueLength, 0);

      await gesture.up();
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(find.text('again'), findsOneWidget);
      expect(_drawn(tester, 'x'), 1);
      await harness.cleanup(tester);
    });

    testWidgets('an id shown again while its bar relocates stays one bar', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: const FluentBarConfig(defaultTransitionDuration: Duration(milliseconds: 200), defaultReverseTransitionDuration: Duration(milliseconds: 200)),
      );

      final FluentBarEntry<void> entry = FluentBar.info<void>('first', id: 'x').persistent().show()!;
      await harness.settle(tester);
      checkInvariants(tester, harness);

      entry.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
      checkInvariants(tester, harness);
      await tester.pump(const Duration(milliseconds: 50));
      checkInvariants(tester, harness);

      FluentBar.info<void>('again', id: 'x').persistent().show();
      checkInvariants(tester, harness);

      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        checkInvariants(tester, harness);
      }

      expect(_drawn(tester, 'x'), 1);
      expect(FluentBar.activeItems.where((FluentBarEntry<dynamic> e) => e.item.id == 'x'), hasLength(1));
      await harness.cleanup(tester);
    });

    testWidgets('a forced duplicate of a visible bar does not double it', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('first', id: 'x').persistent().show();
      await harness.settle(tester);

      FluentBar.info<void>('forced', id: 'x').persistent().forced().show();
      checkInvariants(tester, harness);
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(_drawn(tester, 'x'), 1);
      expect(<FluentBarEntry<dynamic>>[...FluentBar.allQueue, ...FluentBar.activeItems].where((FluentBarEntry<dynamic> e) => e.item.id == 'x'), hasLength(1));
      expect(find.text('forced'), findsOneWidget);
      await harness.cleanup(tester);
    });

    testWidgets('a forced duplicate of a queued bar does not double it', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('front', id: 'front').persistent().show();
      FluentBar.info<void>('waiting', id: 'x').persistent().show();
      await harness.settle(tester);

      FluentBar.info<void>('forced', id: 'x').persistent().forced().show();
      checkInvariants(tester, harness);
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(<FluentBarEntry<dynamic>>[...FluentBar.allQueue, ...FluentBar.activeItems].where((FluentBarEntry<dynamic> e) => e.item.id == 'x'), hasLength(1));
      await harness.cleanup(tester);
    });

    testWidgets('a custom duplicateComparator decides what the same bar is', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: FluentBarConfig(
          defaultTransitionDuration: Duration.zero,
          duplicateComparator: (FluentBarItem<dynamic> incoming, FluentBarItem<dynamic> existing) => incoming.meta?['chat'] != null && incoming.meta?['chat'] == existing.meta?['chat'],
        ),
      );

      FluentBar.info<void>('hello', id: 'm1').persistent().withMeta(<String, dynamic>{'chat': 'alex'}).show();
      await harness.settle(tester);
      FluentBar.info<void>('how are you', id: 'm2').persistent().withMeta(<String, dynamic>{'chat': 'alex'}).show();
      await harness.settle(tester);
      checkInvariants(tester, harness, uniqueIds: false);

      expect(drawnEntries(tester), hasLength(1));
      expect(FluentBar.allQueueLength, 0);
      expect(find.text('how are you'), findsOneWidget);

      FluentBar.info<void>('other', id: 'm3').persistent().withMeta(<String, dynamic>{'chat': 'sam'}).show();
      await harness.settle(tester);
      checkInvariants(tester, harness, uniqueIds: false);

      expect(FluentBar.allQueueLength, 1);
      await harness.cleanup(tester);
    });

    testWidgets('a custom duplicateComparator also covers the other region', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: FluentBarConfig(
          defaultTransitionDuration: Duration.zero,
          duplicateComparator: (FluentBarItem<dynamic> incoming, FluentBarItem<dynamic> existing) => incoming.meta?['chat'] != null && incoming.meta?['chat'] == existing.meta?['chat'],
        ),
      );

      FluentBar.info<void>('hello', id: 'm1').persistent().withMeta(<String, dynamic>{'chat': 'alex'}).show();
      await harness.settle(tester);
      FluentBar.info<void>('how are you', id: 'm2').persistent().atBottom().withMeta(<String, dynamic>{'chat': 'alex'}).show();
      await harness.settle(tester);
      checkInvariants(tester, harness, uniqueIds: false);

      expect(drawnEntries(tester), hasLength(1));
      await harness.cleanup(tester);
    });

    testWidgets('bars without an id and with equal content are one bar', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('Saved').persistent().show();
      await harness.settle(tester);
      FluentBar.info<void>('Saved').persistent().show();
      FluentBar.info<void>('Saved').persistent().show();
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(drawnEntries(tester), hasLength(1));
      expect(FluentBar.allQueueLength, 0);
      await harness.cleanup(tester);
    });

    testWidgets('bars without an id and with different content are separate bars', (WidgetTester tester) async {
      await harness.boot(tester);

      FluentBar.info<void>('Saved').persistent().show();
      FluentBar.info<void>('Deleted').persistent().show();
      FluentBar.info<void>('Saved').withTitle('Title').persistent().show();
      await harness.settle(tester);
      checkInvariants(tester, harness);

      expect(drawnEntries(tester), hasLength(1));
      expect(FluentBar.allQueueLength, 2);
      await harness.cleanup(tester);
    });

    testWidgets('the allow policy keeps separate bars with one id and one bar per region', (WidgetTester tester) async {
      await harness.boot(tester);

      for (int i = 0; i < 3; i++) {
        FluentBar.info<void>('copy $i', id: 'x').persistent().withDuplicatePolicy(FluentBarDuplicatePolicy.allow).show();
        checkInvariants(tester, harness, uniqueIds: false);
      }
      await harness.settle(tester);
      checkInvariants(tester, harness, uniqueIds: false);

      expect(drawnEntries(tester), hasLength(1));
      expect(FluentBar.allQueueLength, 2);
      await harness.cleanup(tester);
    });

    testWidgets('when the bar of a region closes only one waiting bar takes its place', (WidgetTester tester) async {
      await harness.boot(tester);

      for (int i = 0; i < 4; i++) {
        FluentBar.info<void>('bar $i', id: 'a$i').persistent().show();
      }
      await harness.settle(tester);

      for (int i = 0; i < 3; i++) {
        FluentBar.close('a$i');
        checkInvariants(tester, harness);
        await harness.advance(tester, const Duration(seconds: 1));
        await harness.settle(tester);
        checkInvariants(tester, harness);
        expect(drawnEntries(tester), hasLength(1));
        expect(activeOf(BarRegion.top)?.item.id, 'a${i + 1}');
      }
      await harness.cleanup(tester);
    });
  });
}
