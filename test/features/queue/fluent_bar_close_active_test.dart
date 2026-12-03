import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  FluentBarEntry<void> show(String id, {FluentBarPosition position = FluentBarPosition.top}) => FluentBar.info<void>(id, id: id).at(position).persistent().show()!;

  group('closeActive with a position', () {
    testWidgets('closes the bar of that region only', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> top = show('top');
      final FluentBarEntry<void> bottom = show('bottom', position: FluentBarPosition.bottom);
      await harness.settle(tester);

      await FluentBar.closeActive(position: FluentBarPosition.bottom);
      await harness.settle(tester);

      expect(FluentBar.activeItems, <FluentBarEntry<dynamic>>[top]);
      expect(harness.dismissalsOf(bottom), <FluentBarDismissReason>[FluentBarDismissReason.manual]);
      await harness.cleanup(tester);
    });

    testWidgets('left, right and center close the bar of the top region', (WidgetTester tester) async {
      for (final FluentBarPosition position in <FluentBarPosition>[FluentBarPosition.centerLeft, FluentBarPosition.centerRight, FluentBarPosition.center]) {
        await harness.boot(tester);
        show('top');
        final FluentBarEntry<void> bottom = show('bottom', position: FluentBarPosition.bottom);
        await harness.settle(tester);

        await FluentBar.closeActive(position: position);
        await harness.settle(tester);

        expect(FluentBar.activeItems, <FluentBarEntry<dynamic>>[bottom], reason: position.name);
        await harness.cleanup(tester);
      }
    });

    testWidgets('shows the next bar of that region from the queue', (WidgetTester tester) async {
      await harness.boot(tester);
      show('bottom 1', position: FluentBarPosition.bottom);
      final FluentBarEntry<void> next = show('bottom 2', position: FluentBarPosition.bottom);
      await harness.settle(tester);

      await FluentBar.closeActive(position: FluentBarPosition.bottom);
      await harness.settle(tester);

      expect(FluentBar.bottomActiveItem, same(next));
      await harness.cleanup(tester);
    });

    testWidgets('with an empty region does nothing', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> top = show('top');
      await harness.settle(tester);

      await FluentBar.closeActive(position: FluentBarPosition.bottom);
      await harness.settle(tester);

      expect(FluentBar.activeItems, <FluentBarEntry<dynamic>>[top]);
      await harness.cleanup(tester);
    });

    testWidgets('with one region closes what is on screen, a bar left at the bottom too', (WidgetTester tester) async {
      await harness.boot(tester);
      show('top');
      show('bottom', position: FluentBarPosition.bottom);
      await harness.settle(tester);
      FluentBar.updateConfig(FluentBar.currentConfig.copyWith(enableMultiRegion: false));

      await FluentBar.closeActive(position: FluentBarPosition.top);
      await harness.settle(tester);

      expect(FluentBar.activeItems, isEmpty);
      await harness.cleanup(tester);
    });

    testWidgets('without a position closes both regions as before', (WidgetTester tester) async {
      await harness.boot(tester);
      show('top');
      show('bottom', position: FluentBarPosition.bottom);
      await harness.settle(tester);

      await FluentBar.closeActive();
      await harness.settle(tester);

      expect(FluentBar.activeItems, isEmpty);
      await harness.cleanup(tester);
    });
  });

  group('closeLatest', () {
    testWidgets('closes the bar that appeared last, whatever its region', (WidgetTester tester) async {
      await harness.boot(tester);
      show('bottom', position: FluentBarPosition.bottom);
      await harness.settle(tester);
      final FluentBarEntry<void> top = show('top');
      await harness.settle(tester);
      expect(FluentBar.lastActiveItem, same(top));

      await FluentBar.closeLatest(reason: FluentBarDismissReason.force);
      await harness.settle(tester);

      expect(FluentBar.activeItems.single.item.id, 'bottom');
      expect(harness.dismissalsOf(top), <FluentBarDismissReason>[FluentBarDismissReason.force]);
      await harness.cleanup(tester);
    });

    testWidgets('with nothing on screen does nothing', (WidgetTester tester) async {
      await harness.boot(tester);

      await FluentBar.closeLatest();
      await harness.settle(tester);

      expect(FluentBar.activeItems, isEmpty);
      harness.expectReported(count: 0);
      await harness.cleanup(tester);
    });

    testWidgets('skipAnimation removes the bar in the same frame', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> top = show('top');
      await harness.settle(tester);

      await FluentBar.closeLatest(skipAnimation: true);
      await tester.pump();

      expect(find.text('top'), findsNothing);
      expect(top.controller.stateNotifier.value, FluentBarLifecycleState.dismissed);
      await harness.cleanup(tester);
    });
  });
}
