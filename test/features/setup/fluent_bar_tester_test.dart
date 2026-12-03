import 'package:clock/clock.dart';
import 'package:fluent_bar/fluent_bar.dart';
import 'package:fluent_bar/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(FluentBarTester.reset);

  Widget app({FluentBarConfig config = const FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero)}) => MaterialApp(
    builder: FluentBarScope.builder(config: config),
    home: const Scaffold(),
  );

  group('reset', () {
    testWidgets('removes the bars on screen and in the queue', (WidgetTester tester) async {
      await tester.pumpWidget(app());
      FluentBar.info<void>('shown').persistent().show();
      FluentBar.info<void>('waiting').persistent().show();
      await tester.pump();

      FluentBarTester.reset();
      await tester.pump();

      expect(FluentBar.activeItems, isEmpty);
      expect(FluentBar.topQueue, isEmpty);
    });

    testWidgets('lets initialize be called again', (WidgetTester tester) async {
      final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
      FluentBar.initialize(config: const FluentBarConfig(maxQueueLength: 3), navigatorKey: key);
      FluentBarTester.reset();

      final List<FluentBarException> errors = <FluentBarException>[];
      FluentBar.addErrorHandler((FluentBarException error, StackTrace stackTrace) => errors.add(error));
      FluentBar.initialize(config: const FluentBarConfig(maxQueueLength: 5), navigatorKey: key);

      expect(errors, isEmpty);
      expect(FluentBar.currentConfig.maxQueueLength, 5);
    });

    testWidgets('restores the default config', (WidgetTester tester) async {
      await tester.pumpWidget(app(config: const FluentBarConfig(maxQueueLength: 2, defaultPosition: FluentBarPosition.bottom)));

      FluentBarTester.reset();

      expect(FluentBar.currentConfig, const FluentBarConfig());
    });

    testWidgets('removes error handlers and analytics listeners', (WidgetTester tester) async {
      await tester.pumpWidget(app());
      final List<FluentBarException> errors = <FluentBarException>[];
      final List<FluentBarAnalyticsPayload> events = <FluentBarAnalyticsPayload>[];
      FluentBar.addErrorHandler((FluentBarException error, StackTrace stackTrace) => errors.add(error));
      FluentBar.addAnalyticsListener(events.add);

      FluentBarTester.reset();
      await tester.pumpWidget(app());
      FluentBar.info<void>('a').show()!.controller.addDuration(const Duration(seconds: -1));
      await tester.pump();

      expect(errors, isEmpty);
      expect(events, isEmpty);
      FluentBarTester.reset();
      await tester.pump();
    });

    testWidgets('ends the removed bars once, with onDismiss', (WidgetTester tester) async {
      await tester.pumpWidget(app());
      int calls = 0;
      FluentBar.info<void>('a').persistent().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => calls++).show();
      await tester.pump();

      FluentBarTester.reset();
      await tester.pump();

      expect(calls, 1);
    });

    const FluentBarConfig animated = FluentBarConfig(defaultTransitionDuration: Duration(milliseconds: 300), defaultReverseTransitionDuration: Duration(milliseconds: 300));

    Future<void> expectCleanNextApp(WidgetTester tester) async {
      final List<FluentBarException> errors = <FluentBarException>[];
      FluentBar.addErrorHandler((FluentBarException error, StackTrace stackTrace) => errors.add(error));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      final FluentBarEntry<void> next = FluentBar.info<void>('next').persistent().show()!;
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      expect(FluentBar.topActiveItem, same(next));
      expect(find.text('next'), findsOneWidget);
      expect(errors, isEmpty);
    }

    testWidgets('in the middle of an exit animation leaves nothing behind', (WidgetTester tester) async {
      await tester.pumpWidget(app(config: animated));
      final FluentBarEntry<void> bar = FluentBar.info<void>('leaving').persistent().show()!;
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      bar.close();
      await tester.pump(const Duration(milliseconds: 100));

      FluentBarTester.reset();
      await expectCleanNextApp(tester);
    });

    testWidgets('in the middle of a move to a busy region leaves nothing behind', (WidgetTester tester) async {
      await tester.pumpWidget(app(config: animated));
      final FluentBarEntry<void> moved = FluentBar.info<void>('moved').persistent().show()!;
      FluentBar.info<void>('busy').persistent().atBottom().show();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      moved.controller.patchBehavior((FluentBarBehavior behavior) => behavior.copyWith(position: FluentBarPosition.bottom));
      await tester.pump(const Duration(milliseconds: 100));

      FluentBarTester.reset();
      await expectCleanNextApp(tester);
    });

    testWidgets('after an app with FluentBarObserver, the next app with a scope gets the bars', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(navigatorObservers: <NavigatorObserver>[FluentBarObserver.instance], home: const Scaffold()));
      FluentBar.info<void>('observed').persistent().show();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('observed'), findsOneWidget);

      FluentBarTester.reset();
      await expectCleanNextApp(tester);
    });
  });

  group('isBar', () {
    testWidgets('matches a bar by id, tag and message', (WidgetTester tester) async {
      await tester.pumpWidget(app());
      FluentBar.info<void>('Uploading', id: 'upload').withTag('files').persistent().show();
      FluentBar.info<void>('Saved', id: 'save').atBottom().persistent().show();
      await tester.pump();
      await tester.pump();

      expect(find.byWidgetPredicate(FluentBarTester.isBar()), findsNWidgets(2));
      expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'upload')), findsOneWidget);
      expect(find.byWidgetPredicate(FluentBarTester.isBar(tag: 'files')), findsOneWidget);
      expect(find.byWidgetPredicate(FluentBarTester.isBar(message: 'Saved')), findsOneWidget);
      expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'upload', message: 'Saved')), findsNothing);
      expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'missing')), findsNothing);
      FluentBarTester.reset();
      await tester.pump();
    });

    testWidgets('does not match a waiting bar', (WidgetTester tester) async {
      await tester.pumpWidget(app());
      FluentBar.info<void>('front', id: 'front').persistent().show();
      FluentBar.info<void>('waiting', id: 'waiting').persistent().show();
      await tester.pump();
      await tester.pump();

      expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'waiting')), findsNothing);
      FluentBarTester.reset();
      await tester.pump();
    });
  });

  group('useStopwatch', () {
    testWidgets('new bars measure time with the given stopwatch until reset', (WidgetTester tester) async {
      await tester.pumpWidget(app());
      int created = 0;
      FluentBarTester.useStopwatch(() {
        created++;
        return clock.stopwatch();
      });

      final FluentBarEntry<void> entry = FluentBar.info<void>('a').withDuration(const Duration(seconds: 2)).show()!;
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      expect(created, greaterThan(0));
      expect(entry.state, FluentBarLifecycleState.dismissed);

      FluentBarTester.reset();
      final int before = created;
      await tester.pumpWidget(app());
      FluentBar.info<void>('b').show();
      await tester.pump();
      expect(created, before);
      FluentBarTester.reset();
      await tester.pump();
    });
  });
}
