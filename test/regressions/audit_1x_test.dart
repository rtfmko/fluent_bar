import 'package:fluent_bar/src/internal.dart';
import 'package:fluent_bar/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const FluentBarConfig animatedConfig = FluentBarConfig(defaultTransitionDuration: Duration(milliseconds: 250), defaultReverseTransitionDuration: Duration(milliseconds: 250));

class _BrokenOverlay extends Overlay {
  const _BrokenOverlay({super.key});

  @override
  OverlayState createState() => _BrokenOverlayState();
}

class _BrokenOverlayState extends OverlayState {
  @override
  void insert(OverlayEntry entry, {OverlayEntry? below, OverlayEntry? above}) => throw StateError('broken overlay');
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('audit 1.x regressions', () {
    testWidgets('B1: find returns the queued bar with an id while the shown bar with that id leaves', (WidgetTester tester) async {
      await harness.boot(tester, config: animatedConfig);
      FluentBar.info<void>('first', id: 'net').persistent().show();
      await harness.settle(tester);

      expect(FluentBar.close('net'), isTrue);
      await tester.pump();
      final FluentBarEntry<void>? second = FluentBar.info<void>('second', id: 'net').persistent().show();
      await tester.pump(const Duration(milliseconds: 50));

      expect(second, isNotNull);
      expect(FluentBar.find('net'), same(second));
    });

    testWidgets('B1: closing an id during the exit of its bar also closes the queued bar with that id', (WidgetTester tester) async {
      await harness.boot(tester, config: animatedConfig);
      FluentBar.info<void>('first', id: 'net').persistent().show();
      await harness.settle(tester);

      FluentBar.close('net');
      await tester.pump();
      FluentBar.info<void>('second', id: 'net').persistent().show();
      await tester.pump(const Duration(milliseconds: 50));
      FluentBar.close('net');
      await harness.settle(tester);
      await harness.settle(tester);

      expect(findBar('net'), findsNothing);
      expect(FluentBar.find('net'), isNull);
    });

    testWidgets('B2: forcing an ended entry leaves the bar on screen untouched', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> ended = FluentBar.info<void>('a', id: 'a').persistent().show()!;
      await harness.settle(tester);
      ended.close();
      await harness.settle(tester);
      final FluentBarEntry<void> shown = FluentBar.info<void>('b', id: 'b').persistent().show()!;
      await harness.settle(tester);

      ended.force();
      await harness.settle(tester);

      expect(findBar('b'), findsOneWidget);
      expect(FluentBar.topActiveItem, same(shown));
      expect(harness.dismissalsOf(shown), isEmpty);
    });

    testWidgets('B2: forcing an ended entry drops no waiting bar from a full queue', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: 1),
      );
      final FluentBarEntry<void> ended = FluentBar.info<void>('a', id: 'a').persistent().show()!;
      await harness.settle(tester);
      ended.close();
      await harness.settle(tester);
      FluentBar.info<void>('b', id: 'b').persistent().forced().show();
      await harness.settle(tester);
      final FluentBarEntry<void> waiting = FluentBar.info<void>('q', id: 'q').persistent().show()!;
      await harness.settle(tester);

      ended.force();
      await harness.settle(tester);

