import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'fuzz_runner.dart';
import 'queue_model.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  void regression(String name, List<FuzzOp> ops, {FuzzSettings settings = const FuzzSettings(), String? skip}) {
    group(name, () {
      testWidgets('the library follows the model', (WidgetTester tester) async {
        await expectScenario(tester, harness, settings, ops);
      });
    }, skip: skip);
  }

  group('fuzz regressions', () {
    regression('a waiting bar closed by id gets its onDismiss once', const <FuzzOp>[ShowOp(slot: 0), ShowOp(slot: 1), CloseOp(1)]);

    regression('a waiting bar closed by closeAll gets its onDismiss once', const <FuzzOp>[ShowOp(slot: 0), ShowOp(), CloseAllOp()]);

    regression('a waiting bar closed by its tag gets its onDismiss once', const <FuzzOp>[ShowOp(slot: 0), ShowOp(slot: 1, tag: 't1'), CloseTagOp('t1')]);

    regression('a waiting bar removed by clearQueue gets its onDismiss once', const <FuzzOp>[ShowOp(slot: 0), ShowOp(slot: 1), ClearQueueOp()]);

    regression('waiting forced bars are ordered by priority', const <FuzzOp>[
      ShowOp(position: FluentBarPosition.bottom, priority: FluentBarPriority.critical, forced: true),
      ShowOp(position: FluentBarPosition.bottom, priority: FluentBarPriority.high, forced: true),
      ShowOp(slot: 0, position: FluentBarPosition.bottom, priority: FluentBarPriority.critical, forced: true),
    ], skip: 'G8: waiting forced bars keep the order of requests instead of priority');

    regression('an ignored duplicate of a waiting progress bar does not change its priority', const <FuzzOp>[
      ShowOp(slot: 3),
      ShowOp(slot: 0, progress: true),
      ShowOp(slot: 5, priority: FluentBarPriority.high),
      ShowOp(slot: 0, priority: FluentBarPriority.critical, policy: FluentBarDuplicatePolicy.ignore, progress: true),
    ]);

    regression('an ignored duplicate of a waiting bar does not change its priority', const <FuzzOp>[
      ShowOp(slot: 3),
      ShowOp(slot: 0),
      ShowOp(slot: 5, priority: FluentBarPriority.high),
      ShowOp(slot: 0, priority: FluentBarPriority.critical, policy: FluentBarDuplicatePolicy.ignore),
    ]);

    regression(
      'a bar dropped from a full queue still gets an entry from show()',
      const <FuzzOp>[ShowOp(slot: 0), ShowOp(slot: 1), ShowOp(slot: 2, priority: FluentBarPriority.low)],
      settings: const FuzzSettings(maxQueueLength: 1, allowOverflow: true),
      skip: 'G9: show() returns null for a dropped bar',
    );

    regression('a waiting bar that gives way to a forced bar ends with dropped', const <FuzzOp>[
      ShowOp(slot: 0, forced: true),
      ShowOp(slot: 1),
      ShowOp(slot: 2, forced: true),
    ], settings: const FuzzSettings(maxQueueLength: 1, allowOverflow: true));
  });
}
