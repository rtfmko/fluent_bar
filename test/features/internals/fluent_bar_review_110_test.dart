import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

class _ThrowingSpacingTheme extends FluentBarTheme {
  const _ThrowingSpacingTheme();

  @override
  BoxDecoration boxDecoration(BuildContext context, FluentBarType type, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) => const BoxDecoration(color: Color(0xFF222222));

  @override
  TextStyle titleStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle(color: Color(0xFFFFFFFF));

  @override
  TextStyle messageStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle(color: Color(0xFFFFFFFF));

  @override
  double spacing(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => throw StateError('spacing');
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  Widget scope(FluentBarConfig config) => MaterialApp(
    builder: (BuildContext context, Widget? child) => FluentBarScope(config: config, child: child!),
    home: const Scaffold(),
  );

  testWidgets('a new logger closure on every app rebuild does not rebuild a visible bar and is used', (WidgetTester tester) async {
    final List<String> first = <String>[];
    final List<String> second = <String>[];
    int builds = 0;
    int configChanges = 0;
    await tester.pumpWidget(scope(quickConfig.copyWith(debugLogger: first.add)));
    await tester.pump();
    FluentBar.patchConfig((FluentBarConfig config) => config.copyWith(maxQueueLength: 7));
    final FluentBarEntry<void> entry = FluentBar.info<void>('a').persistent().withContent((BuildContext context, FluentBarEntry<void> entry) {
      builds++;
      return const Text('content');
    }).show()!;
    await harness.settle(tester);
    final int atStart = builds;
    await tester.pumpWidget(scope(quickConfig.copyWith(debugLogger: FluentBar.currentConfig.debugLogger)));
    await tester.pump();
    await tester.pump();
    final int perAppRebuild = builds - atStart;
    final int before = builds;
    void onConfig() => configChanges++;
    FluentBar.configNotifier.addListener(onConfig);

    await tester.pumpWidget(scope(quickConfig.copyWith(debugLogger: second.add)));
    await tester.pump();
    await tester.pump();

    expect(builds - before, perAppRebuild);
    expect(configChanges, 0);
    expect(FluentBar.currentConfig.maxQueueLength, 7);
    entry.controller.addDuration(const Duration(seconds: -1));
    expect(first, isEmpty);
    expect(second, hasLength(6));
    FluentBar.configNotifier.removeListener(onConfig);
    await harness.cleanup(tester);
  });

  testWidgets('a logger that causes another report does not recurse', (WidgetTester tester) async {
    final DebugPrintCallback original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {};
    try {
      int calls = 0;
      late FluentBarEntry<void> entry;
      await harness.boot(
        tester,
        config: quickConfig.copyWith(
          debugLogger: (String line) {
            calls++;
            if (calls < 50) entry.controller.addDuration(const Duration(seconds: -1));
          },
        ),
      );
      entry = FluentBar.info<void>('a').persistent().show()!;
      await harness.settle(tester);

      entry.controller.addDuration(const Duration(seconds: -1));

      expect(calls, 6);
      await harness.cleanup(tester);
    } finally {
      debugPrint = original;
    }
  });

  testWidgets('closed keeps the reason of a bar that no manager holds', (WidgetTester tester) async {
    await harness.boot(tester);
    final FluentBarEntry<void> entry = FluentBarEntry<void>(item: FluentBar.info<void>('a'));

    entry.controller.close(reason: FluentBarDismissReason.swipe);

    expect(await entry.closed, FluentBarDismissReason.swipe);
    await harness.cleanup(tester);
  });

  testWidgets('a narrow bar survives a theme whose spacing throws', (WidgetTester tester) async {
    await harness.boot(
      tester,
      size: const Size(150, 600),
      config: quickConfig.copyWith(defaultTheme: const _ThrowingSpacingTheme(), defaultShowIcons: false),
    );
    FluentBar.info<void>('a').persistent().show();
    await harness.settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('a'), findsOneWidget);
    harness.expectReported(type: FluentBarErrorType.fluentBarTheme);
    await harness.cleanup(tester);
  });

  testWidgets('a narrow bar without an action gets no gap under the text', (WidgetTester tester) async {
    await harness.boot(tester, size: const Size(150, 600));
    FluentBar.info<void>('a').persistent().show();
    await harness.settle(tester);

    final Finder column = find.ancestor(of: find.text('a'), matching: find.byType(Column)).first;
    expect(tester.getRect(column).bottom, tester.getRect(find.text('a')).bottom);
    await harness.cleanup(tester);
  });

  for (final TextDirection direction in TextDirection.values) {
    testWidgets('the action under the text can be tapped at both edges, ${direction.name}', (WidgetTester tester) async {
      int taps = 0;
      await harness.boot(tester, size: const Size(200, 600), textScale: 2, textDirection: direction);
      FluentBar.info<void>('a').persistent().withAction('Undo', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) => taps++).show();
      await harness.settle(tester);
      await harness.frames(tester);
      final Rect text = tester.getRect(find.text('a'));
      final Rect button = tester.getRect(find.ancestor(of: find.text('Undo'), matching: find.byType(GestureDetector)).first);
      expect(button.top, greaterThanOrEqualTo(text.bottom));
      expect(direction == TextDirection.ltr ? button.left : button.right, closeTo(direction == TextDirection.ltr ? text.left : text.right, 0.5));

      await tester.tapAt(button.centerLeft + const Offset(2, 0));
      await harness.advance(tester, const Duration(seconds: 1));
      await tester.tapAt(button.centerRight - const Offset(2, 0));
      await harness.advance(tester, const Duration(seconds: 1));

      expect(taps, 2);
      await harness.cleanup(tester);
    });
  }
}
