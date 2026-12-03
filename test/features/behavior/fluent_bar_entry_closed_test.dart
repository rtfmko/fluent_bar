import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  FluentBarDismissReason? reasonOf(FluentBarEntry<dynamic> entry) {
    FluentBarDismissReason? reason;
    entry.closed.then((FluentBarDismissReason value) => reason = value);
    return reason;
  }

  Future<FluentBarDismissReason?> settled(WidgetTester tester, FluentBarEntry<dynamic> entry) async {
    FluentBarDismissReason? reason;
    unawaited(entry.closed.then((FluentBarDismissReason value) => reason = value));
    await harness.settle(tester);
    await tester.pump();
    return reason;
  }

  group('closed', () {
    testWidgets('completes with timeout when the time runs out', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('a').withDuration(const Duration(seconds: 1)).show()!;
      FluentBarDismissReason? reason;
      unawaited(entry.closed.then((FluentBarDismissReason value) => reason = value));
      await harness.settle(tester);
      expect(reason, isNull);

      await harness.advance(tester, const Duration(seconds: 2));
      await harness.settle(tester);

      expect(reason, FluentBarDismissReason.timeout);
      await harness.cleanup(tester);
    });

    testWidgets('completes with the reason given to close', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('a').persistent().show()!;
      await harness.settle(tester);

      entry.controller.close(reason: FluentBarDismissReason.force);

      expect(await settled(tester, entry), FluentBarDismissReason.force);
      await harness.cleanup(tester);
    });

    testWidgets('completes with closeButton when the user closes the bar', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('a').persistent().withCloseButton().show()!;
      await harness.settle(tester);

      await tester.tap(find.byType(FluentBarCloseButton));

      expect(await settled(tester, entry), FluentBarDismissReason.closeButton);
      await harness.cleanup(tester);
    });

    testWidgets('completes after onDismiss', (WidgetTester tester) async {
      await harness.boot(tester);
      final List<String> order = <String>[];
      final FluentBarEntry<void> entry = FluentBar.info<void>('a').persistent().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => order.add('onDismiss')).show()!;
      unawaited(entry.closed.then((FluentBarDismissReason value) => order.add('closed')));
      await harness.settle(tester);

      entry.controller.close();
      await harness.settle(tester);
      await tester.pump();

      expect(order, <String>['onDismiss', 'closed']);
      await harness.cleanup(tester);
    });

    testWidgets('completes once, a second close changes nothing', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('a').persistent().show()!;
      int calls = 0;
      unawaited(entry.closed.then((FluentBarDismissReason value) => calls++));
      await harness.settle(tester);

      entry.controller.close();
      entry.controller.close(reason: FluentBarDismissReason.force);
      await harness.settle(tester);
      entry.controller.close();
      await harness.settle(tester);

      expect(calls, 1);
      expect(await entry.closed, FluentBarDismissReason.manual);
      await harness.cleanup(tester);
    });

    testWidgets('completes for a waiting bar that is closed in the queue', (WidgetTester tester) async {
      await harness.boot(tester);
      FluentBar.info<void>('front').persistent().show();
      final FluentBarEntry<void> waiting = FluentBar.info<void>('waiting').persistent().show()!;
      await harness.settle(tester);
      expect(waiting.state, FluentBarLifecycleState.queued);

      await FluentBar.closeAll(reason: FluentBarDismissReason.force);

      expect(await settled(tester, waiting), FluentBarDismissReason.force);
      await harness.cleanup(tester);
    });

    testWidgets('completes with dropped for a bar pushed out of a full queue', (WidgetTester tester) async {
      await harness.boot(tester);
      FluentBar.info<void>('front').persistent().show();
      await harness.settle(tester);
      final FluentBarEntry<void> first = FluentBar.info<void>('first').persistent().show()!;
      final FluentBarEntry<void> second = FluentBar.info<void>('second').persistent().show()!;
      await harness.settle(tester);

      FluentBar.updateConfig(FluentBar.currentConfig.copyWith(maxQueueLength: 1));
      await harness.settle(tester);

      final FluentBarEntry<void> dropped = first.state == FluentBarLifecycleState.dismissed ? first : second;
      expect(dropped.state, FluentBarLifecycleState.dismissed);
      expect(await dropped.closed, FluentBarDismissReason.dropped);
      await harness.cleanup(tester);
    });

    testWidgets('completes with force for a bar replaced by a forced one', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> shown = FluentBar.info<void>('shown').persistent().show()!;
      await harness.settle(tester);

      FluentBar.info<void>('forced').persistent().forced().show();

      expect(await settled(tester, shown), FluentBarDismissReason.force);
      await harness.cleanup(tester);
    });

    testWidgets('completes for bars removed by closeAll without animation', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> shown = FluentBar.info<void>('shown').persistent().show()!;
      final FluentBarEntry<void> waiting = FluentBar.info<void>('waiting').persistent().show()!;
      await harness.settle(tester);

      unawaited(FluentBar.closeAll(skipAnimation: true));
      await tester.pump();

      expect(reasonOf(shown), isNull);
      expect(await settled(tester, shown), isNotNull);
      expect(await settled(tester, waiting), isNotNull);
      await harness.cleanup(tester);
    });

    testWidgets('does not complete when the bar moves to another region', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('a').persistent().show()!;
      FluentBarDismissReason? reason;
      unawaited(entry.closed.then((FluentBarDismissReason value) => reason = value));
      await harness.settle(tester);

      entry.controller.patchBehavior((FluentBarBehavior behavior) => behavior.copyWith(position: FluentBarPosition.bottom));
      await harness.settle(tester);
      await harness.settle(tester);

      expect(reason, isNull);
      expect(entry.position, FluentBarPosition.bottom);

      entry.controller.close();
      await harness.settle(tester);
      await tester.pump();
      expect(reason, FluentBarDismissReason.manual);
      await harness.cleanup(tester);
    });
  });

  group('getters', () {
    testWidgets('state, id and isOnScreen follow the life of the bar', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> front = FluentBar.info<void>('front', id: 'front').persistent().show()!;
      final FluentBarEntry<void> waiting = FluentBar.info<void>('waiting').persistent().show()!;
      await harness.settle(tester);

      expect(front.id, 'front');
      expect(waiting.id, isNull);
      expect(front.state, FluentBarLifecycleState.visible);
      expect(front.isOnScreen, isTrue);
      expect(waiting.state, FluentBarLifecycleState.queued);
      expect(waiting.isOnScreen, isFalse);

      front.controller.close();
      await harness.settle(tester);
      await tester.pump();

      expect(front.state, FluentBarLifecycleState.dismissed);
      expect(front.isOnScreen, isFalse);
      expect(waiting.isOnScreen, isTrue);
      await harness.cleanup(tester);
    });

    testWidgets('position comes from the bar, else the type, else the config', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig.copyWith(defaultPosition: FluentBarPosition.bottom));
      final FluentBarEntry<void> fromConfig = FluentBar.info<void>('config').persistent().show()!;
      final FluentBarEntry<void> fromBar = FluentBar.info<void>('bar').at(FluentBarPosition.center).persistent().show()!;
      final FluentBarEntry<void> fromType = FluentBarItem<void>(
        message: 'type',
        type: FluentBarType.info.copyWith(position: FluentBarPosition.centerLeft),
        isPersistent: true,
      ).show()!;

      expect(fromConfig.position, FluentBarPosition.bottom);
      expect(fromBar.position, FluentBarPosition.center);
      expect(fromType.position, FluentBarPosition.centerLeft);
      await harness.cleanup(tester);
    });

    testWidgets('priority comes from the bar, else the type, after typeOverrides', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: quickConfig.copyWith(typeOverrides: <FluentBarType, FluentBarType>{FluentBarType.info: FluentBarType.info.copyWith(priority: FluentBarPriority.critical)}),
      );
      final FluentBarEntry<void> own = FluentBar.info<void>('own').withPriority(FluentBarPriority.low).persistent().show()!;
      final FluentBarEntry<void> overridden = FluentBar.info<void>('overridden').persistent().show()!;
      final FluentBarEntry<void> plain = FluentBar.success<void>('plain').persistent().show()!;

      expect(own.priority, FluentBarPriority.low);
      expect(overridden.priority, FluentBarPriority.critical);
      expect(plain.priority, FluentBarType.success.priority);
      await harness.cleanup(tester);
    });
  });
}
