import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DefaultFluentBarWidget Tests', () {
    const FluentBarConfig defaultConfig = FluentBarConfig();

    group('Progress State & Layout Positions', () {
      testWidgets('should execute custom progress builder when provided', (WidgetTester tester) async {
        final FluentBarItem<void> item = FluentBarItem<void>(
          type: FluentBarType.info,
          message: 'Custom progress',
          progressState: const FluentBarProgressState.value(0.5),
          appearance: FluentBarAppearance<void>(
            progressTheme: FluentBarProgressTheme(
              progressBuilder: (BuildContext context, ValueListenable<FluentBarProgressState?> notifier) {
                return const Text('CustomProgressWidget');
              },
            ),
          ),
        );
        final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DefaultFluentBarWidget<dynamic>(entry: entry, config: defaultConfig),
            ),
          ),
        );

        expect(find.text('CustomProgressWidget'), findsOneWidget);
      });

      testWidgets('should handle exception thrown by custom progress builder gracefully', (WidgetTester tester) async {
        final List<FluentBarException> errors = <FluentBarException>[];
        void onError(FluentBarException error, StackTrace stackTrace) => errors.add(error);
        FluentBar.addErrorHandler(onError);
        addTearDown(() => FluentBar.removeErrorHandler(onError));

        final FluentBarItem<void> item = FluentBarItem<void>(
          type: FluentBarType.info,
          message: 'Error progress',
          progressState: const FluentBarProgressState.value(0.5),
          appearance: FluentBarAppearance<void>(
            progressTheme: FluentBarProgressTheme(
              progressBuilder: (BuildContext context, ValueListenable<FluentBarProgressState?> notifier) {
                throw Exception('Custom progress builder error');
              },
            ),
          ),
        );
        final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DefaultFluentBarWidget<dynamic>(entry: entry, config: defaultConfig),
            ),
          ),
        );

        expect(find.byType(FluentBarTaskProgressWidget), findsOneWidget);
        expect(errors.map((FluentBarException e) => e.type), contains(FluentBarErrorType.customProgressBuilder));
      });
    });

    group('Icons & Duration Progress Bar', () {
      testWidgets('should render custom item icon when specified', (WidgetTester tester) async {
        final FluentBarItem<void> item = FluentBarItem<void>(
          type: FluentBarType.info,
          message: 'Custom Icon Test',
          appearance: const FluentBarAppearance<void>(icon: Icon(Icons.star, key: Key('custom_icon_key'))),
        );
        final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DefaultFluentBarWidget<dynamic>(entry: entry, config: defaultConfig),
            ),
          ),
        );

        expect(find.byKey(const Key('custom_icon_key')), findsOneWidget);
      });
    });

    group('Callbacks & Action Buttons', () {
      testWidgets('should render action using custom child widget', (WidgetTester tester) async {
        bool actionPressed = false;
        final FluentBarItem<void> item = FluentBarItem<void>(
          type: FluentBarType.info,
          message: 'Action with custom child',
          action: FluentBarAction<void>(
            child: const Text('CUSTOM_BTN'),
            onPressed: (FluentBarController<void> controller, void payload) {
              actionPressed = true;
            },
          ),
        );
        final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);
        entry.internalController.changeState(FluentBarLifecycleState.visible);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DefaultFluentBarWidget<dynamic>(entry: entry, config: defaultConfig),
            ),
          ),
        );

        expect(find.text('CUSTOM_BTN'), findsOneWidget);
        expect(find.byType(FluentBarRingIndicator), findsNothing);

        await tester.tap(find.text('CUSTOM_BTN'));
        await tester.pump();

        expect(actionPressed, isTrue);
      });

      testWidgets('should render action using label when child is null', (WidgetTester tester) async {
        final FluentBarItem<void> item = FluentBarItem<void>(
          type: FluentBarType.info,
          message: 'Action with label',
          action: const FluentBarAction<void>(label: 'LABEL_BTN'),
        );
        final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DefaultFluentBarWidget<dynamic>(entry: entry, config: defaultConfig),
            ),
          ),
        );

        expect(find.text('LABEL_BTN'), findsOneWidget);
      });

      testWidgets('should handle exception thrown by custom action builder gracefully', (WidgetTester tester) async {
        final List<FluentBarException> errors = <FluentBarException>[];
        void onError(FluentBarException error, StackTrace stackTrace) => errors.add(error);
        FluentBar.addErrorHandler(onError);
        addTearDown(() => FluentBar.removeErrorHandler(onError));

        final FluentBarItem<void> item = FluentBarItem<void>(
          type: FluentBarType.info,
          message: 'Action builder error test',
          action: FluentBarAction<void>(
            builder: (BuildContext context, FluentBarController<void> controller, FluentBarType type, FluentBarThemeMode themeMode) => throw Exception('Custom action builder crash'),
          ),
        );
        final FluentBarEntry<void> entry = FluentBarEntry<void>(item: item);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DefaultFluentBarWidget<dynamic>(entry: entry, config: defaultConfig),
            ),
          ),
        );

        expect(find.text('Action builder error test'), findsOneWidget);
        expect(errors.map((FluentBarException e) => e.type), contains(FluentBarErrorType.customButtonBuilder));
      });
    });
  });
}
