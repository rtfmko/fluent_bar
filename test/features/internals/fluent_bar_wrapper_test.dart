import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FluentBarWrapper Tests', () {
    const FluentBarConfig dummyConfig = FluentBarConfig();

    testWidgets('should support custom transitionBuilder in appearance', (WidgetTester tester) async {
      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'Custom Transition Message',
        appearance: FluentBarAppearance<dynamic>(
          transitionBuilder: (BuildContext context, Animation<double> animation, Widget child) => ScaleTransition(key: const Key('custom_scale_transition'), scale: animation, child: child),
        ),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      expect(find.text('Custom Transition Message'), findsOneWidget);
      expect(find.byKey(const Key('custom_scale_transition')), findsOneWidget);
    });

    testWidgets('should render custom builder inside appearance when provided', (WidgetTester tester) async {
      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'Ignored Default Message',
        appearance: FluentBarAppearance<dynamic>(
          builder: (BuildContext context, FluentBarEntry<dynamic> entry) => Container(key: const Key('custom_appearance_widget'), child: Text('Custom Content: ${entry.item.message}')),
        ),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('custom_appearance_widget')), findsOneWidget);
      expect(find.text('Custom Content: Ignored Default Message'), findsOneWidget);
    });
  });

  group('FluentBarWrapper Alignment & Default Transitions Tests', () {
    const FluentBarConfig dummyConfig = FluentBarConfig();
    final Map<FluentBarPosition, Alignment> positions = <FluentBarPosition, Alignment>{
      FluentBarPosition.top: Alignment.topCenter,
      FluentBarPosition.bottom: Alignment.bottomCenter,
      FluentBarPosition.centerLeft: Alignment.centerLeft,
      FluentBarPosition.centerRight: Alignment.centerRight,
      FluentBarPosition.center: Alignment.center,
    };

    positions.forEach((FluentBarPosition barPosition, Alignment expectedAlignment) {
      testWidgets('should apply correct alignment for ${barPosition.name}', (WidgetTester tester) async {
        final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
          type: FluentBarType.info,
          message: 'Position ${barPosition.name}',
          behavior: FluentBarBehavior(position: barPosition, useSafeArea: false),
        );
        final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
              ),
            ),
          ),
        );

        expect(find.text('Position ${barPosition.name}'), findsOneWidget);

        final Align alignWidget = tester.widget<Align>(find.byType(Align).first);
        expect(alignWidget.alignment, expectedAlignment);
      });
    });
  });

  group('FluentBarWrapper Error Fallbacks Widget Tests', () {
    const FluentBarConfig dummyConfig = FluentBarConfig();

    testWidgets('should fallback to default transition when custom transitionBuilder throws', (WidgetTester tester) async {
      final List<FluentBarException> errors = <FluentBarException>[];
      void onError(FluentBarException error, StackTrace stackTrace) => errors.add(error);
      FluentBar.addErrorHandler(onError);
      addTearDown(() => FluentBar.removeErrorHandler(onError));

      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'Fallback Transition Message',
        appearance: FluentBarAppearance<dynamic>(transitionBuilder: (BuildContext context, Animation<double> animation, Widget child) => throw Exception('Custom transition builder crash')),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      expect(find.text('Fallback Transition Message'), findsOneWidget);
      expect(find.byType(SlideTransition), findsWidgets);
      expect(find.byType(FadeTransition), findsWidgets);
      expect(errors.map((FluentBarException e) => e.type), contains(FluentBarErrorType.customBuilderTransition));
    });

    testWidgets('should fallback to DefaultFluentBarWidget when custom appearance builder throws', (WidgetTester tester) async {
      final List<FluentBarException> errors = <FluentBarException>[];
      void onError(FluentBarException error, StackTrace stackTrace) => errors.add(error);
      FluentBar.addErrorHandler(onError);
      addTearDown(() => FluentBar.removeErrorHandler(onError));

      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'Fallback Content Message',
        appearance: FluentBarAppearance<dynamic>(builder: (BuildContext context, FluentBarEntry<dynamic> entry) => throw Exception('Custom appearance builder crash')),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      expect(find.text('Fallback Content Message'), findsOneWidget);
      expect(find.byWidgetPredicate((Widget widget) => widget is DefaultFluentBarWidget), findsOneWidget);
      expect(errors.map((FluentBarException e) => e.type), contains(FluentBarErrorType.customBuilderAppearance));
    });
  });

  group('FluentBarWrapper placement', () {
    const FluentBarConfig dummyConfig = FluentBarConfig();

    testWidgets('should bypass animations when disableAnimations is true', (WidgetTester tester) async {
      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'No Animations',
        appearance: FluentBarAppearance<void>(disableAnimations: true, builder: (BuildContext context, FluentBarEntry<dynamic> entry) => Text(entry.currentItem.message)),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      expect(find.text('No Animations'), findsOneWidget);

      final Finder wrapperFinder = find.byType(FluentBarWrapper<dynamic>);

      expect(find.descendant(of: wrapperFinder, matching: find.byType(FadeTransition)), findsNothing);
    });

    testWidgets('should use positionBuilder if provided in behavior', (WidgetTester tester) async {
      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'Custom Position Builder',
        behavior: FluentBarBehavior(
          positionBuilder: (BuildContext context, Widget child) => Positioned(key: const Key('custom_position_builder'), top: 100, child: child),
        ),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('custom_position_builder')), findsOneWidget);
      expect(find.byType(Align), findsNothing);
    });
  });

  group('FluentBarWrapper effects', () {
    const FluentBarConfig dummyConfig = FluentBarConfig();

    testWidgets('an effect requested before the wrapper is built is taken once', (WidgetTester tester) async {
      final FluentBarControllerImpl<dynamic> controller = FluentBarControllerImpl<dynamic>(FluentBarItem<dynamic>(type: FluentBarType.info, message: 'Latest Effect Init Test'));

      controller.shake(intensity: 5.0, duration: const Duration(milliseconds: 300));

      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: controller.itemNotifier.value, controller: controller);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      expect(find.text('Latest Effect Init Test'), findsOneWidget);
      expect(controller.latestEffect, isNull);

      await tester.pumpAndSettle();
    });
  });

  group('FluentBarWrapper Tap & Callback Tests', () {
    const FluentBarConfig dummyConfig = FluentBarConfig();

    testWidgets('should invoke onTap callback and pass payload on default widget tap', (WidgetTester tester) async {
      bool wasTapped = false;
      dynamic tappedPayload;

      final FluentBarItem<String> item = FluentBarItem<String>(
        type: FluentBarType.info,
        message: 'Tap Default Test',
        payload: 'test_payload_123',
        callbacks: FluentBarCallbacks<String>(
          onTap: (String? payload) {
            wasTapped = true;
            tappedPayload = payload;
          },
        ),
      );
      final FluentBarEntry<String> entry = FluentBarEntry<String>(item: item);
      entry.internalController.changeState(FluentBarLifecycleState.visible);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<String>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Tap Default Test'), findsOneWidget);

      await tester.tap(find.text('Tap Default Test'));
      await tester.pump();

      expect(wasTapped, isTrue);
      expect(tappedPayload, equals('test_payload_123'));
    });

    testWidgets('should invoke onTap callback when using custom appearance builder', (WidgetTester tester) async {
      bool wasTapped = false;

      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'Custom Builder Tap',
        appearance: FluentBarAppearance<dynamic>(
          builder: (BuildContext context, FluentBarEntry<dynamic> entry) => Container(key: const Key('custom_tap_container'), child: Text('Custom Content: ${entry.item.message}')),
        ),
        callbacks: FluentBarCallbacks<dynamic>(
          onTap: (_) {
            wasTapped = true;
          },
        ),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);
      entry.internalController.changeState(FluentBarLifecycleState.visible);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('custom_tap_container')), findsOneWidget);

      await tester.tap(find.byKey(const Key('custom_tap_container')));
      await tester.pump();

      expect(wasTapped, isTrue);
    });

    testWidgets('should catch exceptions thrown inside onTap callback without crashing', (WidgetTester tester) async {
      final FluentBarItem<dynamic> item = FluentBarItem<dynamic>(
        type: FluentBarType.info,
        message: 'Exception Tap Test',
        callbacks: FluentBarCallbacks<dynamic>(
          onTap: (_) {
            throw Exception('Simulated onTap crash inside callback');
          },
        ),
      );
      final FluentBarEntry<dynamic> entry = FluentBarEntry<dynamic>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: <Widget>[FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig)],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Exception Tap Test'), findsOneWidget);

      await tester.tap(find.text('Exception Tap Test'));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Exception Tap Test'), findsOneWidget);
    });
  });

  group('Swipe & Dismissible Behavior', () {
    const FluentBarConfig dummyConfig = FluentBarConfig();

    testWidgets('should render without Dismissible when swipe is disabled', (WidgetTester tester) async {
      final FluentBarItem<void> item = FluentBarItem<void>(type: FluentBarType.info, message: 'No swipe test', behavior: const FluentBarBehavior(isSwipeEnabled: false));
      final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig),
          ),
        ),
      );

      expect(find.byType(Dismissible), findsNothing);
      expect(find.text('No swipe test'), findsOneWidget);
    });

    testWidgets('should close controller with swipe reason when dismissed', (WidgetTester tester) async {
      final FluentBarItem<void> item = FluentBarItem<void>(
        type: FluentBarType.info,
        message: 'Swipe to dismiss test',
        behavior: const FluentBarBehavior(isSwipeEnabled: true, dismissDirection: DismissDirection.horizontal),
      );
      final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);

      entry.internalController.changeState(FluentBarLifecycleState.visible);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FluentBarWrapper<dynamic>(entry: entry, config: dummyConfig),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Swipe to dismiss test'), findsOneWidget);

      await tester.drag(find.text('Swipe to dismiss test'), const Offset(500.0, 0.0));
      await tester.pumpAndSettle();

      expect(entry.controller.stateNotifier.value, FluentBarLifecycleState.dismissed);
    });
  });
}
