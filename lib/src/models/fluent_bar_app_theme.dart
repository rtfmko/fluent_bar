import 'package:fluent_bar/src/internal.dart';

/// What the app tells the bars about its own theme.
///
/// The library finds these values by itself in Material, `material_ui`, Cupertino and `cupertino_ui`
/// apps. Give them when it cannot: a theme of your own, or an app where bars look wrong. A field left
/// `null` is still found by the library.
///
/// ```dart
/// MaterialApp(
///   builder: FluentBarScope.builder(
///     appTheme: (context) => FluentBarAppTheme(brightness: Theme.of(context).brightness),
///   ),
/// );
/// ```
@immutable
class FluentBarAppTheme {
  /// The brightness of the app, used by bars whose theme mode is `system`.
  final Brightness? brightness;

  /// The base text style of a bar: the font of the app. The theme of a bar sets the sizes and colors on top of it.
  final TextStyle? textStyle;

  /// The platform whose look is used by [FluentBarThemeStyle.auto].
  final TargetPlatform? platform;

  /// What a screen reader says for the close button; [FluentBarConfig.closeButtonLabel] comes first.
  final String? closeButtonLabel;

  /// Creates the values of the app; everything left out is found by the library.
  const FluentBarAppTheme({this.brightness, this.textStyle, this.platform, this.closeButtonLabel});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FluentBarAppTheme &&
          runtimeType == other.runtimeType &&
          brightness == other.brightness &&
          textStyle == other.textStyle &&
          platform == other.platform &&
          closeButtonLabel == other.closeButtonLabel;

  @override
  int get hashCode => Object.hash(brightness, textStyle, platform, closeButtonLabel);
}
