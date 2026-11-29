import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

class _Profile {
  const _Profile(this.name);

  final String name;
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('a success turns the bar into the success type with the text from success', (WidgetTester tester) async {
    await harness.boot(tester);
    final Completer<int> task = Completer<int>();

    final Future<int> result = FluentBar.loading<void>('Saving', id: 'save').showFuture(task.future, success: (int value) => 'Saved $value');
    await harness.settle(tester);
    expect(FluentBar.find('save')!.item.progressState, isA<FluentBarProgressState>());

    task.complete(7);
    await harness.settle(tester);

    expect(await result, 7);
    expect(FluentBar.find('save')!.item.message, 'Saved 7');
    expect(FluentBar.find('save')!.item.type, FluentBarType.success);
    await harness.cleanup(tester);
  });

  testWidgets('a failure gives onError the error and its stack trace', (WidgetTester tester) async {
    await harness.boot(tester);
    final Completer<int> task = Completer<int>();
    Object? seenError;
    StackTrace? seenStack;
    final StackTrace thrownStack = StackTrace.current;

    final Future<int> result = FluentBar.loading<void>('Saving', id: 'save').showFuture(
      task.future,
      onError: (Object error, StackTrace stackTrace) {
        seenError = error;
        seenStack = stackTrace;
        return 'Failed: $error';
      },
    );
    unawaited(result.then((int _) {}, onError: (Object _) {}));
    await harness.settle(tester);

    task.completeError(StateError('offline'), thrownStack);
    await harness.settle(tester);

    expect(seenError, isA<StateError>());
    expect(seenStack, same(thrownStack));
    expect(FluentBar.find('save')!.item.message, 'Failed: Bad state: offline');
    expect(FluentBar.find('save')!.item.type, FluentBarType.error);
    await expectLater(result, throwsStateError);
    await harness.cleanup(tester);
  });

  testWidgets('the entry keeps the payload type of the draft', (WidgetTester tester) async {
    await harness.boot(tester);

    unawaited(FluentBar.loading<_Profile>('Saving', id: 'save').withPayload(const _Profile('Ann')).showFuture(Future<void>.value()));
    await harness.settle(tester);

    final FluentBarEntry<dynamic> entry = FluentBar.find('save')!;
    expect(entry, isA<FluentBarEntry<_Profile>>());
    expect((entry as FluentBarEntry<_Profile>).item.payload?.name, 'Ann');
    await harness.cleanup(tester);
  });

  testWidgets('a draft without progress gets an indeterminate one, a draft with progress keeps it', (WidgetTester tester) async {
    await harness.boot(tester);
    final Completer<void> task = Completer<void>();

    unawaited(FluentBar.info<void>('plain', id: 'plain').showFuture(task.future));
    unawaited(FluentBar.info<void>('valued', id: 'valued').atBottom().withProgress(const FluentBarProgressState.value(0.3)).showFuture(task.future));
    await harness.settle(tester);

    expect(FluentBar.find('plain')!.item.progressState, isA<FluentBarProgressIndeterminate>());
    expect(FluentBar.find('valued')!.controller.taskProgressNotifier.value, closeTo(0.3, 0.001));
    task.complete();
    await harness.settle(tester);
    await harness.cleanup(tester);
  });

  testWidgets('without success or onError the text stays and only the type changes', (WidgetTester tester) async {
    await harness.boot(tester);

    unawaited(FluentBar.loading<void>('Working', id: 'w').showFuture(Future<void>.value(), successType: FluentBarType.warning));
    await harness.settle(tester);
    await harness.settle(tester);

    expect(FluentBar.find('w')!.item.message, 'Working');
    expect(FluentBar.find('w')!.item.type, FluentBarType.warning);
    await harness.cleanup(tester);
  });

  testWidgets('an onError that throws is reported and the bar still fails', (WidgetTester tester) async {
    await harness.boot(tester);
    final Completer<void> task = Completer<void>();

    final Future<void> result = FluentBar.loading<void>('Working', id: 'w').showFuture(task.future, onError: (Object error, StackTrace stackTrace) => throw StateError('describe'));
    unawaited(result.then((void _) {}, onError: (Object _) {}));
    await harness.settle(tester);
    task.completeError(StateError('task'));
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.fluentBarResolver);
    expect(FluentBar.find('w')!.item.type, FluentBarType.error);
    expect(FluentBar.find('w')!.item.message, 'Working');
    await harness.cleanup(tester);
  });

  testWidgets('a dropped bar still returns the future', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig.copyWith(maxQueueLength: 1));
    FluentBar.info<void>('front').persistent().show();
    await harness.settle(tester);
    FluentBar.info<void>('waiting').persistent().withPriority(FluentBarPriority.critical).show();

    final Future<int> result = FluentBar.loading<void>('dropped').showFuture(Future<int>.value(3));

    expect(await result, 3);
    await harness.cleanup(tester);
  });
}
