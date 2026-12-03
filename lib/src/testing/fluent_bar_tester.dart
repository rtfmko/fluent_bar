import 'package:fluent_bar/src/internal.dart';

/// Helpers for the widget tests of an app that shows bars. Import
/// `package:fluent_bar/testing.dart` in tests only.
///
/// ```dart
/// setUp(FluentBarTester.reset);
///
/// testWidgets('shows a saved bar', (tester) async {
///   await tester.pumpWidget(const MyApp());
///   await tester.tap(find.text('Save'));
///   await tester.pump();
///   expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'saved')), findsOneWidget);
/// });
/// ```
class FluentBarTester {
  FluentBarTester._();

  /// Puts the library back to the state of a fresh app: ends the bars on screen and in the queue
  /// at once (their `onDismiss` runs, as with `FluentBar.closeAll(skipAnimation: true)`), restores the default
  /// config and the default clock, removes the error handlers and analytics listeners, and lets
  /// `FluentBar.initialize` be called again.
  ///
  /// Call it in `setUp` or `tearDown`; a test that pumps a new app after it gets a clean library.
  static void reset() {
    final FluentBarManager manager = FluentBarManager.instance;
    manager.resetForTesting();
    manager.removeAllListenersForTesting();
    FluentBarControllerImpl.stopwatchFactory = Stopwatch.new;
  }

  /// Makes every countdown of the library measure time with [create] instead of a real
  /// [Stopwatch], until [reset].
  ///
  /// With `package:clock` the countdowns follow `fakeAsync` and `withClock`:
  ///
  /// ```dart
  /// FluentBarTester.useStopwatch(() => clock.stopwatch());
  /// ```
  ///
  /// Bars created before the call keep the stopwatch they were created with.
  static void useStopwatch(Stopwatch Function() create) => FluentBarControllerImpl.stopwatchFactory = create;

  /// A predicate for `find.byWidgetPredicate` that matches the widget of a bar: one with [id],
  /// with [tag] among its tags, and with [message]. Left-out arguments match any bar; with none
  /// it matches every bar on screen.
  ///
  /// ```dart
  /// expect(find.byWidgetPredicate(FluentBarTester.isBar(id: 'upload')), findsOneWidget);
  /// expect(find.byWidgetPredicate(FluentBarTester.isBar(tag: 'checkout')), findsNothing);
  /// ```
  static bool Function(Widget widget) isBar({String? id, String? tag, String? message}) => (Widget widget) {
    if (widget is! FluentBarWrapper) return false;
    final FluentBarItem<dynamic> item = widget.entry.item;
    return (id == null || item.id == id) && (tag == null || item.tags.contains(tag)) && (message == null || item.message == message);
  };
}
