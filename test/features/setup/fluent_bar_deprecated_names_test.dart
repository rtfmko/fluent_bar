// ignore_for_file: deprecated_member_use_from_same_package
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

class _OldNamedStrategy extends SmartQueueStrategy {
  const _OldNamedStrategy();
}

void main() {
  final FluentHarness h = FluentHarness()..install();

  List<String?> ids(List<FluentBarEntry<dynamic>> queue) => queue.map((FluentBarEntry<dynamic> e) => e.item.id).toList();

  group('facade getters', () {
    testWidgets('old main names return what the top names return', (WidgetTester tester) async {
      await h.boot(tester);
      final FluentBarEntry<void>? top = FluentBar.showInfo<void>('Top', isPersistent: true);
      FluentBar.showInfo<void>('Queued 1', isPersistent: true);
      FluentBar.showInfo<void>('Queued 2', isPersistent: true);

      expect(FluentBar.mainActiveItem, same(top));
      expect(FluentBar.mainActiveItem, same(FluentBar.topActiveItem));
      expect(FluentBar.mainQueue, FluentBar.topQueue);
      expect(FluentBar.mainQueue, hasLength(2));
      expect(FluentBar.mainQueueLength, FluentBar.topQueueLength);
      expect(FluentBar.mainQueueLength, 2);
      expect(FluentBar.mainQueueLengthNotifier, same(FluentBar.topQueueLengthNotifier));
      expect(FluentBar.mainQueueLengthNotifier.value, 2);
    });
  });

  group('facade methods', () {
    testWidgets('updateItemPriority does what setPriority does', (WidgetTester tester) async {
      await h.boot(tester);
      FluentBar.showInfo<void>('Active', isPersistent: true);
      FluentBar.showInfo<void>('A', id: 'a', isPersistent: true);
      FluentBar.showInfo<void>('B', id: 'b', isPersistent: true);
      FluentBar.showInfo<void>('C', id: 'c', isPersistent: true);

      FluentBar.setPriority(id: 'b', newPriority: FluentBarPriority.critical);
      final List<String?> viaNew = ids(FluentBar.topQueue);
      FluentBar.setPriority(id: 'b', newPriority: FluentBarPriority.low);
      FluentBar.updateItemPriority(id: 'b', newPriority: FluentBarPriority.critical);

      expect(ids(FluentBar.topQueue), viaNew);
      expect(viaNew.first, 'b');
    });

    testWidgets('forceItem does what force does', (WidgetTester tester) async {
      await h.boot(tester);
      FluentBar.showInfo<void>('Active', isPersistent: true);
      final FluentBarEntry<void> viaNew = FluentBar.force<void>(FluentBar.error<void>('Forced new').persistent());
      final FluentBarEntry<void> viaOld = FluentBar.forceItem<void>(FluentBar.error<void>('Forced old').persistent());

      expect(viaOld.item.message, 'Forced old');
      expect(viaOld.isForce, viaNew.isForce);
      expect(viaOld.item.type, viaNew.item.type);
      expect(FluentBar.topQueue.first, same(viaOld));
    });

    for (final (String, void Function(String)) variant in <(String, void Function(String))>[
      ('forceQueued', (String id) => FluentBar.forceQueued(id: id)),
      ('forceItemFromQueue', (String id) => FluentBar.forceItemFromQueue(id: id)),
    ]) {
      testWidgets('${variant.$1} pulls a queued bar to the screen', (WidgetTester tester) async {
        await h.boot(tester);
        FluentBar.showInfo<void>('Active', isPersistent: true);
        FluentBar.showInfo<void>('A', id: 'a', isPersistent: true);
        FluentBar.showInfo<void>('B', id: 'b', isPersistent: true);

        variant.$2('b');

        expect(FluentBar.topActiveItem?.item.id, 'b');
        expect(ids(FluentBar.topQueue), isNot(contains('b')));
      });
    }
  });

  group('type aliases', () {
    test('QueueOperationResult is FluentBarQueueOperationResult', () {
      const QueueOperationResult result = QueueOperationResult(queue: <FluentBarEntry<dynamic>>[], shouldForce: true);
      const FluentBarQueueOperationResult same = FluentBarQueueOperationResult(queue: <FluentBarEntry<dynamic>>[], shouldForce: true);

      expect(result, isA<FluentBarQueueOperationResult>());
      expect(result.shouldForce, same.shouldForce);
      expect(result.queue, same.queue);
    });

    test('the old strategy names build the new classes', () {
      const SmartQueueStrategy smart = SmartQueueStrategy();
      const FifoQueueStrategy fifo = FifoQueueStrategy();
      const LifoQueueStrategy lifo = LifoQueueStrategy();

      expect(smart, isA<FluentBarSmartQueueStrategy>());
      expect(fifo, isA<FluentBarFifoQueueStrategy>());
      expect(lifo, isA<FluentBarLifoQueueStrategy>());
      expect(smart.runtimeType, FluentBarSmartQueueStrategy);
      expect(fifo.runtimeType, FluentBarFifoQueueStrategy);
      expect(lifo.runtimeType, FluentBarLifoQueueStrategy);
    });

    test('an old strategy name can be used in a const config', () {
      const FluentBarConfig config = FluentBarConfig(defaultQueueStrategy: FifoQueueStrategy());

      expect(config.defaultQueueStrategy, isA<FluentBarFifoQueueStrategy>());
    });

    test('an alias can be extended', () {
      const _OldNamedStrategy strategy = _OldNamedStrategy();
      const FluentBarSmartQueueStrategy reference = FluentBarSmartQueueStrategy();
      final FluentBarEntry<void> entry = FluentBarEntry<void>(
        item: FluentBarItem<void>(type: FluentBarType.info, message: 'A'),
      );

      expect(strategy, isA<FluentBarSmartQueueStrategy>());
      expect(strategy, isA<FluentBarQueueStrategy>());
      final FluentBarQueueOperationResult viaAlias = strategy.onEnqueue(queue: <FluentBarEntry<dynamic>>[], incoming: entry, config: const FluentBarConfig());
      final FluentBarQueueOperationResult viaNew = reference.onEnqueue(queue: <FluentBarEntry<dynamic>>[], incoming: entry, config: const FluentBarConfig());
      expect(viaAlias.queue, viaNew.queue);
      expect(viaAlias.shouldForce, viaNew.shouldForce);
    });
  });
}
