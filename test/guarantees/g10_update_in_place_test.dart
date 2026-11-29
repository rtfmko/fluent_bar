import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

class _Probe extends StatefulWidget {
  const _Probe({required this.entry});

  final FluentBarEntry<void> entry;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with SingleTickerProviderStateMixin {
  static int created = 0;
  static int disposed = 0;

  int counter = 0;
  late final AnimationController animation;
  final TextEditingController text = TextEditingController();

  void setCounter(int value) => setState(() => counter = value);

  @override
  void initState() {
    super.initState();
    created++;
    animation = AnimationController(vsync: this, duration: const Duration(seconds: 100))..forward();
  }

  @override
  void dispose() {
    disposed++;
    animation.dispose();
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: SizedBox(
      width: 300,
      height: 60,
      child: Row(
        children: <Widget>[
          Text('${widget.entry.item.title ?? ''}|${widget.entry.item.message}|$counter'),
          Expanded(child: TextField(controller: text)),
        ],
      ),
    ),
  );
}

class _Rig {
  _Rig(this.entry, this.state, this.rect, this.animationValue);

  final FluentBarEntry<void> entry;
  final _ProbeState state;
  final Rect rect;
  double animationValue;
}

FluentBarItem<void> _item({String message = 'first', bool progress = false}) {
  final FluentBarItem<void> item = FluentBar.info<void>(message, id: 'x').persistent().withContent((BuildContext context, FluentBarEntry<void> entry) => _Probe(entry: entry));
  return progress ? item.withLinearProgress(value: 0.1) : item;
}

Future<_Rig> _start(WidgetTester tester, FluentHarness harness, {bool progress = false}) async {
  _ProbeState.created = 0;
  _ProbeState.disposed = 0;
  await harness.boot(
    tester,
    config: const FluentBarConfig(defaultTransitionDuration: Duration(milliseconds: 400), defaultReverseTransitionDuration: Duration(milliseconds: 400)),
  );
  final FluentBarEntry<void> entry = _item(progress: progress).show()!;
  await harness.settle(tester);
  await tester.pump(const Duration(milliseconds: 500));
  final _ProbeState state = tester.state<_ProbeState>(find.byType(_Probe));
  state.setCounter(5);
  state.text.text = 'hello';
  await tester.pump(const Duration(seconds: 1));
  checkInvariants(tester, harness);
  return _Rig(entry, state, tester.getRect(find.byType(_Probe)), state.animation.value);
}

Future<void> _expectInPlace(WidgetTester tester, FluentHarness harness, _Rig rig) async {
  for (int i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 40));
    checkInvariants(tester, harness);

    expect(_ProbeState.created, 1, reason: 'the widget state was created again');
    expect(_ProbeState.disposed, 0, reason: 'the widget state was disposed');
    expect(identical(tester.state<_ProbeState>(find.byType(_Probe)), rig.state), isTrue);
    expect(rig.state.counter, 5);
    expect(rig.state.text.text, 'hello');
    expect(rig.state.animation.value, greaterThanOrEqualTo(rig.animationValue));
    expect(rig.state.animation.isAnimating, isTrue);
    rig.animationValue = rig.state.animation.value;

