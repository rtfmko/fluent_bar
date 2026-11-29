import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

const FluentBarConfig _animated = FluentBarConfig();

const Widget _plainApp = MaterialApp(home: Scaffold(body: SizedBox.expand()));

void _showPair({Duration duration = const Duration(seconds: 3)}) {
  FluentBar.info<void>('top', title: 'Top', id: 'top').withDuration(duration).show();
  FluentBar.error<void>('bottom', title: 'Bottom', id: 'bottom').atBottom().withDuration(duration).show();
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('the scope removed in the middle of an entrance and recreated is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: _animated);

    _showPair();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(_plainApp);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(harness.app(config: _animated));
    await harness.advance(tester, const Duration(milliseconds: 500));
    await ensureHealthy(tester, harness);
    await harness.advance(tester, const Duration(seconds: 5));

    await finish(tester, harness);
  });

  testWidgets('the scope removed in the middle of an exit and recreated is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: _animated);

    _showPair(duration: const Duration(seconds: 1));
    await harness.settle(tester);
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(_plainApp);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(harness.app(config: _animated));
    await harness.advance(tester, const Duration(seconds: 1));
    await ensureHealthy(tester, harness);

    await finish(tester, harness);
  });

  testWidgets('the scope removed and recreated again and again while bars come and go is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: _animated);

    for (int i = 0; i < 8; i++) {
      FluentBar.info<void>('bar $i', id: 'bar-$i').withDuration(const Duration(seconds: 1)).show();
      FluentBar.warning<void>('bottom $i', id: 'bottom-$i').atBottom().withDuration(const Duration(seconds: 1)).show();
      await tester.pump(Duration(milliseconds: 80 + i * 40));
      await tester.pumpWidget(i.isEven ? _plainApp : harness.app(config: _animated));
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(harness.app(config: _animated));
    await harness.advance(tester, const Duration(seconds: 6));
    await harness.settle(tester);
    await ensureHealthy(tester, harness);

    await finish(tester, harness);
  });

  testWidgets('bars shown while no scope exists wait and appear once a scope is added', (WidgetTester tester) async {
    await harness.boot(tester, config: _animated);
    await tester.pumpWidget(_plainApp);

    final FluentBarEntry<void> entry = entryOf(FluentBar.info<void>('waiting', id: 'waiting').withDuration(const Duration(seconds: 3)).show());
    await harness.settle(tester);
    expect(findBar('waiting'), findsNothing);
    harness.expectReported(type: FluentBarErrorType.overlay, severity: FluentBarErrorSeverity.warning, count: 1);
    await tester.pumpWidget(harness.app(config: _animated));
    await harness.advance(tester, const Duration(milliseconds: 500));

    expect(findBar('waiting'), findsOneWidget);
    expect(entry.controller.stateNotifier.value.isOnScreen, isTrue);
    await finish(tester, harness);
  });

  testWidgets('a route popped and pushed while bars are shown leaves the bars alone', (WidgetTester tester) async {
    final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
    await harness.boot(
      tester,
      config: quickConfig,
      home: Navigator(
        key: navigator,
        onGenerateRoute: (RouteSettings settings) => MaterialPageRoute<void>(builder: (BuildContext context) => const Scaffold(body: Text('home'))),
      ),
    );

    _showPair();
    await harness.settle(tester);
    unawaited(navigator.currentState!.push(MaterialPageRoute<void>(builder: (BuildContext context) => const Scaffold(body: Text('page')))));
    await tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 1));
    expect(findBar('top'), findsOneWidget);
    expect(findBar('bottom'), findsOneWidget);
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    FluentBar.info<void>('after pop', id: 'after-pop').show();
    await harness.advance(tester, const Duration(seconds: 5));

    await finish(tester, harness);
  });

  testWidgets('routes pushed and popped in nested navigators while bars come and go are survived', (WidgetTester tester) async {
    final GlobalKey<NavigatorState> inner = GlobalKey<NavigatorState>();
    await harness.boot(
      tester,
      config: quickConfig,
      home: Scaffold(
        body: Navigator(
          key: inner,
          onGenerateRoute: (RouteSettings settings) => MaterialPageRoute<void>(
            builder: (BuildContext context) => Navigator(onGenerateRoute: (RouteSettings settings) => MaterialPageRoute<void>(builder: (BuildContext context) => const Text('inner home'))),
          ),
        ),
      ),
    );

    for (int i = 0; i < 5; i++) {
      FluentBar.info<void>('bar $i', id: 'bar-$i').withDuration(const Duration(seconds: 1)).show();
      unawaited(inner.currentState!.push(MaterialPageRoute<void>(builder: (BuildContext context) => Text('page $i'))));
      await tester.pump(const Duration(milliseconds: 400));
      if (i.isOdd) inner.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 400));
      await ensureHealthy(tester, harness);
    }
    await harness.advance(tester, const Duration(seconds: 8));

    await finish(tester, harness);
  });

  for (final Size size in const <Size>[Size(480, 320), Size(800, 600), Size(200, 100), Size(1, 1), Size(2000, 40), Size(40, 2000), Size(100, 100)]) {
    testWidgets('the screen resized from 320x480 to ${size.width.toInt()}x${size.height.toInt()} while bars are shown keeps them healthy', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

      FluentBar.info<void>('A long message that has to wrap on a small screen. ' * 5, title: 'Top', id: 'top').withDuration(const Duration(seconds: 30)).show();
      FluentBar.error<void>('A long message that has to wrap on a small screen. ' * 5, title: 'Bottom', id: 'bottom').atBottom().withDuration(const Duration(seconds: 30)).show();
      await harness.settle(tester);
      tester.view.physicalSize = size;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(320, 480);
      await tester.pump(const Duration(milliseconds: 100));
      await ensureHealthy(tester, harness);

      await finish(tester, harness);
    });
  }

  testWidgets('the keyboard opened and closed while bars are shown at the bottom is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    _showPair(duration: const Duration(seconds: 30));
    await harness.settle(tester);
    for (final double inset in <double>[300, 0, 479, 0, 1e6, 0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: 'with $inset');
      checkInvariants(tester, harness);
    }
    addTearDown(tester.view.resetViewInsets);

    await finish(tester, harness);
  });

  testWidgets('a screen without a safe area and one with huge paddings are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));

    _showPair(duration: const Duration(seconds: 30));
    await harness.settle(tester);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    for (final FakeViewPadding padding in const <FakeViewPadding>[
      FakeViewPadding.zero,
      FakeViewPadding(top: 100, bottom: 100, left: 50, right: 50),
      FakeViewPadding(top: 1000, bottom: 1000),
      FakeViewPadding.zero,
    ]) {
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      checkInvariants(tester, harness);
    }

    await finish(tester, harness);
  });

  testWidgets('bars without the safe area are shown on a screen with a notch', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480));
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    tester.view.padding = const FakeViewPadding(top: 60, bottom: 40);
    tester.view.viewPadding = const FakeViewPadding(top: 60, bottom: 40);

    FluentBar.info<void>('no safe area', id: 'top').withoutSafeArea().show();
    FluentBar.info<void>('safe area', id: 'bottom').atBottom().show();
    await harness.settle(tester);

    await finish(tester, harness);
  });

  testWidgets('text scale 3 with long texts keeps both regions healthy', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: const Size(320, 480), textScale: 3.0);

    FluentBar.info<void>('a message ' * 80, title: 'title ' * 30, id: 'top').withCloseButton().withAction('Action with a long label', closeOnAction: false).show();
    FluentBar.error<void>('a message ' * 80, title: 'title ' * 30, id: 'bottom').atBottom().withLinearProgress(value: 0.4).show();
    await harness.settle(tester);
    expect(tester.takeException(), isNull);
    checkInvariants(tester, harness);

    await finish(tester, harness);
  });

  testWidgets('the app paused and resumed while bars count down keeps the bars consistent', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    _showPair(duration: const Duration(seconds: 2));
    FluentBar.info<void>('queued', id: 'queued').withDuration(const Duration(seconds: 2)).show();
    await harness.settle(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await harness.advance(tester, const Duration(seconds: 5));
    await ensureHealthy(tester, harness);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await harness.advance(tester, const Duration(seconds: 5));
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    await finish(tester, harness);
  });

  testWidgets('the app theme, the theme mode and the text direction switched while bars are shown are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('top', id: 'top').withDuration(const Duration(seconds: 30)).show();
    FluentBar.success<void>('bottom', id: 'bottom').atBottom().withDuration(const Duration(seconds: 30)).show();
    await harness.settle(tester);
    for (int i = 0; i < 4; i++) {
      await tester.pumpWidget(
        harness.app(
          config: quickConfig,
          theme: ThemeData(brightness: Brightness.light, useMaterial3: i.isEven),
          darkTheme: ThemeData(brightness: Brightness.dark),
          themeMode: i.isEven ? ThemeMode.dark : ThemeMode.light,
          textDirection: i.isEven ? TextDirection.rtl : TextDirection.ltr,
          textScale: 1.0 + i,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
    await ensureHealthy(tester, harness);

    await finish(tester, harness);
  });

  testWidgets('reduce motion switched on while bars are shown is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: _animated);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    FluentBar.info<void>('before', id: 'before').withDuration(const Duration(seconds: 1)).show();
    await tester.pump(const Duration(milliseconds: 100));
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true, disableAnimations: true);
    await tester.pump(const Duration(milliseconds: 100));
    FluentBar.warning<void>('after', id: 'after').atBottom().withDuration(const Duration(seconds: 1)).show();
    await harness.advance(tester, const Duration(seconds: 3));
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await harness.advance(tester, const Duration(seconds: 3));

    await finish(tester, harness);
  });

  testWidgets('a hot restart style reboot with bars shown and queued is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    _showPair(duration: const Duration(seconds: 30));
    FluentBar.info<void>('queued', id: 'queued').show();
    await harness.settle(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(harness.app(config: quickConfig));
    await harness.advance(tester, const Duration(seconds: 1));
    FluentBar.info<void>('after', id: 'after').show();
    await harness.advance(tester, const Duration(seconds: 1));
    await ensureHealthy(tester, harness);

    await finish(tester, harness);
  });

  testWidgets('a bottom navigation bar that appears and disappears moves the bottom bars without trouble', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, bottomNavigationBar: const SizedBox(height: 80));

    _showPair(duration: const Duration(seconds: 30));
    await harness.settle(tester);
    await tester.pumpWidget(harness.app(config: quickConfig));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(harness.app(config: quickConfig, bottomNavigationBar: const SizedBox(height: 300)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    checkInvariants(tester, harness);

    await finish(tester, harness);
  });
}
