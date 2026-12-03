import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeFluentBarController<T> extends Fake implements FluentBarInternalController<T> {
  bool isPaused = false;
  bool isResumed = false;
  bool isClosed = false;

  Duration? newDuration;
  bool? resetTimer;
  Duration? addedDuration;
  Duration? subtractedDuration;

  double? shakeIntensity;
  double? bounceScale;

  double? pulseScale;
  Duration? pulseDuration;

  double? heartbeatScale;
  Duration? heartbeatDuration;

  double? customEffectIntensity;
  Duration? customEffectDuration;

  FluentBarEffect? triggeredEffectType;
  double? triggeredEffectIntensity;
  Duration? triggeredEffectDuration;

  final List<(String, num?, Duration?, bool)> effects = <(String, num?, Duration?, bool)>[];

  FluentBarProgressState? updatedProgress;
  String? cancelFallbackMessage;
  bool? cancelDismiss;

  String? updatedTitle;
  String? updatedMessage;
  T? updatedPayload;

  FluentBarAction<T>? updatedActions;

  @override
  void pause() => isPaused = true;

  @override
  void resume() => isResumed = true;

  @override
  void close({FluentBarDismissReason reason = FluentBarDismissReason.manual}) => isClosed = true;

  @override
  void updateDuration(Duration? duration, {bool resetTimer = false}) {
    newDuration = duration;
    this.resetTimer = resetTimer;
  }

  @override
  void addDuration(Duration extraDuration) => addedDuration = extraDuration;

  @override
  void subtractDuration(Duration lessDuration) => subtractedDuration = lessDuration;

  @override
  void shake({double intensity = 8.0, Duration duration = const Duration(milliseconds: 400), bool repeat = false}) {
    shakeIntensity = intensity;
    effects.add(('shake', intensity, duration, repeat));
  }

  @override
  void bounce({double scale = 0.1, Duration duration = const Duration(milliseconds: 400), bool repeat = false}) {
    bounceScale = scale;
    effects.add(('bounce', scale, duration, repeat));
  }

  @override
  void pulse({double scale = 1.05, Duration duration = const Duration(milliseconds: 600), bool repeat = false}) {
    pulseScale = scale;
    pulseDuration = duration;
    effects.add(('pulse', scale, duration, repeat));
  }

  @override
  void heartbeat({double scale = 1.15, Duration duration = const Duration(milliseconds: 800), bool repeat = false}) {
    heartbeatScale = scale;
    heartbeatDuration = duration;
    effects.add(('heartbeat', scale, duration, repeat));
  }

  @override
  void customEffect({double intensity = 1.0, Duration duration = const Duration(milliseconds: 500), bool repeat = false}) {
    customEffectIntensity = intensity;
    customEffectDuration = duration;
    effects.add(('customEffect', intensity, duration, repeat));
  }

  @override
  void triggerEffect(FluentBarEffect type, {double? intensity, Duration? duration, bool repeat = false}) {
    triggeredEffectType = type;
    triggeredEffectIntensity = intensity;
    triggeredEffectDuration = duration;
    effects.add((type.name, intensity, duration, repeat));
  }

  @override
  void updateProgress(FluentBarProgressState newProgressState, {String? completedMessage, String? completedTitle, FluentBarType? completedType}) {
    updatedProgress = newProgressState;
  }

  @override
  void cancelProgress({String? message, String? title, FluentBarType? type, String? fallbackMessage, FluentBarType? fallbackType, bool dismiss = false}) {
    cancelFallbackMessage = message;
    cancelDismiss = dismiss;
  }

  @override
  void updateContent({String? title, String? message, T? payload, FluentBarType? type, bool clearTitle = false}) {
    updatedTitle = title;
    updatedMessage = message;
    updatedPayload = payload;
  }

  @override
  void updateAction(FluentBarAction<T>? actions) {
    updatedActions = actions;
  }
}

class TestableFluentBarEntry<T> extends FluentBarEntry<T> {
  final FakeFluentBarController<T> fakeController;

