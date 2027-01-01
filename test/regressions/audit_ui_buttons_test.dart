import 'dart:math' as math;

import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const Map<String, FluentBarTheme> _themes = <String, FluentBarTheme>{
  'material': FluentBarTheme.material,
  'cupertino': FluentBarTheme.cupertino,
  'liquid glass': FluentBarTheme.liquidGlass,
  'windows': FluentBarTheme.windows,
  'minimal': FluentBarTheme.minimal,
  'modern': FluentBarTheme.modern,
};

Future<void> _showAndSettle(WidgetTester tester, FluentHarness harness, FluentBarItem<void> item) async {
  expect(item.show(), isNotNull);
  await harness.settle(tester);
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('audit ui regressions, buttons and glass', () {
    group('U2: tap targets', () {
      for (final MapEntry<String, FluentBarTheme> theme in _themes.entries) {
        testWidgets('the close button of the ${theme.key} theme meets the tap target guidelines', (WidgetTester tester) async {
          final SemanticsHandle semantics = tester.ensureSemantics();
          await harness.boot(tester);
          await _showAndSettle(tester, harness, FluentBar.info<void>('Message', id: 'a').withTheme(theme.value).withCloseButton().persistent());

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          semantics.dispose();
        });

        testWidgets('a tap just outside the drawn close button of the ${theme.key} theme still closes the bar', (WidgetTester tester) async {
          await harness.boot(tester);
          await _showAndSettle(tester, harness, FluentBar.info<void>('Message', id: 'a').withTheme(theme.value).withCloseButton().persistent());

          final Rect button = tester.getRect(find.byType(FluentBarCloseButton));
          await tester.tapAt(Offset(button.center.dx, button.center.dy + 22));
          await harness.settle(tester);

          expect(FluentBar.find('a'), isNull);
        });

        testWidgets('a tap just outside the drawn action button of the ${theme.key} theme still runs the action', (WidgetTester tester) async {
          int pressed = 0;
          await harness.boot(tester);
          await _showAndSettle(
            tester,
            harness,
            FluentBar.info<void>(
              'Message',
              id: 'a',
            ).withTheme(theme.value).withAction('Go', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) => pressed++).persistent(),
          );

          final Rect button = tester.getRect(find.byType(FluentBarActionButton<void>));
          final double outside = math.max(button.height, 48) / 2 - 1;
          await tester.tapAt(Offset(button.center.dx, button.center.dy + outside));
          await tester.pump();

          expect(pressed, 1);
        });

        testWidgets('the action button of the ${theme.key} theme meets the tap target guidelines', (WidgetTester tester) async {
          final SemanticsHandle semantics = tester.ensureSemantics();
          await harness.boot(tester);
          await _showAndSettle(tester, harness, FluentBar.info<void>('Message', id: 'a').withTheme(theme.value).withAction('Undo it', closeOnAction: false).persistent());

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          semantics.dispose();
        });
      }

      testWidgets('a tap next to the action or the close button goes to the nearer one', (WidgetTester tester) async {
        int pressed = 0;
        await harness.boot(tester);
        await _showAndSettle(
          tester,
          harness,
          FluentBar.info<void>(
            'Message',
            id: 'a',
          ).withCloseButton().withAction('Undo', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) => pressed++).dismissOnTap(false).persistent(),
        );
        final Rect action = tester.getRect(find.byType(FluentBarActionButton<void>));
        final Rect close = tester.getRect(find.byType(FluentBarCloseButton));

        await tester.tapAt(Offset(action.center.dx, action.bottom + 3));
        await harness.settle(tester);
        expect(pressed, 1);
        expect(FluentBar.find('a'), isNotNull);

        await tester.tapAt(Offset(close.left - 1, close.center.dy));
        await harness.settle(tester);
        expect(pressed, 1);
        expect(FluentBar.find('a'), isNull);
      });

      testWidgets('a tap on the message is not taken by a button', (WidgetTester tester) async {
        int pressed = 0;
        await harness.boot(tester);
        await _showAndSettle(
          tester,
          harness,
          FluentBar.info<void>(
            'Message',
            id: 'a',
          ).withCloseButton().withAction('Undo', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) => pressed++).dismissOnTap(false).persistent(),
        );

        await tester.tap(find.text('Message'));
        await harness.settle(tester);

        expect(pressed, 0);
        expect(FluentBar.find('a'), isNotNull);
      });

      testWidgets('a removed action does not run from a tap next to it while it fades out', (WidgetTester tester) async {
        int pressed = 0;
        await harness.boot(tester);
        final FluentBarEntry<void> entry = FluentBar.info<void>(
          'Message',
          id: 'a',
        ).withCloseButton().withAction('Undo', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) => pressed++).dismissOnTap(false).persistent().show()!;
        await harness.settle(tester);
        final Rect action = tester.getRect(find.byType(FluentBarActionButton<void>));

        entry.controller.removeAction();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(FluentBarActionButton<void>), findsOneWidget);
        await tester.tapAt(Offset(action.center.dx, action.bottom + 3));
        await harness.settle(tester);

        expect(pressed, 0);
      });
    });

    testWidgets('U1: the action button is its own node and does not turn the bar into a button', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await harness.boot(tester);
      FluentBar.info<void>('Saved', id: 'a').withAction('Undo', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) {}).dismissOnTap(false).persistent().show();
      await harness.settle(tester);

      expect(tester.getSemantics(find.text('Undo')).label, 'Undo');
      expect(tester.getSemantics(find.text('Saved')).label, isNot(contains('Undo')));
      semantics.dispose();
    });

    testWidgets('U4: a liquid glass theme with another border radius clips with that radius', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarTheme theme = FluentBarTheme.liquidGlass.copyWith(borderRadius: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => BorderRadius.circular(8));
      FluentBar.info<void>('Message', id: 'a').withTheme(theme).persistent().show();
      await harness.settle(tester);

      final ClipRRect clip = tester.widget<ClipRRect>(find.descendant(of: findBar('a'), matching: find.byType(ClipRRect)).first);

      expect(clip.borderRadius, BorderRadius.circular(8));
    });

    for (final double? radius in <double?>[null, 8]) {
      testWidgets('U4: the shadow of a liquid glass bar is rounded like the bar with ${radius == null ? 'the radius of the theme' : 'another radius'}', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarTheme theme = radius == null
            ? FluentBarTheme.liquidGlass
            : FluentBarTheme.liquidGlass.copyWith(borderRadius: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => BorderRadius.circular(radius));
        await _showAndSettle(tester, harness, FluentBar.info<void>('Message', id: 'a').withTheme(theme).persistent());

        final BoxDecoration shadow = tester
            .widgetList<DecoratedBox>(find.descendant(of: findBar('a'), matching: find.byType(DecoratedBox)))
            .map((DecoratedBox box) => box.decoration)
            .whereType<BoxDecoration>()
            .firstWhere((BoxDecoration decoration) => decoration.boxShadow?.isNotEmpty ?? false);

        expect(shadow.borderRadius, BorderRadius.circular(radius ?? 22));
      });
    }

    for (final FluentBarRelocationStrategy strategy in FluentBarRelocationStrategy.values) {
      testWidgets('U15: a bar with an action moves to a busy region with ${strategy.name} without mounting its content twice', (WidgetTester tester) async {
        await harness.boot(tester);
        FluentBar.info<void>('Bottom', id: 'b').atBottom().persistent().show();
        final FluentBarEntry<void> entry = FluentBar.info<void>('Message', id: 'a').atTop().withRelocationStrategy(strategy).withAction('Go', closeOnAction: false).persistent().show()!;
        await harness.settle(tester);

        entry.controller.patchBehavior((FluentBarBehavior behavior) => behavior.copyWith(position: FluentBarPosition.bottom));
        for (int i = 0; i < 40; i++) {
          if (i == 20) FluentBar.close('b');
          await tester.pump(const Duration(milliseconds: 25));
          expect(tester.takeException(), isNull);
          expect(find.text('Go').evaluate().length, lessThanOrEqualTo(1));
        }
        await harness.settle(tester);
        expect(find.text('Go'), findsOneWidget);
      });
    }

    testWidgets('U15: two copies of the content of one bar can be mounted together', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('Message', id: 'a').withAction('Go', onPressed: (FluentBarController<void> controller, void payload) {}).persistent().show()!;
      await harness.settle(tester);

      await tester.pumpWidget(
        harness.app(
          home: Scaffold(
            body: DefaultFluentBarWidget<void>(entry: entry, config: FluentBar.currentConfig),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
