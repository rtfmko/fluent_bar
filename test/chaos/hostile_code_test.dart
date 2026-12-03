import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

class _HostileType extends FluentBarType {
  const _HostileType();

  @override
  String get name => boom('name');

  @override
  Duration? get duration => boom('duration');

  @override
  FluentBarPosition? get position => boom('position');

  @override
  FluentBarPriority get priority => boom('priority');

  @override
  FluentBarHapticType get haptic => boom('haptic');

  @override
  Color? get backgroundColor => boom('backgroundColor');

  @override
  bool? get showIcon => boom('showIcon');

  @override
  bool? get isPersistent => boom('isPersistent');

  @override
  bool? get dismissOnTap => boom('dismissOnTap');

  @override
  bool? get useSafeArea => boom('useSafeArea');

  @override
  FluentBarEntranceAnimation? get entranceAnimation => boom('entranceAnimation');

  @override
  FluentBarDuplicatePolicy? get duplicatePolicy => boom('duplicatePolicy');

  @override
  FluentBarProgressTheme? get progressTheme => boom('progressTheme');

  @override
  FluentBarRelocationStrategy? get relocationStrategy => boom('relocationStrategy');

  @override
  Duration? get transitionDuration => boom('transitionDuration');
}

class _FlakyType extends FluentBarType {
  _FlakyType();

  final bool Function() _durationThrows = throwsFromCall(3);
  final bool Function() _positionThrows = throwsFromCall(3);
  final bool Function() _priorityThrows = throwsFromCall(3);

  @override
  Duration? get duration => _durationThrows() ? boom('duration') : const Duration(seconds: 2);

  @override
  FluentBarPosition? get position => _positionThrows() ? boom('position') : FluentBarPosition.top;

  @override
  FluentBarPriority get priority => _priorityThrows() ? boom('priority') : FluentBarPriority.normal;
}

class _HostileStrategy extends FluentBarQueueStrategy {
  const _HostileStrategy();

  @override
  FluentBarQueueOperationResult onEnqueue({required List<FluentBarEntry<dynamic>> queue, required FluentBarEntry<dynamic> incoming, required FluentBarConfig config}) => boom('enqueue');

  @override
  (FluentBarEntry<dynamic>?, List<FluentBarEntry<dynamic>>) onDequeue({required List<FluentBarEntry<dynamic>> queue, required FluentBarConfig config}) => boom('dequeue');
}

class _FlakyStrategy extends FluentBarQueueStrategy {
  _FlakyStrategy();

  final FluentBarQueueStrategy _inner = const FluentBarSmartQueueStrategy();
  final bool Function() _enqueueThrows = throwsFromCall(3);
  final bool Function() _dequeueThrows = throwsFromCall(3);

  @override
  FluentBarQueueOperationResult onEnqueue({required List<FluentBarEntry<dynamic>> queue, required FluentBarEntry<dynamic> incoming, required FluentBarConfig config}) =>
      _enqueueThrows() ? boom('enqueue') : _inner.onEnqueue(queue: queue, incoming: incoming, config: config);

  @override
  (FluentBarEntry<dynamic>?, List<FluentBarEntry<dynamic>>) onDequeue({required List<FluentBarEntry<dynamic>> queue, required FluentBarConfig config}) =>
      _dequeueThrows() ? boom('dequeue') : _inner.onDequeue(queue: queue, config: config);
}

class _BoomPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => boom('paint');

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

final FluentBarTheme _hostileTheme = FluentBarTheme.material.copyWith(
  isDarkMode: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('isDarkMode'),
  constraints: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('constraints'),
  backgroundColor: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('backgroundColor'),
  iconColor: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('iconColor'),
  padding: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('padding'),
  margin: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('margin'),
  boxDecoration: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('boxDecoration'),
  titleStyle: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('titleStyle'),
  messageStyle: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => boom('messageStyle'),
);

