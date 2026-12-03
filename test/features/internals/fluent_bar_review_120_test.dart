import 'package:fluent_bar/src/internal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

class _LastIsShownFirst extends FluentBarQueueStrategy {
  const _LastIsShownFirst();

  @override
  FluentBarQueueOperationResult onEnqueue({required List<FluentBarEntry<dynamic>> queue, required FluentBarEntry<dynamic> incoming, required FluentBarConfig config}) =>
      FluentBarQueueOperationResult(queue: <FluentBarEntry<dynamic>>[...queue, incoming], shouldForce: incoming.isForced);

  @override
  (FluentBarEntry<dynamic>?, List<FluentBarEntry<dynamic>>) onDequeue({required List<FluentBarEntry<dynamic>> queue, required FluentBarConfig config}) =>
      queue.isEmpty ? (null, queue) : (queue.last, queue.sublist(0, queue.length - 1));
}

class _OwnAppTheme extends FluentBarAppTheme {
  const _OwnAppTheme({super.brightness});
}

void main() {
  final FluentHarness harness = FluentHarness()..install();
  const FluentBarConfig slowExit = FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration(milliseconds: 300));

  group('failProgress', () {
    Future<(FluentBarEntry<void>, List<String>)> boot(WidgetTester tester) async {
      await harness.boot(tester);
      final List<String> failed = <String>[];
      final FluentBarItem<void> item = FluentBar.info<void>('Bar', id: 'bar').persistent();
      final FluentBarEntry<void> entry = item.copyWith(callbacks: FluentBarCallbacks<void>(onProgressFailed: (FluentBarItem<void> item) => failed.add(item.message))).show()!;
      await harness.settle(tester);
      return (entry, failed);
    }

    testWidgets('is reported for a bar without progress, once', (WidgetTester tester) async {
      final (FluentBarEntry<void> entry, List<String> failed) = await boot(tester);
      entry.controller.failProgress(message: 'Failed');
      await harness.settle(tester);
      expect(failed, <String>['Bar']);
      expect(find.text('Failed'), findsOneWidget);

      entry.controller.failProgress(message: 'Again');
      await harness.settle(tester);
      expect(failed, <String>['Bar']);
      expect(find.text('Again'), findsNothing);
      await harness.cleanup(tester);
    });

    testWidgets('is reported again after the progress ran again', (WidgetTester tester) async {
      final (FluentBarEntry<void> entry, List<String> failed) = await boot(tester);
      entry.controller.failProgress(message: 'Failed');
      entry.controller.updateProgress(const FluentBarProgressValue(0.3));
      await harness.settle(tester);
      entry.controller.failProgress(message: 'Twice');
      await harness.settle(tester);
      expect(failed, hasLength(2));
      await harness.cleanup(tester);
    });
  });

  testWidgets('the countdown tells the time on every tick, and a new rate applies to a shown bar', (WidgetTester tester) async {
    await harness.boot(tester);
    final FluentBarItem<void> item = FluentBar.info<void>('Bar', id: 'bar', duration: const Duration(seconds: 20));
    final FluentBarEntry<void> entry = item.copyWith(behavior: item.behavior.copyWith(timeoutUpdateInterval: FluentBarUpdateRate.ms(200))).show()!;
    await harness.settle(tester);
    final List<Duration> remaining = <Duration>[];
    final List<Duration> elapsed = <Duration>[];
    entry.controller.remainingDurationNotifier.addListener(() => remaining.add(entry.controller.remainingDurationNotifier.value));
    entry.controller.elapsedDurationNotifier.addListener(() => elapsed.add(entry.controller.elapsedDurationNotifier.value));

    Future<void> twoSeconds() async {
      remaining.clear();
      elapsed.clear();
      for (int i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await twoSeconds();
    await twoSeconds();
    expect(remaining, hasLength(10));
    expect(elapsed, hasLength(10));
    expect(remaining.first - remaining.last, const Duration(milliseconds: 1800));
    expect(elapsed.last - elapsed.first, const Duration(milliseconds: 1800));

    entry.controller.patchBehavior((FluentBarBehavior b) => b.copyWith(timeoutUpdateInterval: FluentBarUpdateRate.ms(500)));
    await twoSeconds();
    await twoSeconds();
    expect(remaining, hasLength(4));
    await harness.cleanup(tester);
  });

  testWidgets('a loading that does not hold the time is not the reason of a pause', (WidgetTester tester) async {
    await harness.boot(tester);
    final FluentBarEntry<void> entry = FluentBar.info<void>('Bar', id: 'bar', duration: const Duration(seconds: 20)).dismissOnTap(false).show()!;
    await harness.settle(tester);
    entry.controller.setLoading(isLoading: true, pauseTimeoutTimer: false);
    await harness.settle(tester);
    entry.controller.setLoading(isLoading: false);
    entry.controller.setLoading(isLoading: true, pauseTimeoutTimer: false);
    await tester.pump();
    final TestGesture touch = await holdBar(tester, 'bar');
    await tester.pump(const Duration(seconds: 1));
    final List<FluentBarPauseReason?> reasons = harness.analytics
        .where((FluentBarAnalyticsPayload p) => p.event == FluentBarAnalyticsEvent.paused)
        .map((FluentBarAnalyticsPayload p) => p.pauseReason)
        .toList();
    expect(reasons, <FluentBarPauseReason>[FluentBarPauseReason.touch]);
    await touch.up();
    await harness.cleanup(tester);
  });

  testWidgets('a forced bar is next whatever the queue strategy picks', (WidgetTester tester) async {
    await harness.boot(tester, config: slowExit.copyWith(queueStrategy: const _LastIsShownFirst()));
    final FluentBarEntry<void> front = FluentBar.info<void>('front', id: 'front').persistent().force()!;
    await harness.settle(tester);
    final FluentBarEntry<void> forced = FluentBar.info<void>('forced', id: 'forced').persistent().force()!;
    final FluentBarEntry<void> late = FluentBar.info<void>('late', id: 'late').persistent().show()!;
    await harness.settle(tester);
    expect(FluentBar.topActiveItem, same(front));
    front.close();
    await harness.settle(tester);
    await harness.settle(tester);
    expect(FluentBar.topActiveItem, same(forced));
    expect(FluentBar.topQueue, <FluentBarEntry<dynamic>>[late]);
    await harness.cleanup(tester);
  });

  testWidgets('a relocated bar is shown at once when its new region became free while it was leaving', (WidgetTester tester) async {
    await harness.boot(tester, config: slowExit.copyWith(enableMultiRegion: true));
    final FluentBarEntry<void> moved = FluentBar.info<void>('moved', id: 'moved').persistent().show()!;
    final FluentBarEntry<void> occupant = FluentBar.info<void>('occupant', id: 'occupant').at(FluentBarPosition.bottom).persistent().show()!;
    await harness.settle(tester);
    occupant.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    moved.controller.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom, relocationStrategy: FluentBarRelocationStrategy.queueNext));
    await harness.frames(tester, count: 60);
    expect(FluentBar.bottomActiveItem, same(moved));
    expect(FluentBar.topActiveItem, isNull);
    expect(find.text('moved'), findsOneWidget);
    await harness.cleanup(tester);
  });

  test('a copied type keeps what its base says', () {
    final FluentBarType copy = FluentBarType.info.copyWith(useSafeArea: false, duplicatePolicy: FluentBarDuplicatePolicy.ignore).copyWith(showIcon: false);
    expect(copy.useSafeArea, isFalse);
    expect(copy.duplicatePolicy, FluentBarDuplicatePolicy.ignore);
  });

  test('a proxy type asks its base for what it does not override', () {
    final FluentBarType copy = const _QuietType().copyWith(showIcon: false);
    expect(copy.useSafeArea, isFalse);
    expect(copy.duplicatePolicy, FluentBarDuplicatePolicy.ignore);
  });

  test('app themes are equal by their values and their type', () {
    FluentBarAppTheme make({Brightness? brightness = Brightness.dark, TextStyle? style, TargetPlatform? platform, String? label}) =>
        FluentBarAppTheme(brightness: brightness, textStyle: style, platform: platform, closeButtonLabel: label);
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
    for (final FluentBarAppTheme other in <FluentBarAppTheme>[
      make(brightness: Brightness.light),
      make(style: const TextStyle(fontSize: 1)),
      make(platform: TargetPlatform.iOS),
      make(label: 'Close'),
      _OwnAppTheme(brightness: make().brightness),
    ]) {
      expect(make(), isNot(other));
    }
  });

  test('a well-formed text is not copied', () {
    final String text = String.fromCharCodes(<int>[72, 0x1F600, 0xE000, 105]);
    expect(wellFormedText(text), same(text));
  });

  test('a pair of surrogates after an unpaired one is kept', () {
    final String text = String.fromCharCodes(<int>[0xDC00, 72, 0x1F600, 0xD800]);
    expect(wellFormedText(text), String.fromCharCodes(<int>[0xFFFD, 72, 0x1F600, 0xFFFD]));
  });

  for (final (CrossAxisAlignment alignment, int side) in <(CrossAxisAlignment, int)>[(CrossAxisAlignment.start, -1), (CrossAxisAlignment.center, -1), (CrossAxisAlignment.end, 1)]) {
    testWidgets('the close button beside an action under the text: ${alignment.name}', (WidgetTester tester) async {
      await harness.boot(tester, size: const Size(220, 800));
      FluentBar.info<void>(
        'A message that takes more than one line on a narrow screen',
        id: 'bar',
      ).persistent().withCloseButton().withTheme(FluentBarTheme.material.copyWith(closeButtonAlignment: (_, _, _) => alignment)).withAction('A long label of the action', onPressed: (_, _) {}).show();
      await harness.settle(tester);
      expect(tester.takeException(), isNull);
      final Rect message = tester.getRect(find.textContaining('A message'));
      final Rect action = tester.getRect(find.text('A long label of the action'));
      expect(action.top, greaterThan(message.bottom), reason: 'the action is under the text');
      final Rect content = message.expandToInclude(action);
      final double close = tester.getCenter(find.byType(FluentBarCloseButton)).dy;
      expect((close - content.center.dy).sign, side);
      await harness.cleanup(tester);
    });
  }

  for (final bool hasClose in <bool>[false, true]) {
    for (final double scale in <double>[1, 1.5]) {
      testWidgets('a long action leaves the text room on every narrow screen, close button: $hasClose, text scale: $scale', (WidgetTester tester) async {
        for (double width = 200; width <= 420; width += 12) {
          for (final FluentBarTheme theme in <FluentBarTheme>[FluentBarTheme.material, FluentBarTheme.windows]) {
            await harness.boot(tester, size: Size(width, 800), textScale: scale);
            final FluentBarItem<void> item = FluentBar.info<void>(
              'A message that takes more than one line',
              id: 'bar',
            ).persistent().withTheme(theme).withAction('A long label of the action', onPressed: (_, _) {});
            (hasClose ? item.withCloseButton() : item).show();
            await harness.settle(tester);
            expect(tester.takeException(), isNull, reason: 'width $width');
            expect(tester.getSize(find.textContaining('A message')).width, greaterThan(30), reason: 'width $width');
            expect(tester.getRect(find.byType(FluentBarActionButton<void>)).right, lessThanOrEqualTo(width), reason: 'width $width');
            await harness.cleanup(tester);
          }
        }
      });
    }
  }

  testWidgets('a very long action takes all the room but the minimum the text needs', (WidgetTester tester) async {
    await harness.boot(tester, size: const Size(260, 800));
    FluentBar.info<void>('A message', id: 'bar').persistent().withAction('A very long label of the action that wants the whole bar for itself', onPressed: (_, _) {}).show();
    await harness.settle(tester);

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('A message')).width, closeTo(48, 1));
    await harness.cleanup(tester);
  });

  testWidgets('a long action leaves room to the text and to the progress at the end', (WidgetTester tester) async {
    for (double width = 220; width <= 420; width += 20) {
      await harness.boot(tester, size: Size(width, 800));
      FluentBar.info<void>(
        'A message that takes more than one line',
        id: 'bar',
      ).persistent().withCircularProgress(value: 0.4, position: FluentBarProgressPosition.end).withAction('A long label of the action', onPressed: (_, _) {}).show();
      await harness.settle(tester);
      expect(tester.takeException(), isNull, reason: 'width $width');
      expect(tester.getSize(find.textContaining('A message')).width, greaterThan(30), reason: 'width $width');
      await harness.cleanup(tester);
    }
  });

  testWidgets('the countdown line spans the whole bar', (WidgetTester tester) async {
    await harness.boot(tester);
    FluentBar.info<void>('Bar', id: 'bar', duration: const Duration(seconds: 20)).withTimeoutBar().show();
    await harness.settle(tester);
    final Finder clip = find.descendant(of: findBar('bar'), matching: find.byType(ClipRRect)).first;
    final Rect line = tester.getRect(find.descendant(of: clip, matching: find.byType(AnimatedOpacity)).last);
    final Rect bar = tester.getRect(clip);
    expect(line.left, bar.left);
    expect(line.right, bar.right);
    await harness.cleanup(tester);
  });
}

class _QuietType extends FluentBarType {
  const _QuietType();

  @override
  String get name => 'quiet';

  @override
  bool? get useSafeArea => false;

  @override
  FluentBarDuplicatePolicy? get duplicatePolicy => FluentBarDuplicatePolicy.ignore;
}
