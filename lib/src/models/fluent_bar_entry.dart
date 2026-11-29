import 'package:fluent_bar/src/internal.dart';

/// A bar that was shown or queued: its current content and its controller.
///
/// Returned by every `show` call and by `FluentBar.find`.
///
/// ```dart
/// final FluentBarEntry<void>? entry = FluentBar.info<void>('Saving').persistent().show();
/// entry?.update(message: 'Saved');
/// entry?.close();
/// ```
class FluentBarEntry<T> {
  static int _nextSequence = 0;

  /// Changes and closes the bar.
  final FluentBarController<T> controller;

  /// The creation order of the entry; breaks ties between bars of the same priority.
  final int sequence;

  /// Creates an entry for [item]. Used by the library; apps get entries from `show()`.
  @internal
  FluentBarEntry({required FluentBarItem<T> item, FluentBarController<T>? controller, int? sequence})
    : controller = controller ?? FluentBarControllerImpl<T>(item),
      sequence = sequence ?? _nextSequence++;

  /// The current content of the bar: after `updateContent`, `updateProgress`, a duplicate merge and
  /// so on, the new values are already here.
  FluentBarItem<T> get item => controller.itemNotifier.value;

  /// Completes when the bar has ended, with the reason: closed by the user or the code, timed out,
  /// replaced, or dropped from the queue. Completes once, after `onDismiss`, and also for a bar
  /// that never reached the screen. A bar moved to another region has not ended.
  ///
  /// ```dart
  /// final entry = FluentBar.info<void>('Deleted').withAction('Undo', onPressed: (_, _) => restore()).show();
  /// if (entry != null && await entry.closed != FluentBarDismissReason.actionButton) deleteForGood();
  /// ```
  Future<FluentBarDismissReason> get closed => (controller as FluentBarInternalController<T>).closed;

  /// Where the bar is in its life: queued, showing, visible, hiding or dismissed. The same as
  /// `controller.stateNotifier.value`; listen to that notifier to follow the changes.
  FluentBarLifecycleState get state => controller.stateNotifier.value;

  /// The id of the bar, or `null` when it has none.
  String? get id => item.id;

  /// Whether the bar is on screen: appearing, visible or leaving.
  bool get isOnScreen => state.isOnScreen;

  /// The position the bar is shown at: its own, else the one of its type, else the one of the config.
  FluentBarPosition get position => resolvePosition(FluentBarManager.instance.config);

  /// The priority of the bar in the queue: its own, else the one of its type (after `typeOverrides`).
  FluentBarPriority get priority => resolvePriority(FluentBarManager.instance.config);

  /// The widget of the bar with the real `T`.
  ///
  /// The manager keeps entries as `FluentBarEntry<dynamic>`. A wrapper created from there would
  /// get `T = dynamic`, and reading typed callbacks and builders (`onTap`, `onPressed`,
  /// `builder`...) would fail a type check. An instance method knows the real `T`.
  @internal
  Widget buildWidget(FluentBarConfig config) => FluentBarWrapper<T>(entry: this, config: config);
}
