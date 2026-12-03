import 'package:fluent_bar/src/internal.dart';

/// The action button of a bar.
///
/// ```dart
/// FluentBar.info('Message archived').copyWith(
///   action: FluentBarAction(
///     label: 'Undo',
///     closeOnAction: false,
///     onPressed: (controller, payload) async => restore(),
///   ),
/// ).show();
/// ```
class FluentBarAction<T> {
  /// The text of the button.
  final String? label;

  /// A widget shown instead of [label].
  final Widget? child;

  /// What this button is called in analytics: a stable key such as `undo`, unlike [label],
  /// which is translated. `withCancelButton` sets `cancel`, a Retry button sets `retry`.
  /// Sent as `action_name` by `FluentBarAnalyticsPayload.toFlatMap`.
  final String? analyticsName;

  /// Whether pressing the button closes the bar.
  final bool closeOnAction;

  /// Whether the button goes away by itself when the progress of the bar ends, whatever the
  /// outcome. For buttons that make sense only while a task runs: Cancel, Pause.
  final bool removeWhenProgressEnds;

  /// Called when the button is pressed. While an async handler runs, the button shows a loader.
  final FutureOr<void> Function(FluentBarController<T> controller, T? payload)? onPressed;

  /// Draws the action area with a custom widget instead of the default button.
  final Widget Function(BuildContext context, FluentBarController<T> controller, FluentBarType type, FluentBarThemeMode themeMode)? builder;

  /// How many lines the label may take.
  final int? maxLines;

  /// How a label that does not fit is cut.
  final TextOverflow? overflow;

  /// A second press within this time is ignored.
  final Duration throttleDuration;

  /// The color of the loader shown while the handler runs.
  final Color? loaderColor;

  /// A widget shown instead of the default loader.
  final Widget? loadingWidget;

  /// Creates an action button.
  const FluentBarAction({
    this.label,
    this.child,
    this.closeOnAction = true,
    this.removeWhenProgressEnds = false,
    this.analyticsName,
    this.onPressed,
    this.builder,
    int? maxLines,
    @Deprecated('Use maxLines instead') int? maxActionLines,
    TextOverflow? overflow,
    @Deprecated('Use overflow instead') TextOverflow? actionOverflow,
    this.throttleDuration = const Duration(milliseconds: 400),
    Color? loaderColor,
    @Deprecated('Use loaderColor instead') Color? actionLoaderColor,
    Widget? loadingWidget,
    @Deprecated('Use loadingWidget instead') Widget? actionLoadingWidget,
  }) : maxLines = maxLines ?? maxActionLines,
       overflow = overflow ?? actionOverflow,
       loaderColor = loaderColor ?? actionLoaderColor,
       loadingWidget = loadingWidget ?? actionLoadingWidget;

  /// Deprecated: use [maxLines].
  @Deprecated('Use maxLines instead')
  int? get maxActionLines => maxLines;

  /// Deprecated: use [overflow].
  @Deprecated('Use overflow instead')
  TextOverflow? get actionOverflow => overflow;

  /// Deprecated: use [loaderColor].
  @Deprecated('Use loaderColor instead')
  Color? get actionLoaderColor => loaderColor;

  /// Deprecated: use [loadingWidget].
  @Deprecated('Use loadingWidget instead')
  Widget? get actionLoadingWidget => loadingWidget;

  /// A copy with the given fields replaced; `null` keeps a field.
  FluentBarAction<T> copyWith({
    String? label,
    Widget? child,
    bool? closeOnAction,
    bool? removeWhenProgressEnds,
    String? analyticsName,
    FutureOr<void> Function(FluentBarController<T> controller, T? payload)? onPressed,
    Widget Function(BuildContext context, FluentBarController<T> controller, FluentBarType type, FluentBarThemeMode themeMode)? builder,
    int? maxLines,
    @Deprecated('Use maxLines instead') int? maxActionLines,
    TextOverflow? overflow,
    @Deprecated('Use overflow instead') TextOverflow? actionOverflow,
    Duration? throttleDuration,
    Color? loaderColor,
    @Deprecated('Use loaderColor instead') Color? actionLoaderColor,
    Widget? loadingWidget,
    @Deprecated('Use loadingWidget instead') Widget? actionLoadingWidget,
  }) => FluentBarAction<T>(
    label: label ?? this.label,
    child: child ?? this.child,
    closeOnAction: closeOnAction ?? this.closeOnAction,
    removeWhenProgressEnds: removeWhenProgressEnds ?? this.removeWhenProgressEnds,
    analyticsName: analyticsName ?? this.analyticsName,
    onPressed: onPressed ?? this.onPressed,
    builder: builder ?? this.builder,
    maxLines: maxLines ?? maxActionLines ?? this.maxLines,
    overflow: overflow ?? actionOverflow ?? this.overflow,
    throttleDuration: throttleDuration ?? this.throttleDuration,
    loaderColor: loaderColor ?? actionLoaderColor ?? this.loaderColor,
    loadingWidget: loadingWidget ?? actionLoadingWidget ?? this.loadingWidget,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FluentBarAction &&
          runtimeType == other.runtimeType &&
          label == other.label &&
          closeOnAction == other.closeOnAction &&
          maxLines == other.maxLines &&
          overflow == other.overflow &&
          removeWhenProgressEnds == other.removeWhenProgressEnds &&
          analyticsName == other.analyticsName &&
          throttleDuration == other.throttleDuration &&
          loaderColor == other.loaderColor;

  @override
  int get hashCode => Object.hash(label, closeOnAction, removeWhenProgressEnds, analyticsName, maxLines, overflow, throttleDuration, loaderColor);
}

/// Deprecated: use [FluentBarAction]. The action button of a bar.
@Deprecated('Use FluentBarAction instead')
typedef FluentBarActions<T> = FluentBarAction<T>;
