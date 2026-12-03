// The themes of Material, material_ui, Cupertino and cupertino_ui are unrelated types with the same
// members. They are read without the types, so the library depends on none of these packages.
// ignore_for_file: avoid_dynamic_calls
import 'package:fluent_bar/src/internal.dart';

/// The languages whose texts Material sets with its `dense` and `tall` geometry.
const Set<String> _denseLanguages = <String>{'bo', 'hi', 'ja', 'km', 'ko', 'mr', 'ta', 'zh'};
const Set<String> _tallLanguages = <String>{'ar', 'bn', 'fa', 'gu', 'kn', 'lo', 'ml', 'my', 'ne', 'or', 'pa', 'ps', 'te', 'th', 'ug', 'ur'};

/// The body text of an app without a Material theme.
const TextStyle _bodyStyle = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w400,
  letterSpacing: 0.25,
  height: 1.43,
  textBaseline: TextBaseline.alphabetic,
  leadingDistribution: TextLeadingDistribution.even,
);

/// Reads the theme of the app around a bar: what the app gave with [FluentBarAppTheme], then the nearest theme
/// above, Material or Cupertino, of the Flutter SDK or of the standalone packages, then the system.
///
/// Every method registers a dependency, so a bar rebuilds when the theme changes.
class FluentBarAppLook {
  FluentBarAppLook._();

  /// The brightness of the app; `null` when nothing around [context] knows it.
  static Brightness? brightnessOf(BuildContext context) => FluentBarInheritedAppTheme.of(context).brightness ?? _themeBrightness(context) ?? MediaQuery.maybePlatformBrightnessOf(context);

  /// The platform the app looks like.
  static TargetPlatform platformOf(BuildContext context) =>
      FluentBarInheritedAppTheme.of(context).platform ?? _read<TargetPlatform>(() => _materialTheme(context)?.platform as Object?) ?? defaultTargetPlatform;

  /// The base text style of the app: the body text of its Material theme, or the system font without one.
  static TextStyle textStyleOf(BuildContext context) => _themeTextStyle(context).merge(FluentBarInheritedAppTheme.of(context).textStyle);

  static TextStyle _themeTextStyle(BuildContext context) {
    final dynamic theme = _materialTheme(context);
    final TextStyle? body = _read<TextStyle>(() => theme?.textTheme.bodyMedium as Object?);
    if (body != null) return (_geometry(context, theme) ?? _bodyStyle).merge(body);

    final bool isDark = brightnessOf(context) == Brightness.dark;
    // The colors Material gives the body text here: from a Cupertino theme in a Cupertino app, the
    // default ones in an app without any theme.
    final Color color = _hasTheme(context) ? (isDark ? const Color(0xFFE2E2E9) : const Color(0xFF1A1B20)) : (isDark ? const Color(0xFFE6E0E9) : const Color(0xFF1D1B20));
    return _bodyStyle.merge(_systemFont()).copyWith(color: color);
  }

  /// Whether there is a theme of the app above [context]; a Material one is found before this is asked.
  static bool _hasTheme(BuildContext context) {
    bool found = false;
    context.visitAncestorElements((Element element) {
      found = _themeData(element) != null;
      return !found;
    });
    return found;
  }

  static TextStyle? _geometry(BuildContext context, dynamic theme) {
    final String? language = Localizations.maybeLocaleOf(context)?.languageCode;
    return _read<TextStyle>(() {
      final dynamic typography = theme.typography;
      final dynamic texts = _denseLanguages.contains(language)
          ? typography.dense
          : _tallLanguages.contains(language)
          ? typography.tall
          : typography.englishLike;
      return texts.bodyMedium as Object?;
    });
  }

  static TextStyle _systemFont() => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => const TextStyle(fontFamily: 'CupertinoSystemText'),
    TargetPlatform.macOS => const TextStyle(fontFamily: '.AppleSystemUIFont'),
    TargetPlatform.windows => const TextStyle(fontFamily: 'Segoe UI'),
    TargetPlatform.linux => const TextStyle(fontFamily: 'Roboto', fontFamilyFallback: <String>['Ubuntu', 'Adwaita Sans', 'Cantarell', 'DejaVu Sans', 'Liberation Sans', 'Arial']),
    TargetPlatform.android || TargetPlatform.fuchsia => const TextStyle(fontFamily: 'Roboto'),
  };

  /// The data of the nearest Material theme, or `null`.
  static dynamic _materialTheme(BuildContext context) {
    Object? found;
    context.visitAncestorElements((Element element) {
      final Object? data = _themeData(element);
      if (data == null || !_isMaterial(data)) return true;
      context.dependOnInheritedElement(element as InheritedElement);
      found = data;
      return false;
    });
    return found;
  }

  /// The brightness of the theme the app was given.
  ///
  /// A Material `Theme` puts a Cupertino theme right below itself: the one above it, or one made from
  /// its own colors. That one says nothing new and is skipped. A Cupertino theme set by the app wins over
  /// a Material theme inside it, as it does for the Cupertino widgets of Flutter.
  static Brightness? _themeBrightness(BuildContext context) {
    Element? material;
    Brightness? brightness;
    context.visitAncestorElements((Element element) {
      final Object? data = _themeData(element);
      if (data == null) return true;

      if (_isMaterial(data)) {
        if (material == null) {
          material = element;
          context.dependOnInheritedElement(element as InheritedElement);
          brightness = _read<Brightness>(() => (data as dynamic).brightness as Object?);
        }
        return true;
      }

      if (_isBelowMaterial(element)) return true;
      // Also a theme without a brightness: it may get one later.
      context.dependOnInheritedElement(element as InheritedElement);
      final Brightness? own = _read<Brightness>(() => (data as dynamic).brightness as Object?);
      if (own == null) return true;
      brightness = own;
      return false;
    });
    return brightness;
  }

  /// Whether the Cupertino theme of [element] was put there by a Material theme: they are two elements apart.
  static bool _isBelowMaterial(Element element) {
    bool isBelow = false;
    int distance = 0;
    element.visitAncestorElements((Element ancestor) {
      distance++;
      final Object? data = _themeData(ancestor);
      if (data != null) {
        isBelow = _isMaterial(data);
        return false;
      }
      return distance < 2;
    });
    return isBelow;
  }

  /// Whether instances of a type have the members of a theme; asked once per type, a missing member is slow to find out.
  static final Map<Type, bool> _isThemeType = <Type, bool>{};
  static final Map<Type, bool> _hasPlatform = <Type, bool>{};

  /// The theme data carried by [element], Material or Cupertino, or `null` when it carries none.
  static Object? _themeData(Element element) {
    final Widget widget = element.widget;
    if (widget is! InheritedTheme || element is! InheritedElement) return null;
    if (_isThemeType[widget.runtimeType] == false) return null;

    final Object? data = _read<Object>(() => (widget as dynamic).theme.data as Object?);
    final bool isTheme = data != null && _hasMember(() => (data as dynamic).brightness);
    _isThemeType[widget.runtimeType] = isTheme;
    return isTheme ? data : null;
  }

  static bool _isMaterial(Object data) => _hasPlatform[data.runtimeType] ??= _hasMember(() => (data as dynamic).platform);

  static bool _hasMember(Object? Function() read) {
    try {
      read();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The result of [read] when it is a [T]; `null` when a member is missing, throws or has another type.
  static T? _read<T extends Object>(Object? Function() read) {
    try {
      final Object? value = read();
      return value is T ? value : null;
    } catch (_) {
      return null;
    }
  }
}