Future<void> _tapBar(WidgetTester tester, String id) async {
  await tester.tap(find.descendant(of: findBar(id), matching: find.byType(Text)).first);
  await tester.pump();
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('onShow, onTap and onDismiss that throw are reported and the bar still lives and ends once', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = entryOf(
      FluentBar.info<void>(
        'hostile callbacks',
        id: 'cb',
      ).onShow((FluentBarItem<void> item) => boom('onShow')).onTap((void payload) => boom('onTap')).onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => boom('onDismiss')).show(),
    );
    await harness.settle(tester);
    expect(findBar('cb'), findsOneWidget);
    await _tapBar(tester, 'cb');
    await harness.advance(tester, const Duration(seconds: 1));

    harness.expectReported(type: FluentBarErrorType.callbackShow);
    harness.expectReported(type: FluentBarErrorType.callbackTap);
    harness.expectReported(type: FluentBarErrorType.callbackDismiss);
    expect(harness.dismissalsOf(entry), hasLength(1));
    await finish(tester, harness);
  });

  testWidgets('callbacks that throw only from the third call are reported each time', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final bool Function() shouldThrow = throwsFromCall(3);
    for (int i = 0; i < 5; i++) {
      FluentBar.info<void>('flaky $i', id: 'flaky-$i')
          .onShow((FluentBarItem<void> item) {
            if (shouldThrow()) boom('onShow');
          })
          .withDuration(const Duration(seconds: 1))
          .show();
    }
    for (int i = 0; i < 5; i++) {
      await harness.settle(tester);
      await harness.advance(tester, const Duration(seconds: 2));
      await ensureHealthy(tester, harness);
    }
    harness.expectReported(type: FluentBarErrorType.callbackShow, count: 3);
    await finish(tester, harness);
  });

  testWidgets('a content builder that throws is reported and the default content is drawn', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('fallback text', id: 'b').withContent((BuildContext context, FluentBarEntry<void> entry) => boom('builder')).show();
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.customBuilderAppearance);
    expect(findBar('b'), findsOneWidget);
    expect(find.text('fallback text'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('a content builder that throws only from the third build is reported', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final bool Function() shouldThrow = throwsFromCall(3);
    final FluentBarEntry<void> entry = entryOf(
      FluentBar.info<void>(
        'v0',
        id: 'b',
      ).withDuration(const Duration(seconds: 30)).withContent((BuildContext context, FluentBarEntry<void> e) => shouldThrow() ? boom('builder') : Text(e.item.message)).show(),
    );
    await harness.settle(tester);
    for (int i = 1; i <= 5; i++) {
      entry.update(message: 'v$i');
      await harness.advance(tester, const Duration(milliseconds: 50));
      await ensureHealthy(tester, harness);
    }
    harness.expectReported(type: FluentBarErrorType.customBuilderAppearance);
    expect(findBar('b'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('a content builder that returns a 5000 pixel box leaves the bar inside its area', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    FluentBar.info<void>('big', id: 'big').withContent((BuildContext context, FluentBarEntry<void> entry) => const SizedBox(width: 5000, height: 5000)).show();
    await harness.settle(tester);

    expect(tester.takeException(), isNull);
    expect(visibleBarRect(tester, 'big').height, lessThanOrEqualTo(480 * 0.7 + 0.5));
    await finish(tester, harness);
  });

  testWidgets('a content widget that throws in build does not reach the test', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('x', id: 'b').withContent((BuildContext context, FluentBarEntry<void> entry) => Builder(builder: (BuildContext context) => boom('build'))).show();
    await harness.settle(tester);

    await finish(tester, harness);
  });

  testWidgets('a content widget that throws in layout does not reach the test', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>(
      'x',
      id: 'b',
    ).withContent((BuildContext context, FluentBarEntry<void> entry) => LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints) => boom('layout'))).show();
    await harness.settle(tester);

    await finish(tester, harness);
  });

  testWidgets('a content widget that throws in paint does not reach the test', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('x', id: 'b').withContent((BuildContext context, FluentBarEntry<void> entry) => CustomPaint(painter: _BoomPainter(), size: const Size(40, 40))).show();
    await harness.settle(tester);

    await finish(tester, harness);
  });

  testWidgets('a type whose getters all throw is reported and the bar is shown with defaults', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.custom<void>(const _HostileType(), 'hostile type', id: 'type').show();
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.fluentBarType);
    expect(findBar('type'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('a type whose getters throw from the third call is survived across many bars', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarType type = _FlakyType();
    for (int i = 0; i < 6; i++) {
      FluentBar.custom<void>(type, 'flaky type $i', id: 'ft-$i').show();
    }
    for (int i = 0; i < 6; i++) {
      await harness.settle(tester);
      await harness.advance(tester, const Duration(seconds: 3));
      await ensureHealthy(tester, harness);
    }
    harness.expectReported(type: FluentBarErrorType.fluentBarType);
    await finish(tester, harness);
  });

  testWidgets('a theme whose methods all throw is reported and the bar is drawn with the base theme', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('themed', id: 'th').withTheme(_hostileTheme).show();
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.fluentBarTheme);
    expect(findBar('th'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('a global theme whose methods all throw is survived by every bar', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, defaultTheme: _hostileTheme),
    );

    FluentBar.info<void>('one', id: 'one').show();
    FluentBar.success<void>('two', id: 'two').atBottom().show();
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.fluentBarTheme);
    expect(findBar('one'), findsOneWidget);
    expect(findBar('two'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('a queue strategy that throws is reported and bars still go through the queue', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, queueStrategy: _HostileStrategy()),
    );

    for (int i = 0; i < 4; i++) {
      FluentBar.info<void>('q $i', id: 'q-$i').withDuration(const Duration(seconds: 1)).show();
    }
    await harness.settle(tester);
    harness.expectReported(type: FluentBarErrorType.queueEnqueue);
    for (int i = 0; i < 4; i++) {
      await harness.advance(tester, const Duration(seconds: 2));
      await harness.settle(tester);
      await ensureHealthy(tester, harness);
    }
    harness.expectReported(type: FluentBarErrorType.queueDequeue);
    await finish(tester, harness);
  });

  testWidgets('a queue strategy that throws from the third call keeps the queue consistent', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, queueStrategy: _FlakyStrategy()),
    );

    for (int i = 0; i < 8; i++) {
      FluentBar.info<void>('q $i', id: 'q-$i').withDuration(const Duration(seconds: 1)).show();
    }
    for (int i = 0; i < 8; i++) {
      await harness.settle(tester);
      await harness.advance(tester, const Duration(seconds: 2));
      await ensureHealthy(tester, harness);
    }
    await finish(tester, harness);
  });

  testWidgets('a duplicate comparator that throws is reported and the bars are treated as different', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: FluentBarConfig(
        defaultTransitionDuration: Duration.zero,
        defaultReverseTransitionDuration: Duration.zero,
        duplicateComparator: (FluentBarItem<dynamic> a, FluentBarItem<dynamic> b) => boom('comparator'),
      ),
    );

    FluentBar.info<void>('same', id: 'a').show();
    FluentBar.info<void>('same', id: 'b').show();
    FluentBar.info<void>('same', id: 'c').show();
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.callbackDuplicateComparator);
    await finish(tester, harness, uniqueIds: false);
  });

  testWidgets('an analytics listener that throws is reported and the other listeners still get the events', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);
    void bad(FluentBarAnalyticsPayload payload) => boom('analytics');
    FluentBar.addAnalyticsListener(bad);
    addTearDown(() => FluentBar.removeAnalyticsListener(bad));

    FluentBar.info<void>('events', id: 'ev').withDuration(const Duration(seconds: 1)).show();
    await harness.settle(tester);
    await harness.advance(tester, const Duration(seconds: 2));

    harness.expectReported(type: FluentBarErrorType.callbackAnalytics);
    expect(harness.events, contains(FluentBarAnalyticsEvent.dismissed));
    FluentBar.removeAnalyticsListener(bad);
    await finish(tester, harness);
  });

  testWidgets('an error handler that throws neither breaks the other handlers nor is reported again', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);
    void bad(FluentBarException error, StackTrace stackTrace) => boom('handler');
    FluentBar.addErrorHandler(bad);
    addTearDown(() => FluentBar.removeErrorHandler(bad));

    FluentBar.info<void>('x', id: 'h').onShow((FluentBarItem<void> item) => boom('onShow')).show();
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.callbackShow, count: 1);
    expect(harness.reports.where((FluentBarException e) => e.error is Boom && (e.error as Boom).where == 'handler'), isEmpty);
    FluentBar.removeErrorHandler(bad);
    await finish(tester, harness);
  });

  testWidgets('an action that never completes keeps the bar closable', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('action', id: 'act').withAction('Go', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) => Completer<void>().future).show();
    await harness.settle(tester);
    await tester.tap(find.text('Go'));
    await harness.advance(tester, const Duration(seconds: 1));
    expect(findBar('act'), findsOneWidget);

    await finish(tester, harness);
  });

  testWidgets('an action that throws is reported, also when it throws only from the third press', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final bool Function() shouldThrow = throwsFromCall(3);
    FluentBar.info<void>('action', id: 'act')
        .withDuration(const Duration(seconds: 60))
        .withAction(
          'Go',
          closeOnAction: false,
          onPressed: (FluentBarController<void> controller, void payload) {
            if (shouldThrow()) boom('action');
          },
        )
        .show();
    await harness.settle(tester);
    for (int i = 0; i < 5; i++) {
      await tester.tap(find.text('Go'));
      await harness.advance(tester, const Duration(milliseconds: 600));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 450)));
      await ensureHealthy(tester, harness);
    }

    harness.expectReported(type: FluentBarErrorType.actionPressed, count: 3);
    expect(findBar('act'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('a cancel button whose onCancel never completes keeps the bar closable', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.loading<void>('working', id: 'load').withCancelButton('Cancel', onCancel: () => Completer<void>().future).show();
    await harness.settle(tester);
    await tester.tap(find.text('Cancel'));
    await harness.advance(tester, const Duration(seconds: 1));

    await finish(tester, harness);
  });

  testWidgets('a cancel button whose onCancel throws is reported and the progress goes on', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = entryOf(FluentBar.loading<void>('working', id: 'load').withCancelButton('Cancel', onCancel: () => boom('cancel')).show());
    await harness.settle(tester);
    await tester.tap(find.text('Cancel'));
    await harness.advance(tester, const Duration(seconds: 1));

    harness.expectReported(type: FluentBarErrorType.actionPressed);
    entry.completeProgress(message: 'done');
    await harness.advance(tester, const Duration(seconds: 1));
    await finish(tester, harness);
  });

  testWidgets('a retry callback that never completes keeps the bar closable', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = entryOf(FluentBar.loading<void>('working', id: 'load', linear: true).show());
    await harness.settle(tester);
    entry.failProgress(message: 'failed', retryLabel: 'Retry', onRetry: () => Completer<void>().future);
    await harness.frames(tester);
    await tester.tap(find.text('Retry'));
    await harness.advance(tester, const Duration(seconds: 1));

    await finish(tester, harness);
  });

  testWidgets('the Retry button of a failed circular loading bar lies inside the bar and can be tapped', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = entryOf(FluentBar.loading<void>('working', id: 'load').show());
    await harness.settle(tester);
    entry.failProgress(message: 'failed', retryLabel: 'Retry', onRetry: () => boom('retry'));
    await harness.frames(tester);
    final Rect retry = tester.getRect(find.text('Retry'));
    final Rect bar = tester.getRect(find.descendant(of: findBar('load'), matching: find.byType(DecoratedBox)).first);
    expect(bar.contains(retry.center), isTrue, reason: 'bar $bar, retry label $retry');
    await finish(tester, harness);
  });

  testWidgets('a retry callback that throws is reported', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = entryOf(FluentBar.loading<void>('working', id: 'load', linear: true).show());
    await harness.settle(tester);
    entry.failProgress(message: 'failed', retryLabel: 'Retry', onRetry: () => boom('retry'));
    await harness.frames(tester);
    await tester.tap(find.text('Retry'));
    await harness.advance(tester, const Duration(seconds: 1));

    harness.expectReported(type: FluentBarErrorType.actionPressed);
    await finish(tester, harness);
  });

  testWidgets('progress callbacks that throw are reported and the progress still ends', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarItem<void> draft = FluentBar.loading<void>('p', id: 'p').copyWith(callbacks: FluentBarCallbacks<void>(onProgressCompleted: (FluentBarItem<void> item) => boom('completed')));
    final FluentBarEntry<void> entry = entryOf(draft.show());
    await harness.settle(tester);
    entry.completeProgress(message: 'ok');
    await harness.advance(tester, const Duration(seconds: 6));
    harness.expectReported(type: FluentBarErrorType.callbackProgressCompleted);
    await ensureHealthy(tester, harness);
    expect(harness.dismissalsOf(entry), hasLength(1));
    await finish(tester, harness);
  });

  testWidgets('a payload whose toString, equality and hash code throw does not break the bar', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<ToStringBomb> entry = entryOf(FluentBar.info<ToStringBomb>('bomb', id: 'bomb', payload: const ToStringBomb()).withDuration(const Duration(seconds: 1)).show());
    await harness.settle(tester);
    entry.update(payload: const ToStringBomb(), message: 'bomb again');
    FluentBar.info<ToStringBomb>('bomb 2', id: 'bomb', payload: const ToStringBomb()).show();
    await harness.advance(tester, const Duration(seconds: 2));
    await harness.settle(tester);

    await finish(tester, harness);
  });

  testWidgets('a config whose builders all throw is survived by every bar', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: FluentBarConfig(
        defaultTransitionDuration: Duration.zero,
        defaultReverseTransitionDuration: Duration.zero,
        defaultBuilder: (BuildContext context, FluentBarEntry<dynamic> entry) => boom('defaultBuilder'),
        defaultTransitionBuilder: (BuildContext context, Animation<double> animation, Widget child) => boom('transition'),
        defaultPositionBuilder: (BuildContext context, Widget child) => boom('position'),
      ),
    );

    FluentBar.info<void>('one', id: 'one').show();
    FluentBar.info<void>('two', id: 'two').atBottom().show();
    await harness.settle(tester);

    harness.expectReported(type: FluentBarErrorType.customBuilderAppearance);
    expect(findBar('one'), findsOneWidget);
    expect(findBar('two'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('patch callbacks that throw are reported and change nothing', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = entryOf(FluentBar.info<void>('patch', id: 'patch').withDuration(const Duration(seconds: 30)).show());
    await harness.settle(tester);
    entry.patchAppearance((FluentBarAppearance<void> a) => boom('patchAppearance'));
    entry.patchBehavior((FluentBarBehavior b) => boom('patchBehavior'));
    FluentBar.patchConfig((FluentBarConfig c) => boom('patchConfig'));
    await harness.advance(tester, const Duration(milliseconds: 50));

    harness.expectReported(type: FluentBarErrorType.patchCallback, count: 3);
    expect(findBar('patch'), findsOneWidget);
    await finish(tester, harness);
  });

  testWidgets('patchAppearance that returns an appearance of another payload type is reported as a warning', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<String> entry = entryOf(FluentBar.info<String>('patch', id: 'patch').withDuration(const Duration(seconds: 30)).show());
    await harness.settle(tester);
    entry.patchAppearance((FluentBarAppearance<String> a) => const FluentBarAppearance<int>());
    await harness.advance(tester, const Duration(milliseconds: 50));

    harness.expectReported(type: FluentBarErrorType.patchCallback, severity: FluentBarErrorSeverity.warning);
    await finish(tester, harness);
  });

  testWidgets('a transition builder and an effect builder that throw are reported', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> entry = entryOf(
      FluentBar.info<void>('fx', id: 'fx')
          .withDuration(const Duration(seconds: 30))
          .copyWith(
            appearance: FluentBarAppearance<void>(
              transitionBuilder: (BuildContext context, Animation<double> animation, Widget child) => boom('transition'),
              customEffectBuilder: (BuildContext context, AnimationController controller, Widget child) => boom('effect'),
            ),
          )
          .show(),
    );
    await harness.settle(tester);
    entry.customEffect();
    await harness.advance(tester, const Duration(seconds: 1));

    harness.expectReported(type: FluentBarErrorType.customBuilderTransition);
    await finish(tester, harness);
  });

  testWidgets('showFuture with success and error texts that throw reports and returns the result', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final Completer<int> done = Completer<int>();
    final Future<int> result = FluentBar.info<void>(
      'loading',
      id: 'fut',
    ).showFuture<int>(done.future, success: (int value) => boom('success'), onError: (Object error, StackTrace stackTrace) => boom('error'));
    await harness.settle(tester);
    done.complete(7);
    expect(await result, 7);
    await harness.advance(tester, const Duration(seconds: 1));

    harness.expectReported(type: FluentBarErrorType.fluentBarResolver);
    await finish(tester, harness);
  });

  testWidgets('showFuture that fails with a hostile error rethrows the error and leaves the bar healthy', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final Completer<int> done = Completer<int>();
    final Future<int> result = FluentBar.info<void>('loading', id: 'fut').showFuture<int>(done.future, onError: (Object error, StackTrace stackTrace) => boom('error'));
    final Future<void> expectation = expectLater(result, throwsA(isA<ToStringBomb>()));
    await harness.settle(tester);
    done.completeError(const ToStringBomb());
    await expectation;
    await harness.advance(tester, const Duration(seconds: 1));

    harness.expectReported(type: FluentBarErrorType.fluentBarResolver);
    await finish(tester, harness);
  });

  testWidgets('showFuture that never completes keeps the bar closable', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    unawaited(FluentBar.info<void>('loading', id: 'fut').showFuture<int>(Completer<int>().future));
    await harness.settle(tester);
    await harness.advance(tester, const Duration(seconds: 10));

    await finish(tester, harness);
  });
}
