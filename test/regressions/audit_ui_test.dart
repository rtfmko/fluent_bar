import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

class _Boom extends StatelessWidget {
  const _Boom();

  @override
  Widget build(BuildContext context) => throw StateError('boom');
}

Future<void> _showAndSettle(WidgetTester tester, FluentHarness harness, FluentBarItem<void> item) async {
  expect(item.show(), isNotNull);
  await harness.settle(tester);
}

void _visit(SemanticsNode node, void Function(SemanticsNode node) callback) {
  callback(node);
  node.visitChildren((SemanticsNode child) {
    _visit(child, callback);
    return true;
  });
}

List<SemanticsNode> _allNodes(WidgetTester tester) {
  final List<SemanticsNode> nodes = <SemanticsNode>[];
  _visit(tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!, nodes.add);
  return nodes;
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('audit ui regressions', () {
    group('U5: widgets of the user in the default content', () {
      testWidgets('a progress builder that returns a widget that throws is replaced by the default indicator', (WidgetTester tester) async {
        await harness.boot(tester);
        await _showAndSettle(
          tester,
          harness,
          FluentBar.info<void>('Message', id: 'a')
              .withLinearProgress(value: 0.3)
              .persistent()
              .copyWith(
                appearance: FluentBarAppearance<void>(
                  progressTheme: FluentBarProgressTheme(progressBuilder: (BuildContext context, ValueListenable<FluentBarProgressState?> notifier) => const _Boom()),
                ),
              ),
        );
        await harness.advance(tester, const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull);
        harness.expectReportedOnce(type: FluentBarErrorType.customProgressBuilder);
        expect(find.byType(FluentBarLineIndicator), findsOneWidget);
      });

      testWidgets('a success icon of the progress theme that throws is replaced by the default check', (WidgetTester tester) async {
        await harness.boot(tester);
        await _showAndSettle(
          tester,
          harness,
          FluentBar.info<void>('Message', id: 'a')
              .withCircularProgress(value: 1)
              .persistent()
              .copyWith(
                appearance: const FluentBarAppearance<void>(progressTheme: FluentBarProgressTheme(successIcon: _Boom())),
              ),
        );
        await harness.advance(tester, const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);
        harness.expectReportedOnce(type: FluentBarErrorType.customBuilderAppearance);
        expect(find.byIcon(FluentBarIcons.check), findsOneWidget);
      });

      testWidgets('an icon of the bar that throws and takes the place of the finished ring is replaced by the default icon', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = FluentBar.info<void>(
          'Message',
          id: 'a',
        ).withIcon(const _Boom()).withCircularProgress(value: 0.5, successIconDuration: const Duration(milliseconds: 100)).persistent().show()!;
        await harness.settle(tester);
        entry.controller.updateProgress(const FluentBarProgressState.value(1));
        await harness.advance(tester, const Duration(milliseconds: 600));

        expect(tester.takeException(), isNull);
        expect(harness.reports, isNotEmpty);
        expect(find.byType(_Boom), findsNothing);
      });

      testWidgets('a close icon that throws is replaced by the default cross', (WidgetTester tester) async {
        await harness.boot(tester);
        await _showAndSettle(tester, harness, FluentBar.info<void>('Message', id: 'a').withCloseButton(icon: const _Boom()).persistent());
        await harness.advance(tester, const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull);
        harness.expectReportedOnce(type: FluentBarErrorType.customBuilderAppearance);
        expect(find.byIcon(FluentBarIcons.close), findsOneWidget);
      });

      testWidgets('a loading widget of the action that throws is replaced by the default loader', (WidgetTester tester) async {
        final Completer<void> done = Completer<void>();
        await harness.boot(tester);
        await _showAndSettle(
          tester,
          harness,
          FluentBar.info<void>('Message', id: 'a').persistent().copyWith(
            action: FluentBarAction<void>(label: 'Go', closeOnAction: false, loadingWidget: const _Boom(), onPressed: (FluentBarController<void> controller, void payload) => done.future),
          ),
        );
        await tester.tap(find.text('Go'));
        await harness.advance(tester, const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);
        harness.expectReportedOnce(type: FluentBarErrorType.customButtonBuilder);
        expect(find.byType(FluentBarRingIndicator), findsOneWidget);
        done.complete();
        await harness.advance(tester, const Duration(milliseconds: 400));
      });
    });

    group('U6: copyWith and defaults that follow the title', () {
      testWidgets('the icon color of a theme follows a title style given in copyWith', (WidgetTester tester) async {
        await harness.boot(tester);
        final BuildContext context = tester.element(find.byType(Scaffold));
        final FluentBarTheme theme = FluentBarTheme.windows.copyWith(titleStyle: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => const TextStyle(color: Colors.red));

        expect(theme.iconColor(context, FluentBarType.info, themeMode: FluentBarThemeMode.light), Colors.red);
      });

      testWidgets('the action loader color of a theme follows a title style given in copyWith', (WidgetTester tester) async {
        await harness.boot(tester);
        final BuildContext context = tester.element(find.byType(Scaffold));
        final FluentBarTheme theme = FluentBarTheme.windows.copyWith(titleStyle: (BuildContext context, FluentBarType type, FluentBarThemeMode? mode) => const TextStyle(color: Colors.red));

        expect(theme.actionLoaderColor(context, FluentBarType.info, themeMode: FluentBarThemeMode.light), Colors.red);
      });
    });

    group('U7: progress label semantics', () {
      testWidgets('a rolling percent is announced once and never one character at a time', (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await harness.boot(tester);
        await _showAndSettle(tester, harness, FluentBar.info<void>('Message', id: 'a').withCircularProgress(value: 0.42, showText: true, textEffect: FluentBarProgressTextEffect.roll).persistent());
        await harness.advance(tester, const Duration(milliseconds: 600));

        final List<SemanticsNode> nodes = _allNodes(tester);
        final List<String> texts = <String>[
          for (final SemanticsNode node in nodes) ...<String>[node.label, node.value],
        ];
        expect(texts.where((String t) => RegExp(r'(^|\n)[\d%](\n|$)').hasMatch(t)), isEmpty, reason: 'single characters: $texts');
        expect(nodes.where((SemanticsNode n) => n.label.contains('42') || n.value.contains('42')), hasLength(1), reason: texts.join(' | '));
        semantics.dispose();
      });
    });

    group('U8: a progress builder that fails', () {
      testWidgets('a ring with a text in the icon slot is enlarged when the progress builder throws', (WidgetTester tester) async {
        await harness.boot(tester);
        await _showAndSettle(
          tester,
          harness,
          FluentBar.info<void>('Message', id: 'a')
              .withCircularProgress(value: 0.4, showText: true)
              .persistent()
              .copyWith(
                appearance: FluentBarAppearance<void>(
                  progressTheme: FluentBarProgressTheme(
                    style: FluentBarProgressStyle.circular,
                    position: FluentBarProgressPosition.replaceIcon,
                    showText: true,
                    progressBuilder: (BuildContext context, ValueListenable<FluentBarProgressState?> notifier) => throw StateError('boom'),
                  ),
                ),
              ),
        );
        await harness.advance(tester, const Duration(milliseconds: 100));

        final Size slot = tester.getSize(find.ancestor(of: find.byType(FluentBarTaskProgressWidget), matching: find.byType(SizedBox)).first);
        expect(find.byType(FluentBarTaskProgressWidget), findsOneWidget);
        expect(slot.width, greaterThanOrEqualTo(30));
      });
    });

    group('U9: countdown line when the bar becomes persistent', () {
      testWidgets('the line fades out instead of vanishing at once', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = FluentBar.info<void>('Message', id: 'a', duration: const Duration(seconds: 10)).withTimeoutBar().show()!;
        await harness.settle(tester);
        expect(find.byType(FluentBarLineIndicator), findsOneWidget);

        entry.controller.makePersistent();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(FluentBarLineIndicator), findsOneWidget);
      });
    });

    group('U10: bytes at the edge of a unit', () {
      test('1048575 bytes read as 1 MB', () {
        expect(FluentBarProgressBytes.formatBytes(1048575), '1 MB');
      });

      test('a state of 1048575 of 1048575 bytes reads as 1 / 1 MB', () {
        expect(const FluentBarProgressBytes(1048575, 1048575).text, '1 / 1 MB');
      });
    });

    group('U11: alignment of the progress indicator', () {
      testWidgets('a ring at the start anchors to the right edge in a right-to-left app', (WidgetTester tester) async {
        await harness.boot(tester, textDirection: TextDirection.rtl);
        await _showAndSettle(tester, harness, FluentBar.info<void>('Message', id: 'a').withCircularProgress(value: 0.4, position: FluentBarProgressPosition.start).persistent());

        final AnimatedSize size = tester.widget<AnimatedSize>(find.descendant(of: find.byType(FluentBarTaskProgressWidget), matching: find.byType(AnimatedSize)).first);

        expect(size.alignment.resolve(TextDirection.rtl), Alignment.centerRight);
      });
    });
  });
}
