import 'package:fluent_bar/src/internal.dart';

/// Gives the bars below it the theme of the app.
///
/// [FluentBarScope] does this with its own `appTheme`. Use this widget in an app without a scope, in
/// `MaterialApp.builder` (or `CupertinoApp.builder`, `WidgetsApp.builder`), so that it is above the navigator:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => FluentBarAppThemeProvider(
///     appTheme: (context) => FluentBarAppTheme(brightness: Theme.of(context).brightness),
///     child: child!,
///   ),
/// );
/// ```
///
/// [appTheme] runs when this widget builds and can depend on inherited widgets. The bars rebuild only
/// when the result changes.
class FluentBarAppThemeProvider extends StatefulWidget {
  /// Reads the theme of the app. When it throws, the error is reported and the library finds the values by itself.
  final FluentBarAppTheme Function(BuildContext context) appTheme;

  /// The app below.
  final Widget child;

  /// Creates a provider of [appTheme] for the bars in [child].
  const FluentBarAppThemeProvider({super.key, required this.appTheme, required this.child});

  @override
  State<FluentBarAppThemeProvider> createState() => _FluentBarAppThemeProviderState();
}

class _FluentBarAppThemeProviderState extends State<FluentBarAppThemeProvider> {
  /// A broken function is called on every build; it is reported once until it works again.
  bool _isReported = false;

  FluentBarAppTheme _read(BuildContext context) {
    try {
      final FluentBarAppTheme theme = widget.appTheme(context);
      _isReported = false;
      return theme;
    } catch (e, st) {
      if (!_isReported) {
        _isReported = true;
        FluentBarErrorHandler.instance.handle(e, FluentBarErrorType.fluentBarTheme, st, null, 'appTheme');
      }
      return const FluentBarAppTheme();
    }
  }

  @override
  Widget build(BuildContext context) => FluentBarInheritedAppTheme(theme: _read(context), child: widget.child);
}

/// Carries a [FluentBarAppTheme] down to the bars.
class FluentBarInheritedAppTheme extends InheritedWidget {
  /// The values given by the app.
  final FluentBarAppTheme theme;

  /// Creates the carrier of [theme].
  const FluentBarInheritedAppTheme({super.key, required this.theme, required super.child});

  /// The values given by the app above [context]; none without a provider.
  static FluentBarAppTheme of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<FluentBarInheritedAppTheme>()?.theme ?? const FluentBarAppTheme();

  @override
  bool updateShouldNotify(FluentBarInheritedAppTheme oldWidget) => theme != oldWidget.theme;
}
