import 'package:fluent_bar/src/internal.dart';

/// The colors of the built-in themes.
class FluentBarColors {
  FluentBarColors._();

  /// No color.
  static const Color transparent = Color(0x00000000);

  /// Black.
  static const Color black = Color(0xFF000000);

  /// Black at 87 %.
  static const Color black87 = Color(0xDD000000);

  /// Black at 54 %.
  static const Color black54 = Color(0x8A000000);

  /// Black at 26 %.
  static const Color black26 = Color(0x42000000);

  /// White.
  static const Color white = Color(0xFFFFFFFF);

  /// White at 70 %.
  static const Color white70 = Color(0xB3FFFFFF);

  /// The grey of iOS.
  static const Color systemGrey = Color(0xFF8E8E93);

  /// The lighter grey of iOS.
  static const Color systemGrey2 = Color(0xFFAEAEB2);

  /// The lightest grey of iOS.
  static Color systemGrey6({required bool dark}) => dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);

  /// The accent of iOS.
  static Color activeBlue({required bool dark}) => dark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);

  /// The text of iOS.
  static Color label({required bool dark}) => dark ? white : black;

  /// The secondary text of iOS.
  static Color secondaryLabel({required bool dark}) => dark ? const Color(0x99EBEBF5) : const Color(0x993C3C43);

  /// The background of iOS.
  static Color systemBackground({required bool dark}) => dark ? black : white;
}

/// The icons of the built-in themes: glyphs of the Material font of the app and of the `cupertino_icons` package.
class FluentBarIcons {
  FluentBarIcons._();

  /// A cross.
  static const IconData close = IconData(0xf647, fontFamily: 'MaterialIcons');

  /// A filled check mark.
  static const IconData check = IconData(0xe159, fontFamily: 'MaterialIcons');

  /// The icon of a success.
  static const IconData success = IconData(0xe15a, fontFamily: 'MaterialIcons');

  /// The icon of an error.
  static const IconData error = IconData(0xe238, fontFamily: 'MaterialIcons');

  /// The icon of a warning.
  static const IconData warning = IconData(0xf02a0, fontFamily: 'MaterialIcons');

  /// The icon of an information.
  static const IconData info = IconData(0xe33d, fontFamily: 'MaterialIcons');

  /// A cross in the style of iOS.
  static const IconData cupertinoClose = IconData(0xf404, fontFamily: 'CupertinoIcons', fontPackage: 'cupertino_icons');

  /// The icon of a success in the style of iOS.
  static const IconData cupertinoSuccess = IconData(0xf3fe, fontFamily: 'CupertinoIcons', fontPackage: 'cupertino_icons');

  /// The icon of an error in the style of iOS.
  static const IconData cupertinoError = IconData(0xf36e, fontFamily: 'CupertinoIcons', fontPackage: 'cupertino_icons');

  /// The icon of a warning in the style of iOS.
  static const IconData cupertinoWarning = IconData(0xf660, fontFamily: 'CupertinoIcons', fontPackage: 'cupertino_icons');

  /// The icon of an information in the style of iOS.
  static const IconData cupertinoInfo = IconData(0xf44c, fontFamily: 'CupertinoIcons', fontPackage: 'cupertino_icons');
}
