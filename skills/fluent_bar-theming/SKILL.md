---
name: fluent_bar-theming
description: Use when changing how fluent_bar bars look or what their defaults are (themes, light and dark mode, custom FluentBarType, typeOverrides, builders that replace the content, or finding whether a value comes from the bar, its type or the config).
---

Version: 1.2.0

# Themes, types and builders

## Rules

1. Every setting resolves in one order: the bar, then its `FluentBarType`, then the global `FluentBarConfig`, then the built-in default. The first level that sets it wins.
2. A theme decides how a bar looks (colors, shape, text styles, icons). A type decides what a bar is and its default behavior (duration, position, icon, priority).
3. Choose the level by how many bars need the value: every bar, the config. One kind of bar, a type. A built-in type everywhere, `typeOverrides`. One bar, the chain.
4. Do not repeat a config or type value on the bar. It stops following later changes.
5. An explicit `false` is a value. `.swipeable(false)` beats a type or config that says `true`.
6. Built-in types set some values themselves, and those beat the config. `error` has a 6 s duration, `high` priority and no swipe. To change them use `typeOverrides` or set the value on the bar.
7. A key of `typeOverrides` is compared by identity. Keep a `copyWith` type in a variable.
8. `null` never clears a value in `copyWith`. Use the `clear...` flags.
9. A getter or builder that throws is reported and replaced by its default. Do not guard it yourself.

## Themes

```dart
// Built-in: material, cupertino, windows, minimal, modern, liquidGlass.
FluentBar.patchConfig((c) => c.copyWith(defaultTheme: FluentBarTheme.minimal));
FluentBar.info<void>('One bar only').withTheme(FluentBarTheme.cupertino).dark().show();

final rounded = FluentBarTheme.material.copyWith(
  borderRadius: (context, type, mode) => BorderRadius.circular(24),
  margin: (context, type, mode) => const EdgeInsets.all(24),
);
```

Without `defaultTheme` the platform theme is used (`themeStyle`). Mode is `FluentBarThemeMode.system`, `light` or `dark`. Set it with `withThemeMode`, `dark()`, `light()`, the type `themeMode` or the config `defaultThemeMode`.

With `system` a bar follows the app: brightness and font are found in Material, `material_ui`, Cupertino and `cupertino_ui` apps, with no setup. Only when bars do not match the app, pass `appTheme` to the scope (or use `FluentBarAppThemeProvider` without one). Fields left out are found by the library.

```dart
MaterialApp(
  builder: FluentBarScope.builder(
    appTheme: (context) => FluentBarAppTheme(brightness: Theme.of(context).brightness),
  ),
);
```

A custom theme extends `FluentBarTheme` and needs three members.

```dart
class BrandTheme extends FluentBarTheme {
  const BrandTheme();

  @override
  BoxDecoration boxDecoration(BuildContext context, FluentBarType type, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) =>
      BoxDecoration(color: const Color(0xFF1E293B), borderRadius: theme.borderRadius(context, type, themeMode: themeMode));

  @override
  TextStyle titleStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle(color: Colors.white, fontWeight: FontWeight.w600);

  @override
  TextStyle messageStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle(color: Colors.white70);
}
```

## Types

```dart
final quiet = FluentBarType.info.copyWith(showIcon: false, duration: const Duration(seconds: 2));
FluentBar.custom<void>(quiet, 'Synced').show();

final longError = FluentBarType.error.copyWith(duration: const Duration(seconds: 10));
FluentBar.patchConfig((c) => c.copyWith(typeOverrides: {FluentBarType.error: longError}));
```

A custom type overrides only the getters that differ. A getter that is not overridden asks the config.

```dart
class AchievementType extends FluentBarType {
  const AchievementType();

  @override
  String get name => 'achievement';

  @override
  Duration get duration => const Duration(seconds: 7);

  @override
  FluentBarEntranceAnimation get entranceAnimation => FluentBarEntranceAnimation.scale;

  @override
  Widget? get icon => const Icon(Icons.auto_awesome, color: Colors.yellowAccent);
}

FluentBar.custom<void>(const AchievementType(), 'Ten days in a row').show();
```

`haptic`, `progressCompletedHaptic` and `priority` have no config level: bar, then type, then their default.

## Where a value comes from

| Setting | Bar | Type | Config |
|---|---|---|---|
| Position | `.at()`, `.atTop()`, `.atBottom()` | `position` | `defaultPosition` |
| Duration | `.withDuration()` | `duration` | `defaultDuration` |
| Swipe to dismiss | `.swipeable()` | `isSwipeEnabled` | `defaultIsSwipeEnabled` |
| Close button | `.withCloseButton()` | `showCloseButton` | `defaultShowCloseButton` |
| Countdown line | `.withTimeoutBar()` | `showTimeoutBar` | `defaultShowTimeoutBar` |
| Light or dark | `.dark()`, `.light()` | `themeMode` | `defaultThemeMode` |
| Theme | `.withTheme()` | none | `defaultTheme` |
| Content builder | `.withContent()` | `builder` | `defaultBuilder` |

Details that only a theme knows (padding, margin, decoration, text styles) resolve bar, then theme.

## Builders

| Part | Where |
|---|---|
| Whole content | `item.withContent((context, entry) => ...)`, type `builder`, config `defaultBuilder` |
| Position on screen | `FluentBarBehavior(positionBuilder: ...)`, type, config |
| Enter and leave | `FluentBarAppearance(transitionBuilder: ...)`, type, config |
| Progress indicator and text | `FluentBarProgressTheme(progressBuilder: ..., labelBuilder: ...)` |
| Action button | `FluentBarAction(builder: ...)` |

```dart
FluentBar.info<void>('Custom').withContent((context, entry) => Text(entry.item.message)).show();
```

Inside `withContent` you still get the queue, timers, gestures and animations. Use `entry.controller` to drive your own UI. A builder is built above the navigator, so a `Provider` or `BlocProvider` of a screen is not found there. Provide it above `MaterialApp`, read the value before `show()`, or pass the object with `Provider.value`.

## Common mistakes

| Symptom | Cause and fix |
|---|---|
| An `error` bar stays 6 s although `defaultDuration` is 4 s | The type beats the config. Use `typeOverrides` or set the duration on the bar. |
| The icon of a type does not show | The bar has its own `.withIcon(...)`. Remove it. |
| Settings are lost | A `copyWith(appearance: ...)` replaced the whole object. Use `patchAppearance` or the `.with...()` chain. |

## More

- [Themes, types and builders](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/look.md)
- [Global config and where a value comes from](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/settings.md)
- [Every per-bar option](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/options.md)