    expect(rig.entry.controller.stateNotifier.value, FluentBarLifecycleState.visible, reason: 'the bar went back to its entrance');
    expect(tester.getRect(find.byType(_Probe)).top, rig.rect.top, reason: 'the bar moved: a new entrance animation');
    for (final FadeTransition fade in tester.widgetList<FadeTransition>(find.ancestor(of: find.byType(_Probe), matching: find.byType(FadeTransition)))) {
      expect(fade.opacity.value, 1.0, reason: 'the bar fades in again');
    }
  }
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G10: a visible bar is updated in place', () {
    testWidgets('update of the message', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.update(message: 'second');
      await _expectInPlace(tester, harness, rig);

      expect(find.textContaining('second'), findsOneWidget);
      await harness.cleanup(tester);
    });

    testWidgets('update of the title and its removal', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.update(title: 'Title');
      await _expectInPlace(tester, harness, rig);
      rig.entry.update(clearTitle: true);
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('updateContent with a new type', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.controller.updateContent(message: 'failed', type: FluentBarType.error);
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('patchAppearance', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(backgroundColor: Colors.teal));
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('patchBehavior', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.patchBehavior((FluentBarBehavior b) => b.copyWith(dismissOnTap: true, priority: FluentBarPriority.high));
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('showing the same id again', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      final FluentBarEntry<void>? again = _item(message: 'second').show();
      expect(again, same(rig.entry));
      await _expectInPlace(tester, harness, rig);

      expect(find.textContaining('second'), findsOneWidget);
      await harness.cleanup(tester);
    });

    testWidgets('showing the same id again with updateAndResetTimer', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      _item(message: 'second').withDuplicatePolicy(FluentBarDuplicatePolicy.updateAndResetTimer).show();
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('progress updates', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness, progress: true);

      for (final double value in <double>[0.2, 0.5, 0.9]) {
        rig.entry.updateValue(value);
        await _expectInPlace(tester, harness, rig);
      }
      rig.entry.updateFraction(3, 4);
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('progress completion', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness, progress: true);

      rig.entry.completeProgress(message: 'done', type: FluentBarType.success);
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('progress completion through the value reaching 1', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness, progress: true);

      rig.entry.updateValue(1.0, completedMessage: 'done', completedType: FluentBarType.success);
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('progress failure', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness, progress: true);

      rig.entry.failProgress(message: 'failed');
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('progress failure with a retry button', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness, progress: true);

      rig.entry.failProgress(message: 'failed', retryLabel: 'Retry', onRetry: () {});
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('progress cancellation', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness, progress: true);

      rig.entry.cancelProgress(fallbackMessage: 'canceled');
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('a change of the theme mode of the bar', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(themeMode: FluentBarThemeMode.dark));
      await _expectInPlace(tester, harness, rig);
      rig.entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(themeMode: FluentBarThemeMode.light));
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('a change of the theme mode of the app', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      await tester.pumpWidget(harness.app(themeMode: ThemeMode.dark, darkTheme: ThemeData.dark(), config: FluentBar.currentConfig));
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('a change of the gestures', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.patchBehavior((FluentBarBehavior b) => b.copyWith(isSwipeEnabled: false));
      await _expectInPlace(tester, harness, rig);
      rig.entry.patchBehavior((FluentBarBehavior b) => b.copyWith(isSwipeEnabled: true, dismissOnTap: true, pauseOnTouch: true));
      await _expectInPlace(tester, harness, rig);
      rig.entry.patchBehavior((FluentBarBehavior b) => b.copyWith(dismissDirection: DismissDirection.horizontal));
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('the close button switched on and off', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(showCloseButton: true));
      await _expectInPlace(tester, harness, rig);
      rig.entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(showCloseButton: false));
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('a change of the semantics mode', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final _Rig rig = await _start(tester, harness);

      for (final FluentBarSemantics mode in <FluentBarSemantics>[FluentBarSemantics.quiet, FluentBarSemantics.hidden, FluentBarSemantics.announce]) {
        rig.entry.patchBehavior((FluentBarBehavior b) => b.copyWith(semantics: mode));
        await _expectInPlace(tester, harness, rig);
      }

      handle.dispose();
      await harness.cleanup(tester);
    });

    testWidgets('an action button added and removed', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.updateActions(const FluentBarActions<void>(label: 'Undo'));
      await _expectInPlace(tester, harness, rig);
      rig.entry.removeAction();
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('a change of the duration and of the persistence', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.updateDuration(const Duration(seconds: 60), resetTimer: true);
      await _expectInPlace(tester, harness, rig);
      rig.entry.addDuration(const Duration(seconds: 5));
      await _expectInPlace(tester, harness, rig);
      rig.entry.makePersistent();
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('a change of the global config', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      FluentBar.patchConfig((FluentBarConfig c) => c.copyWith(defaultShowIcons: false, defaultShowCloseButton: true));
      await _expectInPlace(tester, harness, rig);

      await harness.cleanup(tester);
    });

    testWidgets('an effect played on the bar', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness);

      rig.entry.pulse();
      await tester.pump(const Duration(milliseconds: 700));
      expect(identical(tester.state<_ProbeState>(find.byType(_Probe)), rig.state), isTrue);
      expect(_ProbeState.created, 1);

      await harness.cleanup(tester);
    });

    testWidgets('a long mixed sequence of updates keeps the very same state', (WidgetTester tester) async {
      final _Rig rig = await _start(tester, harness, progress: true);

      for (int i = 0; i < 12; i++) {
        rig.entry.update(message: 'm$i', title: i.isEven ? 't$i' : null);
        rig.entry.updateValue((i + 1) / 20);
        if (i % 3 == 0) rig.entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(backgroundColor: Colors.primaries[i % Colors.primaries.length]));
        if (i % 4 == 0) _item(message: 'again $i', progress: true).show();
        if (i % 5 == 0) rig.entry.patchBehavior((FluentBarBehavior b) => b.copyWith(dismissOnTap: i.isEven));
        await _expectInPlace(tester, harness, rig);
      }

      await harness.cleanup(tester);
    });
  });
}
