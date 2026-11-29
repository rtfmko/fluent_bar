@Tags(<String>['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'golden_support.dart';

const String longMessage =
    'The synchronisation of your shared workspace did not finish because the connection was interrupted twice while the large attachments were uploading, '
    'so the remaining files will be sent again the next time the application is opened on this device.';

String g3(String reason) => 'G3: $reason';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('Layout', () {
    testWidgets('a narrow screen fits a close button, an action and a long text', (WidgetTester tester) async {
      final FluentBarItem<void> item = typed(FluentBarType.warning, longMessage, title: 'Sync interrupted').withCloseButton().withAction('Retry');
      await showGolden<void>(tester, harness, item, size: narrowSize);
      await expectGolden(tester, 'layout/narrow_close_action_long_text');
      harness.expectNoReports();
      await harness.cleanup(tester);
    });

    testWidgets('a right-to-left bar mirrors its icon, text, action and close button', (WidgetTester tester) async {
      final FluentBarItem<void> item = typed(FluentBarType.success, 'Your changes were saved to the cloud', title: 'Saved').withCloseButton().withAction('Undo');
      await showGolden<void>(tester, harness, item, textDirection: TextDirection.rtl);
      await expectGolden(tester, 'layout/rtl');
      harness.expectNoReports();
      await harness.cleanup(tester);
    });

    testWidgets('a right-to-left progress bar mirrors its indicator', (WidgetTester tester) async {
      final FluentBarItem<void> item = typed(FluentBarType.info, 'Uploading the quarterly report', title: 'Upload').withLinearProgress(value: 0.4, position: FluentBarProgressPosition.bottom);
      await showGolden<void>(tester, harness, item, textDirection: TextDirection.rtl);
      await harness.advance(tester, const Duration(seconds: 1));
      await expectGolden(tester, 'layout/rtl_progress');
      harness.expectNoReports();
      await harness.cleanup(tester);
    });

    testWidgets('a text scale of 2.0 keeps the title, message and action readable', (WidgetTester tester) async {
      final FluentBarItem<void> item = typed(FluentBarType.info, 'Your changes were saved to the cloud', title: 'Saved').withCloseButton().withAction('Undo');
      await showGolden<void>(tester, harness, item, size: narrowSize, textScale: 2.0);
      await expectGolden(tester, 'layout/text_scale_2');
      harness.expectNoReports();
      await harness.cleanup(tester);
    });

    testWidgets('a message longer than the line limit ends with an ellipsis', (WidgetTester tester) async {
      final FluentBarItem<void> base = typed(FluentBarType.info, longMessage, title: 'Sync interrupted');
      final FluentBarItem<void> item = base.copyWith(appearance: base.appearance.copyWith(maxMessageLines: 2));
      await showGolden<void>(tester, harness, item, size: narrowSize);
      await expectGolden(tester, 'layout/message_line_limit');
      harness.expectNoReports();
      await harness.cleanup(tester);
    });

    testWidgets('a top bar and a bottom bar are drawn at the same time', (WidgetTester tester) async {
      const FluentBarConfig config = FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, enableMultiRegion: true);
      await showGolden<void>(
        tester,
        harness,
        typed(FluentBarType.info, 'Pinned to the top', title: 'Top').atTop(),
        size: tallSize,
        config: config,
      );
      final FluentBarEntry<void>? bottom = typed(FluentBarType.error, 'Pinned to the bottom', title: 'Bottom').atBottom().show();
      expect(bottom, isNotNull);
      await harness.settle(tester);
      await expectGolden(tester, 'layout/top_and_bottom');
      harness.expectNoReports();
      await harness.cleanup(tester);
    });

    for (final FluentBarTimeoutBarPosition position in FluentBarTimeoutBarPosition.values) {
      testWidgets('the timeout bar at the ${position.name} is drawn partly consumed', (WidgetTester tester) async {
        final FluentBarItem<void> item = FluentBar.info<void>('Closing soon', title: 'Timer', duration: const Duration(seconds: 10)).withTimeoutBar(position: position);
        await showGolden<void>(tester, harness, item);
        await harness.advance(tester, const Duration(seconds: 4));
        await expectGolden(tester, 'layout/timeout_bar_${position.name}');
        harness.expectNoReports();
        await harness.cleanup(tester);
      });
    }
  });

  testWidgets('a very long message is cut off by the message line limit', (WidgetTester tester) async {
    final FluentBarItem<void> item = typed(FluentBarType.info, List<String>.filled(40, longMessage).join(' '), title: 'Very long', id: 'long');
    await showGolden<void>(tester, harness, item, size: tallSize);
    await expectGolden(tester, 'layout/very_long_message');
    expect(barChromeRect(tester, 'long').height, lessThanOrEqualTo(tallSize.height * 0.7));
    harness.expectNoReports();
    await harness.cleanup(tester);
  });

  group('G3: height limit', skip: g3('there is no 70 % height limit yet, a long bar fills the screen'), () {
    final FluentBarItem<void> tallBuilder = typed(FluentBarType.info, 'unused', id: 'g3').withContent(
      (BuildContext context, FluentBarEntry<void> entry) => const SizedBox(
        height: 1500,
        child: ColoredBox(
          color: Colors.deepPurple,
          child: Center(child: Text('tall custom builder')),
        ),
      ),
    );

    testWidgets('a tall custom builder is drawn within the height limit', (WidgetTester tester) async {
      await showGolden<void>(tester, harness, tallBuilder, size: tallSize);
      expect(tester.getSize(find.descendant(of: findBar('g3'), matching: find.byType(ColoredBox)).first).height, lessThanOrEqualTo(tallSize.height * 0.7));
      await harness.cleanup(tester);
    });
  });
}