      expect(harness.dismissalsOf(waiting), isEmpty);
      expect(queueIds(BarRegion.top), <String?>['q']);
    });

    testWidgets('B3: a waiting bar that closes itself as it starts showing ends once and frees its region', (WidgetTester tester) async {
      await harness.boot(tester);
      int onDismissCalls = 0;
      final FluentBarEntry<void> first = FluentBar.info<void>('a', id: 'a').persistent().show()!;
      await harness.settle(tester);
      final FluentBarEntry<void> selfClosing = FluentBar.info<void>('b', id: 'b').persistent().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => onDismissCalls++).show()!;
      selfClosing.controller.stateNotifier.addListener(() {
        if (selfClosing.controller.stateNotifier.value == FluentBarLifecycleState.showing) selfClosing.close();
      });

      first.close();
      await harness.settle(tester);
      await harness.settle(tester);
      FluentBar.info<void>('c', id: 'c').persistent().show();
      await harness.settle(tester);

      expect(onDismissCalls, 1);
      expect(findBar('b'), findsNothing);
      expect(findBar('c'), findsOneWidget);
      expect(FluentBar.activeItems.where((FluentBarEntry<dynamic> e) => e.internalController.isDisposed), isEmpty);
    });

    testWidgets('B3: a bar that closes itself as it starts showing frees its region without waiting for an exit animation', (WidgetTester tester) async {
      await harness.boot(tester, config: animatedConfig);
      final FluentBarEntry<void> first = FluentBar.info<void>('a', id: 'a').persistent().show()!;
      await harness.settle(tester);
      final FluentBarEntry<void> selfClosing = FluentBar.info<void>('b', id: 'b').persistent().show()!;
      selfClosing.controller.stateNotifier.addListener(() {
        if (selfClosing.controller.stateNotifier.value == FluentBarLifecycleState.showing) selfClosing.close();
      });

      first.close();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      final FluentBarEntry<void> next = FluentBar.info<void>('c', id: 'c').persistent().show()!;
      await tester.pump();

      expect(selfClosing.internalController.isDisposed, isTrue);
      expect(FluentBar.activeItems, contains(next));
    });

    testWidgets('B4: closeTag never shows a waiting bar with that tag', (WidgetTester tester) async {
      await harness.boot(tester);
      int onShowCalls = 0;
      FluentBar.info<void>('a', id: 'a').withTag('t').persistent().show();
      final FluentBarEntry<void> waiting = FluentBar.info<void>('b', id: 'b').withTag('t').persistent().onShow((FluentBarItem<void> item) => onShowCalls++).show()!;

      expect(FluentBar.closeTag('t'), 2);
      await harness.settle(tester);

      expect(onShowCalls, 0);
      expect(harness.analytics.where((FluentBarAnalyticsPayload p) => p.event == FluentBarAnalyticsEvent.shown && p.item.uuid == waiting.item.uuid), isEmpty);
    });

    testWidgets('B4: a FluentBarOwner that leaves never shows a waiting bar of its tag', (WidgetTester tester) async {
      await harness.boot(
        tester,
        home: const FluentBarOwner(tag: 'screen', child: SizedBox.expand()),
      );
      int onShowCalls = 0;
      FluentBar.info<void>('a', id: 'a').withTag('screen').persistent().show();
      await harness.settle(tester);
      FluentBar.info<void>('b', id: 'b').withTag('screen').persistent().onShow((FluentBarItem<void> item) => onShowCalls++).show();
      await harness.settle(tester);

      await tester.pumpWidget(harness.app());
      await harness.settle(tester);

      expect(onShowCalls, 0);
      expect(FluentBar.activeItems, isEmpty);
    });

    testWidgets('B5: a parent rebuild with an inline function in the scope config keeps a patched setting', (WidgetTester tester) async {
      late StateSetter rebuild;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          builder: (BuildContext context, Widget? child) => StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              rebuild = setState;
              return FluentBarScope(
                config: FluentBarConfig(
                  defaultTransitionDuration: Duration.zero,
                  defaultReverseTransitionDuration: Duration.zero,
                  duplicateComparator: (FluentBarItem<dynamic> incoming, FluentBarItem<dynamic> existing) => false,
                ),
                child: child!,
              );
            },
          ),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      await tester.pump();

      FluentBar.patchConfig((FluentBarConfig current) => current.copyWith(enableHaptics: false));
      expect(FluentBar.currentConfig.enableHaptics, isFalse);

      rebuild(() {});
      await tester.pump();
      await tester.pump();

      expect(FluentBar.currentConfig.enableHaptics, isFalse);
    });

    testWidgets('B5: a parent rebuild with an inline progress label builder keeps a patched progress theme', (WidgetTester tester) async {
      late StateSetter rebuild;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          builder: (BuildContext context, Widget? child) => StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              rebuild = setState;
              return FluentBarScope(
                config: FluentBarConfig(
                  defaultTransitionDuration: Duration.zero,
                  defaultReverseTransitionDuration: Duration.zero,
                  defaultProgressTheme: FluentBarProgressTheme(labelBuilder: (FluentBarProgressState state) => 'label'),
                ),
                child: child!,
              );
            },
          ),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      await tester.pump();

      FluentBar.patchConfig((FluentBarConfig current) => current.copyWith(defaultProgressTheme: current.defaultProgressTheme.copyWith(thickness: 9)));
      expect(FluentBar.currentConfig.defaultProgressTheme.thickness, 9);

      rebuild(() {});
      await tester.pump();
      await tester.pump();

      expect(FluentBar.currentConfig.defaultProgressTheme.thickness, 9);
      expect(FluentBar.currentConfig.defaultProgressTheme.labelBuilder, isNotNull);
    });

    testWidgets('B6: FluentBarTester.reset ends the bars that onDismiss callbacks show during the reset', (WidgetTester tester) async {
      await harness.boot(tester);
      final List<FluentBarEntry<void>> created = <FluentBarEntry<void>>[];
      final List<FluentBarEntry<void>> ended = <FluentBarEntry<void>>[];
      void showFrom(String id) {
        final FluentBarEntry<void>? entry = FluentBar.info<void>(id, id: id).withDuration(const Duration(seconds: 5)).show();
        if (entry == null) return;
        created.add(entry);
        unawaited(entry.closed.then((FluentBarDismissReason _) => ended.add(entry)));
      }

      FluentBar.info<void>('a', id: 'a').persistent().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => showFrom('from-a')).show();
      await harness.settle(tester);
      FluentBar.info<void>('q', id: 'q').persistent().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => showFrom('from-q')).show();
      await harness.settle(tester);

      FluentBarTester.reset();
      await tester.pump();
      await tester.pump();

      expect(FluentBar.activeItems, isEmpty);
      expect(FluentBar.allQueueLength, 0);
      expect(drawnEntries(tester), isEmpty);
      expect(created, isNotEmpty);
      expect(ended, hasLength(created.length));
    });

    testWidgets('B7: a bar whose onTap turns loading on stays on screen after the tap', (WidgetTester tester) async {
      await harness.boot(tester);
      late final FluentBarEntry<void> entry;
      entry = FluentBar.info<void>('tap me', id: 'tap').persistent().dismissOnTap(true).onTap((void _) async {
        entry.controller.setLoading(isLoading: true);
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }).show()!;
      await harness.settle(tester);

      await tester.tap(find.text('tap me'));
      await tester.pump(const Duration(milliseconds: 150));
      await harness.settle(tester);

      expect(findBar('tap'), findsOneWidget);
      expect(harness.dismissalsOf(entry), isEmpty);
    });

    testWidgets('B8: forcing a waiting top bar to the bottom replaces the bottom bar', (WidgetTester tester) async {
      await harness.boot(tester);
      FluentBar.info<void>('a', id: 'a').persistent().atTop().show();
      await harness.settle(tester);
      FluentBar.info<void>('x', id: 'x').persistent().atTop().show();
      final FluentBarEntry<void> bottom = FluentBar.info<void>('c', id: 'c').persistent().atBottom().show()!;
      await harness.settle(tester);
      expect(queueIds(BarRegion.top), <String?>['x']);

      FluentBar.force(FluentBar.info<void>('x moved', id: 'x').persistent().atBottom());
      await harness.settle(tester);
      await harness.settle(tester);

      expect(FluentBar.bottomActiveItem?.item.id, 'x');
      expect(findBar('c'), findsNothing);
      expect(harness.dismissalsOf(bottom), <FluentBarDismissReason>[FluentBarDismissReason.force]);
      expect(queueIds(BarRegion.top), isEmpty);
    });

    testWidgets('B9: closeAll completes only after a bar that was already leaving is gone', (WidgetTester tester) async {
      await harness.boot(tester, config: animatedConfig);
      final FluentBarEntry<void> leaving = FluentBar.info<void>('a', id: 'a').persistent().show()!;
      await harness.settle(tester);

      leaving.close();
      await tester.pump();
      bool? stillActiveWhenDone;
      unawaited(FluentBar.closeAll().then((void _) => stillActiveWhenDone = FluentBar.activeItems.contains(leaving)));
      for (int i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      expect(stillActiveWhenDone, isFalse);
    });

    testWidgets('B10: a bar whose overlay insert fails lets the next waiting bar show', (WidgetTester tester) async {
      final GlobalKey<OverlayState> brokenKey = GlobalKey<OverlayState>();
      await harness.boot(
        tester,
        home: Scaffold(body: _BrokenOverlay(key: brokenKey)),
      );
      int failedEnds = 0;
      FluentBar.info<void>('a', id: 'a').persistent().show();
      await harness.settle(tester);
      FluentBar.info<void>('b', id: 'b').persistent().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => failedEnds++).show();
      FluentBar.info<void>('c', id: 'c').persistent().show();
      await harness.settle(tester);

      unawaited(FluentBarManager.instance.dismissActive(overlayState: brokenKey.currentState));
      await harness.settle(tester);
      await harness.settle(tester);

      harness.expectReportedOnce(type: FluentBarErrorType.overlay);
      expect(failedEnds, 1);
      expect(findBar('c'), findsOneWidget);
    });

    testWidgets('B12: initialize trims the bars queued before it to the new maxQueueLength', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: <NavigatorObserver>[FluentBarObserver.instance],
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      FluentBar.info<void>('p', id: 'p').persistent().show();
      for (int i = 0; i < 5; i++) {
        FluentBar.info<void>('q$i', id: 'q$i').persistent().show();
      }
      await harness.settle(tester);
      expect(FluentBar.allQueueLength, 5);

      FluentBar.initialize(
        config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: 2),
      );
      await harness.settle(tester);

      expect(FluentBar.allQueueLength, lessThanOrEqualTo(2));
    });

    testWidgets('B13: a bar recovered after the scope is replaced still follows the default position', (WidgetTester tester) async {
      Widget appWith(Key scopeKey) => MaterialApp(
        builder: (BuildContext context, Widget? child) => FluentBarScope(key: scopeKey, config: quickConfig, child: child!),
        home: const Scaffold(body: SizedBox.expand()),
      );
      await tester.pumpWidget(appWith(const ValueKey<int>(1)));
      await tester.pump();
      final FluentBarEntry<void> entry = FluentBar.info<void>('floating', id: 'f').persistent().show()!;
      await harness.settle(tester);
      expect(entry.currentItem.behavior.position, isNull);

      await tester.pumpWidget(appWith(const ValueKey<int>(2)));
      await harness.settle(tester);
      await harness.settle(tester);
      expect(findBar('f'), findsOneWidget);

      FluentBar.patchConfig((FluentBarConfig current) => current.copyWith(defaultPosition: FluentBarPosition.bottom));
      await harness.settle(tester);

      expect(entry.currentItem.behavior.position, isNull);
      expect(FluentBar.bottomActiveItem, same(entry));
    });

    testWidgets('B14: a dialog over a page keeps the measured app bar inset', (WidgetTester tester) async {
      await harness.boot(
        tester,
        home: Scaffold(
          appBar: FluentBarTopInset(child: AppBar(title: const Text('page'))),
          body: const SizedBox.expand(),
        ),
      );
      await harness.settle(tester);
      final double before = FluentBar.measuredTopInset.value;
      expect(before, greaterThan(0));

      unawaited(
        showDialog<void>(
          context: tester.element(find.text('page')),
          builder: (BuildContext context) => const AlertDialog(content: Text('dialog')),
        ),
      );
      await harness.frames(tester);

      expect(find.text('dialog'), findsOneWidget);
      expect(FluentBar.measuredTopInset.value, before);
    });

    testWidgets('B15: a relocation that replaces a bar leaving by timeout keeps its timeout reason', (WidgetTester tester) async {
      await harness.boot(tester, config: animatedConfig);
      final FluentBarEntry<void> leaving = FluentBar.info<void>('c', id: 'c').atBottom().withDuration(const Duration(seconds: 1)).show()!;
      final FluentBarEntry<void> mover = FluentBar.info<void>('m', id: 'm').atTop().persistent().withRelocationStrategy(FluentBarRelocationStrategy.forceReplace).show()!;
      await harness.settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 50));
      expect(leaving.controller.stateNotifier.value, FluentBarLifecycleState.hiding);

      mover.patchBehavior((FluentBarBehavior current) => current.copyWith(position: FluentBarPosition.bottom));
      await harness.settle(tester);
      await harness.settle(tester);

      expect(harness.dismissalsOf(leaving), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
    });

    testWidgets('B15: a forceReplace move onto a region whose bar is moving away ends no bar', (WidgetTester tester) async {
      await harness.boot(tester, config: animatedConfig);
      final FluentBarEntry<void> top = FluentBar.info<void>('t', id: 't').atTop().persistent().withRelocationStrategy(FluentBarRelocationStrategy.forceReplace).show()!;
      final FluentBarEntry<void> other = FluentBar.info<void>('o', id: 'o').atBottom().persistent().withRelocationStrategy(FluentBarRelocationStrategy.queueNext).show()!;
      await harness.settle(tester);

      other.patchBehavior((FluentBarBehavior current) => current.copyWith(position: FluentBarPosition.top));
      await tester.pump(const Duration(milliseconds: 50));
      top.patchBehavior((FluentBarBehavior current) => current.copyWith(position: FluentBarPosition.bottom));
      for (int i = 0; i < 4; i++) {
        await harness.settle(tester);
      }

      expect(harness.dismissalsOf(other), isEmpty);
      expect(harness.dismissalsOf(top), isEmpty);
      expect(FluentBar.topActiveItem, same(other));
      expect(FluentBar.bottomActiveItem, same(top));
    });

    testWidgets('B11: a shown bar follows a new default duration and keeps the time it already spent', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('d', id: 'd').show()!;
      await harness.settle(tester);
      await tester.pump(const Duration(milliseconds: 500));

      FluentBar.patchConfig((FluentBarConfig current) => current.copyWith(defaultDuration: const Duration(seconds: 1)));
      await tester.pump(const Duration(milliseconds: 600));
      await harness.settle(tester);

      expect(harness.dismissalsOf(entry), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
    });

    testWidgets('B11: a shown bar whose type is made persistent by the config stops counting', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('t', id: 't').show()!;
      await harness.settle(tester);

      FluentBar.patchConfig((FluentBarConfig current) => current.copyWith(typeOverrides: <FluentBarType, FluentBarType>{FluentBarType.info: FluentBarType.info.copyWith(isPersistent: true)}));
      await tester.pump(const Duration(seconds: 6));
      await harness.settle(tester);

      expect(harness.dismissalsOf(entry), isEmpty);
      expect(findBar('t'), findsOneWidget);
    });

    testWidgets('B16: copyWith clears the default dismiss direction', (WidgetTester tester) async {
      const FluentBarConfig config = FluentBarConfig(defaultDismissDirection: DismissDirection.up);

      expect(config.copyWith(clearDefaultDismissDirection: true).defaultDismissDirection, isNull);
      expect(config.copyWith().defaultDismissDirection, DismissDirection.up);
    });

    testWidgets('B17: the countdown holds while the app is hidden', (WidgetTester tester) async {
      addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      await harness.boot(tester);
      final FluentBarEntry<void> entry = FluentBar.info<void>('d', id: 'd').withDuration(const Duration(seconds: 1)).show()!;
      await harness.settle(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(seconds: 3));
      expect(harness.dismissalsOf(entry), isEmpty);
      expect(harness.events, contains(FluentBarAnalyticsEvent.paused));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 1100));
      await harness.settle(tester);

      expect(harness.dismissalsOf(entry), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
    });

    testWidgets('B17: a bar shown while the app is hidden does not become visible by the entrance fallback', (WidgetTester tester) async {
      addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      await harness.boot(tester, config: animatedConfig);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      final FluentBarEntry<void> entry = FluentBar.info<void>('d', id: 'd').withDuration(const Duration(seconds: 1)).show()!;
      await tester.pump(const Duration(seconds: 3));

      expect(entry.controller.stateNotifier.value, FluentBarLifecycleState.showing);
      expect(harness.dismissalsOf(entry), isEmpty);
    });

    testWidgets('R1: a FluentBarScope inside another one is reported once and leaves the outer one in charge', (WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          builder: FluentBarScope.builder(config: quickConfig),
          home: const FluentBarScope(
            config: FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: 3),
            child: Scaffold(body: Text('inner')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      FluentBar.info<void>('bar', id: 'bar').persistent().show();
      await harness.settle(tester);

      harness.expectReportedOnce(type: FluentBarErrorType.initialization, severity: FluentBarErrorSeverity.warning);
      expect(FluentBar.currentConfig.maxQueueLength, 15);
      expect(find.text('inner'), findsOneWidget);
      expect(findBar('bar'), findsOneWidget);
      expect(find.byType(Overlay), findsNWidgets(2));
    });

    testWidgets('N1: a waiting bar that moves to the queue of another region keeps that queue within maxQueueLength', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: 2),
      );
      FluentBar.info<void>('top', id: 'top').persistent().atTop().show();
      FluentBar.info<void>('bottom', id: 'bottom').persistent().atBottom().show();
      await harness.settle(tester);
      FluentBar.info<void>('x', id: 'x').persistent().atTop().show();
      FluentBar.info<void>('y', id: 'y').persistent().atTop().show();
      final FluentBarEntry<void> mover = FluentBar.info<void>('w', id: 'w').persistent().atBottom().show()!;
      await harness.settle(tester);
      expect(queueIds(BarRegion.top), <String?>['x', 'y']);

      mover.patchBehavior((FluentBarBehavior current) => current.copyWith(position: FluentBarPosition.top));
      await harness.settle(tester);

      expect(FluentBar.topQueueLength, lessThanOrEqualTo(2));
    });

    testWidgets('N2: forcing a bar left in the bottom region after enableMultiRegion is turned off keeps the other bar and holds it once', (WidgetTester tester) async {
      await harness.boot(tester);
      final FluentBarEntry<void> top = FluentBar.info<void>('b', id: 'b').persistent().atTop().show()!;
      final FluentBarEntry<void> left = FluentBar.info<void>('c', id: 'c').persistent().atBottom().show()!;
      await harness.settle(tester);
      FluentBar.patchConfig((FluentBarConfig current) => current.copyWith(enableMultiRegion: false));
      await harness.settle(tester);
      expect(FluentBar.bottomActiveItem, same(left));

      left.force();
      await harness.settle(tester);

      expect(harness.dismissalsOf(top), isEmpty);
      expect(FluentBar.allQueue, isNot(contains(left)));
    });

    testWidgets('N3: a forced bar that cannot show while a forced bar holds the other region keeps the queue limit and closes nothing', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: 2),
      );
      final FluentBarEntry<void> top = FluentBar.info<void>('x', id: 'x').persistent().atTop().show()!;
      FluentBar.info<void>('d', id: 'd').persistent().atBottom().forced().show();
      await harness.settle(tester);
      FluentBar.patchConfig((FluentBarConfig current) => current.copyWith(enableMultiRegion: false));
      FluentBar.info<void>('a', id: 'a').persistent().atTop().show();
      FluentBar.info<void>('c', id: 'c').persistent().atTop().show();
      await harness.settle(tester);

      FluentBar.info<void>('b', id: 'b').persistent().atTop().forced().show();
      await harness.settle(tester);

      expect(FluentBar.topQueueLength, lessThanOrEqualTo(2));
      expect(harness.dismissalsOf(top), isEmpty);
    });
  });
}
