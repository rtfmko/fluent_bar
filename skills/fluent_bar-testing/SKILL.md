---
name: fluent_bar-testing
description: Use when writing or fixing widget tests of an app that shows fluent_bar bars (finding a bar on screen, resetting the library between tests, controlling countdown time, or bars that leak between test cases).
---

Version: 1.2.0

# Test an app that uses fluent_bar

## Rules

1. Import the helpers from `package:fluent_bar/testing.dart`, in tests only. `FluentBarTester` is not exported from `package:fluent_bar/fluent_bar.dart`.
2. Call `FluentBarTester.reset()` in `setUp` (or `tearDown`). Do not use `FluentBar.closeAll(skipAnimation: true)` for this. Without a reset, bars, config, error handlers and analytics listeners leak between test cases.
3. Find a bar with `find.byWidgetPredicate(FluentBarTester.isBar(...))`. Do not search for the bar widget class or for private widgets.
4. Pump with explicit durations. A timed bar keeps a countdown, so `pumpAndSettle` can run until the bar is gone or time out. Use `pump()` and `pump(duration)`.
5. A bar appears after a frame. Call `await tester.pump()` after the action that shows it.
6. Do not wrap `FluentBar` calls in try/catch in tests or in the app. Check errors with an error handler (see below).
7. The app under test needs an overlay. Use the real app widget, or build one with `FluentBarScope.builder()`.

## Find a bar

```dart
import 'package:fluent_bar/testing.dart';

setUp(FluentBarTester.reset);

testWidgets('shows a saved bar', (WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  await tester.tap(find.text('Save'));
  await tester.pump();
  expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'saved')), findsOneWidget);
  expect(find.byWidgetPredicate(FluentBarTester.isBar(message: 'Profile saved')), findsOneWidget);
});
```

`isBar({id, tag, message})` matches the widget of a bar with that id, tag and message. An argument left out matches any bar.

## A test app without your own widgets

```dart
testWidgets('a bar appears', (WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(builder: FluentBarScope.builder(), home: const Scaffold()));
  FluentBar.showInfo('Hello', id: 'hello');
  await tester.pump();
  expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'hello')), findsOneWidget);
});
```

## Pump through animations and the countdown

The countdown starts when the entrance animation ends. Pump for the entrance, then for the duration.

```dart
testWidgets('a bar leaves after its duration', (WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(builder: FluentBarScope.builder(), home: const Scaffold()));
  final FluentBarEntry<void>? entry = FluentBar.info<void>('Bye').withId('bye').withDuration(const Duration(seconds: 2)).show();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(entry!.state.isVisible, isTrue);

  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'bye')), findsNothing);
  expect(entry.state.isDismissed, isTrue);
});
```

Check the state with the getters (`isVisible`, `isOnScreen`, `isFinished`, `isDismissed`), not with `==`. To wait for the end of a bar in a test, use `await entry.closed`.

## Control time with package:clock

`FluentBarTester.useStopwatch(() => clock.stopwatch())` makes countdowns measure time with the stopwatch you give. They then follow `fakeAsync` and `withClock`. It lasts until `reset`. Bars created before the call keep their old stopwatch.

```dart
testWidgets('uses the clock', (WidgetTester tester) async {
  FluentBarTester.useStopwatch(() => clock.stopwatch());
  await tester.pumpWidget(MaterialApp(builder: FluentBarScope.builder(), home: const Scaffold()));
  FluentBar.info<void>('Timed').withId('timed').withDuration(const Duration(seconds: 2)).show();
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.pump();
  expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'timed')), findsNothing);
});
```

## Check reported errors

Register a handler in the test. `reset` removes it afterwards.

```dart
testWidgets('reports nothing', (WidgetTester tester) async {
  final List<FluentBarException> reported = <FluentBarException>[];
  FluentBar.addErrorHandler((FluentBarException error, StackTrace stackTrace) => reported.add(error));
  await tester.pumpWidget(MaterialApp(builder: FluentBarScope.builder(), home: const Scaffold()));
  FluentBar.showInfo('Fine');
  await tester.pump();
  expect(reported.where((FluentBarException e) => e.severity.isError), isEmpty);
});
```

## What `reset` does

It ends the bars on screen and in the queue at once (their `onDismiss` runs), restores the default config and clock, removes the error handlers and analytics listeners, and lets `FluentBar.initialize` be called again.

## Common mistakes

| Symptom | Cause and fix |
|---|---|
| Tests leak bars between cases | Add `setUp(FluentBarTester.reset)`. |
| The bar is not found | `pump()` was not called after showing it, or the app has no overlay. |
| `pumpAndSettle` times out | A persistent bar or a running countdown keeps scheduling frames. Pump with durations. |
| Countdown ignores `fakeAsync` | Call `FluentBarTester.useStopwatch(() => clock.stopwatch())` before the bar is created. |

## More

- [Testing in the setup guide](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/setup.md)
- [Troubleshooting](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/troubleshooting.md)