  TestableFluentBarEntry(FluentBarItem<T> item, this.fakeController) : super(item: item);

  @override
  FluentBarInternalController<T> get controller => fakeController;
}

void main() {
  group('FluentBarProgressStateLabel Extension Tests', () {
    test('format() returns correct strings for FluentBarProgressValue', () {
      const FluentBarProgressState state = FluentBarProgressState.value(0.75);

      expect(state.format(), '75%');

      expect(state.format(formatValue: (double v) => 'Progress: ${v * 100}'), 'Progress: 75.0');
    });

    test('format() returns correct strings for FluentBarProgressFraction', () {
      const FluentBarProgressState state = FluentBarProgressState.fraction(3, 5);

      expect(state.format(), '3 / 5');

      expect(state.format(formatFraction: (int c, int t) => '$c of $t'), '3 of 5');
    });

    test('format() returns correct strings for FluentBarProgressIndeterminate', () {
      const FluentBarProgressState state = FluentBarProgressState.indeterminate();

      expect(state.format(), '');

      expect(state.format(formatIndeterminate: () => 'Loading...'), 'Loading...');
    });
  });

  group('FluentBarItemActionsX Extension Tests', () {
    late FakeFluentBarController<void> fakeController;
    late TestableFluentBarEntry<void> entry;

    setUp(() {
      fakeController = FakeFluentBarController<void>();
      entry = TestableFluentBarEntry<void>(FluentBarItem<void>(message: 'Test', type: FluentBarType.info), fakeController);
    });

    test('pause and resume delegate to controller', () {
      entry.pause();
      expect(fakeController.isPaused, isTrue);

      entry.resume();
      expect(fakeController.isResumed, isTrue);
    });

    test('shake and bounce delegate with correct parameters', () {
      entry.shake(intensity: 12.0);
      expect(fakeController.shakeIntensity, 12.0);

      entry.bounce(scale: 0.5);
      expect(fakeController.bounceScale, 0.5);
    });

    test('pulse, heartbeat, customEffect and triggerEffect delegate with correct parameters', () {
      entry.pulse(scale: 1.1, duration: const Duration(milliseconds: 300));
      expect(fakeController.pulseScale, 1.1);
      expect(fakeController.pulseDuration, const Duration(milliseconds: 300));

      entry.heartbeat(scale: 1.2, duration: const Duration(milliseconds: 400));
      expect(fakeController.heartbeatScale, 1.2);
      expect(fakeController.heartbeatDuration, const Duration(milliseconds: 400));

      entry.customEffect(intensity: 1.5, duration: const Duration(milliseconds: 250));
      expect(fakeController.customEffectIntensity, 1.5);
      expect(fakeController.customEffectDuration, const Duration(milliseconds: 250));

      entry.triggerEffect(FluentBarEffect.shake, intensity: 5.0, duration: const Duration(milliseconds: 100));
      expect(fakeController.triggeredEffectType, FluentBarEffect.shake);
      expect(fakeController.triggeredEffectIntensity, 5.0);
      expect(fakeController.triggeredEffectDuration, const Duration(milliseconds: 100));
    });

    test('a shortcut called without arguments passes the defaults of the controller', () {
      entry
        ..shake()
        ..bounce()
        ..pulse()
        ..heartbeat()
        ..customEffect()
        ..triggerEffect(FluentBarEffect.pulse)
        ..updateDuration(const Duration(seconds: 3))
        ..cancelProgress();

      expect(fakeController.effects, <(String, num?, Duration?, bool)>[
        ('shake', 8.0, const Duration(milliseconds: 400), false),
        ('bounce', 0.1, const Duration(milliseconds: 400), false),
        ('pulse', 1.05, const Duration(milliseconds: 600), false),
        ('heartbeat', 1.15, const Duration(milliseconds: 800), false),
        ('customEffect', 1.0, const Duration(milliseconds: 500), false),
        ('pulse', null, null, false),
      ]);
      expect(fakeController.resetTimer, isFalse);
      expect(fakeController.cancelDismiss, isFalse);
    });

    test('updateDuration, addDuration and subtractDuration delegate to the controller', () {
      entry.updateDuration(const Duration(seconds: 4), resetTimer: true);
      expect(fakeController.newDuration, const Duration(seconds: 4));
      expect(fakeController.resetTimer, isTrue);

      entry.addDuration(const Duration(seconds: 5));
      expect(fakeController.addedDuration, const Duration(seconds: 5));

      entry.subtractDuration(const Duration(seconds: 2));
      expect(fakeController.subtractedDuration, const Duration(seconds: 2));
    });

    test('close delegates to controller', () {
      entry.close();
      expect(fakeController.isClosed, isTrue);
    });

    test('updateProgress, updateFraction, updateValue delegate correctly', () {
      entry.updateValue(0.4);
      expect(fakeController.updatedProgress, isA<FluentBarProgressValue>());
      expect((fakeController.updatedProgress as FluentBarProgressValue).value, 0.4);

      entry.updateFraction(2, 4);
      expect(fakeController.updatedProgress, isA<FluentBarProgressFraction>());
      expect((fakeController.updatedProgress as FluentBarProgressFraction).current, 2);
      expect((fakeController.updatedProgress as FluentBarProgressFraction).total, 4);
    });

    test('cancelProgress delegates correctly', () {
      entry.cancelProgress(message: 'Canceled');
      expect(fakeController.cancelFallbackMessage, 'Canceled');
    });

    test('update (content) delegates correctly', () {
      entry.update(title: 'New Title', message: 'New Message');
      expect(fakeController.updatedTitle, 'New Title');
      expect(fakeController.updatedMessage, 'New Message');
    });

    test('updateAction delegates correctly', () {
      const FluentBarAction<void> actions = FluentBarAction<void>();
      entry.updateAction(actions);
      expect(fakeController.updatedActions, actions);
    });
  });

  group('show and force', () {
    Future<FluentBarEntry<void>> boot(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: <NavigatorObserver>[FluentBarObserver.instance],
          home: const Scaffold(body: SizedBox()),
        ),
      );
      final FluentBarEntry<void> front = FluentBar.info<void>('front').persistent().show()!;
      await tester.pumpAndSettle();
      return front;
    }

    testWidgets('a shown draft waits for the bar on screen, a forced one replaces it', (WidgetTester tester) async {
      final FluentBarEntry<void> front = await boot(tester);

      final FluentBarEntry<void> waiting = FluentBar.info<void>('waiting').persistent().show()!;
      await tester.pumpAndSettle();
      expect(find.text('waiting'), findsNothing);
      expect(FluentBar.topQueue, <FluentBarEntry<dynamic>>[waiting]);

      final FluentBarEntry<void> forced = FluentBar.info<void>('forced').persistent().force()!;
      await tester.pumpAndSettle();
      expect(find.text('forced'), findsOneWidget);
      expect(find.text('front'), findsNothing);
      expect(FluentBar.topActiveItem, same(forced));
      expect(front.controller.stateNotifier.value.isDismissed, isTrue);
      expect(FluentBar.topQueue, <FluentBarEntry<dynamic>>[waiting]);

      await FluentBar.closeAll(skipAnimation: true);
      await tester.pumpAndSettle();
    });

    testWidgets('a waiting entry is brought forward with force', (WidgetTester tester) async {
      final FluentBarEntry<void> front = await boot(tester);
      final FluentBarEntry<void> waiting = FluentBar.info<void>('waiting').persistent().show()!;
      await tester.pumpAndSettle();

      expect(waiting.force(), same(waiting));
      await tester.pumpAndSettle();
      expect(FluentBar.topActiveItem, same(waiting));
      expect(FluentBar.topQueue, isEmpty);
      expect(front.controller.stateNotifier.value.isDismissed, isTrue);

      await FluentBar.closeAll(skipAnimation: true);
      await tester.pumpAndSettle();
    });
  });
}
