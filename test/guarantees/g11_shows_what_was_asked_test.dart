import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const FluentBarConfig _slow = FluentBarConfig(defaultTransitionDuration: Duration(milliseconds: 400), defaultReverseTransitionDuration: Duration(milliseconds: 400));

FluentBarItem<void> _bar(String message, {String? title, String id = 'x'}) {
  final FluentBarItem<void> item = FluentBar.info<void>(message, id: id).persistent();
  return title == null ? item : item.withTitle(title);
}

void _expectDrawn(WidgetTester tester, {String? title, String? message, List<String> absent = const <String>[]}) {
  if (message != null) expect(find.text(message), findsOneWidget, reason: 'message $message');
  if (title != null) expect(find.text(title), findsOneWidget, reason: 'title $title');
  for (final String text in absent) {
    expect(find.text(text), findsNothing, reason: 'old text $text came back');
  }
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G11: the screen shows what you asked for', () {
    group('texts', () {
      testWidgets('after a long sequence of updates the last values are drawn and no older one', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('m0', title: 't0').show()!;
        await harness.settle(tester);

        final List<String> old = <String>['m0', 't0'];
        for (int i = 1; i <= 25; i++) {
          entry.update(message: 'm$i', title: 't$i');
          await tester.pump(const Duration(milliseconds: 16));
          checkInvariants(tester, harness);
          await tester.pump(const Duration(milliseconds: 400));
          _expectDrawn(tester, message: 'm$i', title: 't$i', absent: old);
          old.addAll(<String>['m$i', 't$i']);
        }
        await harness.cleanup(tester);
      });

      testWidgets('several updates in one frame draw the last one', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first', title: 'T0').show()!;
        await harness.settle(tester);

        for (int i = 1; i <= 10; i++) {
          entry.update(message: 'm$i', title: 't$i');
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        checkInvariants(tester, harness);

        _expectDrawn(tester, message: 'm10', title: 't10', absent: <String>['first', 'T0', 'm1', 'm9', 't9']);
        await harness.cleanup(tester);
      });

      testWidgets('a removed title does not come back', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first', title: 'Title').show()!;
        await harness.settle(tester);

        entry.update(clearTitle: true, message: 'second');
        await tester.pump(const Duration(milliseconds: 500));
        entry.update(message: 'third');
        await tester.pump(const Duration(milliseconds: 500));
        checkInvariants(tester, harness);

        _expectDrawn(tester, message: 'third', absent: <String>['Title', 'first', 'second']);
        await harness.cleanup(tester);
      });

      testWidgets('updates during the entrance animation', (WidgetTester tester) async {
        await harness.boot(tester, config: _slow);
        final FluentBarEntry<void> entry = _bar('first', title: 'T0').show()!;
        await tester.pump();

        for (int i = 1; i <= 5; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          entry.update(message: 'm$i', title: 't$i');
          checkInvariants(tester, harness);
        }
        await tester.pump(const Duration(seconds: 1));
        checkInvariants(tester, harness);

        _expectDrawn(tester, message: 'm5', title: 't5', absent: <String>['first', 'T0', 'm1', 'm4', 't4']);
        await harness.cleanup(tester);
      });

      testWidgets('updates of a waiting bar are drawn when its turn comes', (WidgetTester tester) async {
        await harness.boot(tester);
        _bar('front', id: 'front').show();
        final FluentBarEntry<void> waiting = _bar('first', title: 'T0', id: 'waiting').show()!;
        await harness.settle(tester);

        for (int i = 1; i <= 5; i++) {
          waiting.update(message: 'm$i', title: 't$i');
        }
        FluentBar.close('front');
        await harness.advance(tester, const Duration(seconds: 1));
        await harness.settle(tester);
        checkInvariants(tester, harness);

        _expectDrawn(tester, message: 'm5', title: 't5', absent: <String>['first', 'T0', 'm4']);
        await harness.cleanup(tester);
      });

      testWidgets('a repeated show of a waiting bar is drawn when its turn comes', (WidgetTester tester) async {
        await harness.boot(tester);
        _bar('front', id: 'front').show();
        _bar('first', id: 'waiting').show();
        await harness.settle(tester);

        _bar('second', id: 'waiting').show();
        _bar('third', id: 'waiting').show();
        FluentBar.close('front');
        await harness.advance(tester, const Duration(seconds: 1));
        await harness.settle(tester);
        checkInvariants(tester, harness);

        _expectDrawn(tester, message: 'third', absent: <String>['first', 'second']);
        await harness.cleanup(tester);
      });

      testWidgets('updates while a finger holds the bar', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first').withDuration(const Duration(seconds: 30)).pauseOnTouch().dismissOnTap(false).show()!;
        await harness.settle(tester);

        final TestGesture gesture = await tester.startGesture(tester.getCenter(find.text('first')));
        await tester.pump(const Duration(seconds: 1));
        for (int i = 1; i <= 5; i++) {
          entry.update(message: 'm$i');
          await tester.pump(const Duration(milliseconds: 100));
          checkInvariants(tester, harness);
        }
        await gesture.up();
        await harness.settle(tester);
        await tester.pump(const Duration(milliseconds: 500));
        checkInvariants(tester, harness);

        _expectDrawn(tester, message: 'm5', absent: <String>['first', 'm1', 'm4']);
        await harness.cleanup(tester);
      });

      testWidgets('updates and repeated shows while the bar relocates', (WidgetTester tester) async {
        await harness.boot(tester, config: _slow);
        final FluentBarEntry<void> entry = _bar('first').show()!;
        await harness.settle(tester);

        entry.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
        for (int i = 1; i <= 4; i++) {
          await tester.pump(const Duration(milliseconds: 80));
          entry.update(message: 'm$i');
          checkInvariants(tester, harness);
        }
        _bar('shown again').atBottom().show();
        await tester.pump(const Duration(milliseconds: 80));
        entry.update(message: 'last');
        for (int i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          checkInvariants(tester, harness);
        }

        _expectDrawn(tester, message: 'last', absent: <String>['first', 'm1', 'm4', 'shown again']);
        expect(activeOf(BarRegion.bottom)?.item.id, 'x');
        await harness.cleanup(tester);
      });

      testWidgets('a repeated show and an update in either order draw the later one', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first').show()!;
        await harness.settle(tester);

        entry.update(message: 'A');
        _bar('B').show();
        await tester.pump(const Duration(milliseconds: 500));
        _expectDrawn(tester, message: 'B', absent: <String>['A', 'first']);

        _bar('C').show();
        entry.update(message: 'D');
        await tester.pump(const Duration(milliseconds: 500));
        checkInvariants(tester, harness);
        _expectDrawn(tester, message: 'D', absent: <String>['A', 'B', 'C', 'first']);
        await harness.cleanup(tester);
      });

      testWidgets('a type change keeps the drawn texts', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first', title: 'Title').show()!;
        await harness.settle(tester);

        entry.controller.updateContent(message: 'second', type: FluentBarType.error);
        await tester.pump(const Duration(milliseconds: 500));
        checkInvariants(tester, harness);

        _expectDrawn(tester, message: 'second', title: 'Title', absent: <String>['first']);
        await harness.cleanup(tester);
      });
    });

    group('icon', () {
      testWidgets('the last requested icon is drawn', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first').withIcon(const Icon(Icons.star)).show()!;
        await harness.settle(tester);
        expect(find.byIcon(Icons.star), findsOneWidget);

        entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(icon: const Icon(Icons.favorite)));
        entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(icon: const Icon(Icons.home)));
        await _wait(tester);
        checkInvariants(tester, harness);

        expect(find.byIcon(Icons.home), findsOneWidget);
        expect(find.byIcon(Icons.star), findsNothing);
        expect(find.byIcon(Icons.favorite), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('an icon set by a repeated show replaces the old one', (WidgetTester tester) async {
        await harness.boot(tester);
        _bar('first').withIcon(const Icon(Icons.star)).show();
        await harness.settle(tester);

        _bar('second').withIcon(const Icon(Icons.favorite)).show();
        await _wait(tester);
        checkInvariants(tester, harness);

        expect(find.byIcon(Icons.favorite), findsOneWidget);
        expect(find.byIcon(Icons.star), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('hiding and showing the icon again is followed', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first').withIcon(const Icon(Icons.star)).show()!;
        await harness.settle(tester);

        entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(showIcon: false));
        await _wait(tester);
        expect(find.byIcon(Icons.star), findsNothing);

        entry.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(showIcon: true));
        await _wait(tester);
        checkInvariants(tester, harness);

        expect(find.byIcon(Icons.star), findsOneWidget);
        await harness.cleanup(tester);
      });
    });

    group('progress text', () {
      FluentBarItem<void> progressBar() => _bar('Uploading').withLinearProgress(value: 0.1, showText: true, textEffect: FluentBarProgressTextEffect.none);

      testWidgets('the last requested value is drawn', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = progressBar().show()!;
        await harness.settle(tester);
        expect(find.text('10%'), findsOneWidget);

        for (final int percent in <int>[20, 35, 50, 80, 45]) {
          entry.updateValue(percent / 100);
          await tester.pump(const Duration(milliseconds: 16));
          checkInvariants(tester, harness);
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('$percent%'), findsOneWidget, reason: '$percent%');
        }
        expect(find.text('80%'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('several values in one frame draw the last', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = progressBar().show()!;
        await harness.settle(tester);

        entry.updateValue(0.3);
        entry.updateValue(0.6);
        entry.updateValue(0.4);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        checkInvariants(tester, harness);

        expect(find.text('40%'), findsOneWidget);
        expect(find.text('60%'), findsNothing);
        expect(find.text('30%'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('the fraction form follows the updates', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar(
          'Copying',
        ).withProgress(const FluentBarProgressState.fraction(1, 8)).withLinearProgress(state: const FluentBarProgressState.fraction(1, 8), showText: true).show()!;
        await harness.settle(tester);

        entry.updateFraction(5, 8);
        await tester.pump(const Duration(seconds: 1));
        entry.updateFraction(3, 8);
        await tester.pump(const Duration(seconds: 1));
        checkInvariants(tester, harness);

        expect(find.textContaining('3'), findsWidgets);
        expect(find.textContaining('5 /'), findsNothing);
        expect(find.textContaining('5/'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('a repeated show with progress continues the same bar and draws its value', (WidgetTester tester) async {
        await harness.boot(tester);
        progressBar().show();
        await harness.settle(tester);

        _bar('Uploading').withLinearProgress(value: 0.7, showText: true, textEffect: FluentBarProgressTextEffect.none).show();
        await tester.pump(const Duration(seconds: 1));
        checkInvariants(tester, harness);

        expect(find.text('70%'), findsOneWidget);
        expect(find.text('10%'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('completion draws the completed message and not the old one', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = progressBar().show()!;
        await harness.settle(tester);

        entry.updateValue(0.5);
        entry.completeProgress(message: 'Uploaded', type: FluentBarType.success);
        await tester.pump(const Duration(seconds: 1));
        checkInvariants(tester, harness);

        expect(find.text('Uploaded'), findsOneWidget);
        expect(find.text('Uploading'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('failure draws the failed message', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = progressBar().show()!;
        await harness.settle(tester);

        entry.failProgress(message: 'Upload failed');
        await tester.pump(const Duration(seconds: 1));
        checkInvariants(tester, harness);

        expect(find.text('Upload failed'), findsOneWidget);
        expect(find.text('Uploading'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('progress updates during the entrance animation draw the last value', (WidgetTester tester) async {
        await harness.boot(tester, config: _slow);
        final FluentBarEntry<void> entry = progressBar().show()!;
        await tester.pump();

        for (final int percent in <int>[20, 40, 60]) {
          await tester.pump(const Duration(milliseconds: 60));
          entry.updateValue(percent / 100);
        }
        await tester.pump(const Duration(seconds: 1));
        checkInvariants(tester, harness);

        expect(find.text('60%'), findsOneWidget);
        expect(find.text('10%'), findsNothing);
        await harness.cleanup(tester);
      });
    });

    group('button label', () {
      testWidgets('the last requested label is drawn', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first').withAction('Undo').show()!;
        await harness.settle(tester);
        expect(find.text('Undo'), findsOneWidget);

        entry.updateActions(const FluentBarActions<void>(label: 'Redo'));
        entry.updateActions(const FluentBarActions<void>(label: 'Retry'));
        await _wait(tester);
        checkInvariants(tester, harness);

        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Undo'), findsNothing);
        expect(find.text('Redo'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('a removed button does not come back', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('first').withAction('Undo').show()!;
        await harness.settle(tester);

        entry.removeAction();
        await _wait(tester);
        entry.update(message: 'second');
        await _wait(tester);
        checkInvariants(tester, harness);

        expect(find.text('Undo'), findsNothing);
        expect(find.text('second'), findsOneWidget);
        await harness.cleanup(tester);
      });

      testWidgets('a label updated during the entrance animation is drawn', (WidgetTester tester) async {
        await harness.boot(tester, config: _slow);
        final FluentBarEntry<void> entry = _bar('first').withAction('Undo').show()!;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        entry.updateActions(const FluentBarActions<void>(label: 'Redo'));
        await _wait(tester);
        checkInvariants(tester, harness);

        expect(find.text('Redo'), findsOneWidget);
        expect(find.text('Undo'), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('a failed progress with a retry button draws the label of the retry', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('Uploading').withLinearProgress(value: 0.3).show()!;
        await harness.settle(tester);

        entry.failProgress(message: 'Upload failed', retryLabel: 'Try again', onRetry: () {});
        await _wait(tester);
        checkInvariants(tester, harness);

        expect(find.text('Try again'), findsOneWidget);
        expect(find.text('Upload failed'), findsOneWidget);
        await harness.cleanup(tester);
      });
    });
  });
}

Future<void> _wait(WidgetTester tester) async {
  for (int i = 0; i < 3; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}
