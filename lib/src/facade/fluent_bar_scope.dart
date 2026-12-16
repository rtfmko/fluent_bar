import 'package:fluent_bar/src/internal.dart';

/// Hosts the overlay in which bars are shown, above the navigator.
///
/// Bars then survive route changes and need no `BuildContext`.
///
/// The app needs one scope, at the top. A scope inside another one is reported once as a warning
/// ([FluentBarErrorType.initialization]) and does nothing: it shows its child, and the outer scope
/// keeps the overlay and the config.
///
/// ```dart
/// MaterialApp(
///   builder: FluentBarScope.builder(),
///   home: const HomePage(),
/// );
/// ```
class FluentBarScope extends StatefulWidget {
  /// The app below the bars.
  final Widget child;

  /// The global config to apply; `null` keeps the current one.
  final FluentBarConfig? config;

  /// Gives the bars the theme of the app, for an app whose theme the library cannot find by itself.
  ///
  /// It runs when the scope builds and can depend on inherited widgets; the bars rebuild only when the
  /// result changes. When it throws, the error is reported and the library finds the values by itself.
  ///
  /// ```dart
  /// FluentBarScope(
  ///   appTheme: (context) => FluentBarAppTheme(brightness: Theme.of(context).brightness),
  ///   child: const HomePage(),
  /// );
  /// ```
  final FluentBarAppTheme Function(BuildContext context)? appTheme;

  /// Creates a scope around [child].
  const FluentBarScope({super.key, required this.child, this.config, this.appTheme});

  /// A builder for `MaterialApp.builder` or `CupertinoApp.builder`.
  ///
  /// ```dart
  /// MaterialApp(builder: FluentBarScope.builder(config: const FluentBarConfig()));
  /// ```
  static TransitionBuilder builder({FluentBarConfig? config, FluentBarAppTheme Function(BuildContext context)? appTheme}) =>
      (BuildContext context, Widget? child) => FluentBarScope(config: config, appTheme: appTheme, child: child ?? const SizedBox.shrink());

  @override
  State<FluentBarScope> createState() => _FluentBarScopeState();
}

/// Marks the subtree of a scope, so that a scope inside it can tell it is nested.
class _FluentBarScopeMarker extends InheritedWidget {
  const _FluentBarScopeMarker({required super.child});

  @override
  bool updateShouldNotify(_FluentBarScopeMarker oldWidget) => false;
}

class _FluentBarScopeState extends State<FluentBarScope> {
  final GlobalKey<OverlayState> _scopeOverlayKey = GlobalKey<OverlayState>();
  late final OverlayEntry _childEntry;

  /// One widget for the life of the scope: a new one would rebuild every bar whenever the app rebuilds.
  late final Widget _overlay;

  /// Another scope is above this one: this one only passes its child through.
  bool _isNested = false;

  @override
  void initState() {
    super.initState();
    _isNested = context.getElementForInheritedWidgetOfExactType<_FluentBarScopeMarker>() != null;
    if (_isNested) {
      FluentBarErrorHandler.instance.handle(
        StateError('FluentBar: a FluentBarScope inside another FluentBarScope does nothing; the outer one shows the bars. Keep one scope, at the top of the app.'),
        FluentBarErrorType.initialization,
        StackTrace.current,
        FluentBarErrorSeverity.warning,
      );
      return;
    }

    _childEntry = OverlayEntry(builder: (BuildContext context) => widget.child);
    _overlay = Overlay(key: _scopeOverlayKey, initialEntries: <OverlayEntry>[_childEntry]);

    final FluentBarManager manager = FluentBarManager.instance;
    if (!manager.isInitialized) {
      // Without its own config the scope keeps the one already in the manager: it may have been set
      // with FluentBar.updateConfig before runApp and must not be overwritten with defaults.
      manager.initialize(widget.config ?? manager.config);
    } else if (widget.config != null) {
      _applyConfig(widget.config!);
    }

    manager.registerScopeOverlayKey(_scopeOverlayKey);
  }

  @override
  void didUpdateWidget(covariant FluentBarScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isNested) return;

    // A parent that rebuilds creates the config again: an equal one is not a change. Functions
    // written inline are new on every build: only they are taken then, so the values changed
    // with patchConfig stay.
    final FluentBarConfig? newConfig = widget.config;
    final FluentBarConfig? oldConfig = oldWidget.config;
    if (newConfig != null && (oldConfig == null || newConfig != oldConfig)) {
      _applyConfig(newConfig);
    } else if (newConfig != null && oldConfig != null && !newConfig.hasSameFunctionsAs(oldConfig)) {
      _applyConfig(newConfig, functionsOnly: true);
    } else if (newConfig != null && oldConfig != null && !newConfig.hasSameDebugLogAs(oldConfig)) {
      // Only the printing changed: the rest of the current config, patches included, stays.
      FluentBarManager.instance.updateDebugLog(newConfig);
    }

    if (widget.child != oldWidget.child) {
      _childEntry.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    if (_isNested) {
      super.dispose();
      return;
    }
    FluentBarManager.instance.unregisterScopeOverlayKey(_scopeOverlayKey);
    // The child Overlay is already disposed here (descendants go before the parent); remove() only
    // detaches the entry from it, and without that dispose() fails an assert.
    _childEntry
      ..remove()
      ..dispose();
    super.dispose();
  }

  /// A config change notifies listeners and may show or close bars, which is not allowed while
  /// the tree is being built (this is called from initState / didUpdateWidget), so it waits for the frame to end.
  void _applyConfig(FluentBarConfig config, {bool functionsOnly = false}) {
    // Outside a frame (for example on the first mount) one must be requested, or the callback never runs.
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The config may have changed again during the frame: apply only the current one.
      final FluentBarConfig? current = widget.config;
      if (mounted && current != null && (identical(current, config) || (current == config && current.hasSameFunctionsAs(config)))) {
        final FluentBarManager manager = FluentBarManager.instance;
        manager.updateConfig(functionsOnly ? manager.config.withFunctionsOf(current) : current);
      }
    });
  }

  @override
  Widget build(BuildContext context) => _isNested
      ? widget.child
      : _FluentBarScopeMarker(
          child: FluentBarAppThemeProvider(
            // Without a function of its own the scope passes on what a provider above it gives.
            appTheme: widget.appTheme ?? FluentBarInheritedAppTheme.of,
            child: Directionality(textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr, child: _overlay),
          ),
        );
}
