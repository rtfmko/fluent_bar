# Themes, types and builders

Version: 1.2.0. Read this to change how bars look: themes, light and dark, custom types, replacing a part of the bar.
The rules in `AI_GUIDE.md` apply here too.

## Themes

A **theme** decides how a bar looks (colors, shape, text styles, icons, padding); a **type** decides
what a bar is and its default behavior (next section).

```dart
// Built-in themes: material, cupertino, windows, minimal, modern, liquidGlass.
FluentBar.patchConfig((c) => c.copyWith(defaultTheme: FluentBarTheme.minimal));
FluentBar.info<void>('One bar only').withTheme(FluentBarTheme.cupertino).dark().show();

// Tweak a theme: callbacks get (context, type, themeMode).
final rounded = FluentBarTheme.material.copyWith(
  borderRadius: (context, type, mode) => BorderRadius.circular(24),
  margin: (context, type, mode) => const EdgeInsets.all(24),
);

// Your own theme: three members are required.
class BrandTheme extends FluentBarTheme {
  const BrandTheme();
  @override
  BoxDecoration boxDecoration(BuildContext context, FluentBarType type, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) =>
      BoxDecoration(color: const Color(0xFF1E293B), borderRadius: theme.borderRadius(context, type, themeMode: themeMode));
  @override
  TextStyle titleStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) =>
      const TextStyle(color: Colors.white, fontWeight: FontWeight.w600);
  @override
  TextStyle messageStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) =>
      const TextStyle(color: Colors.white70);
}
```

Change colors, icons and text without a custom widget. One bar: `.withBackground()`, `.withIcon(icon, color:)`,
`.withIconColor()`, `.withTextStyle(title:, message:, action:)`, `.withTimeoutBar(color:)`, `.withCloseButton(icon:)`, `color:` of
`.withLinearProgress()` / `.withCircularProgress()`. A type: `icon`, `iconColor`, `titleStyle`, `messageStyle`,
`actionStyle`, `backgroundColor`, `closeIcon`, `timeoutBarColor`. All bars: config `defaultTitleStyle`,
`defaultMessageStyle`, `defaultActionStyle`, `defaultIconColor`, `defaultTimeoutBarColor`, `defaultProgressTheme` (`progressColor`,
`successIcon`, `successIconColor`), and theme `copyWith(defaultIcon:, closeIcon:, closeIconColor:,
backgroundColor:, …)`. Text styles, the icon color and the countdown line color resolve bar → type → config → theme; a text style is
merged over the theme, so `TextStyle(color: …)` changes only the color. Do not write a `builder` for a color.

```dart
FluentBar.patchConfig((config) => config.copyWith(defaultTitleStyle: const TextStyle(color: Color(0xFF0EA5E9))));
FluentBar.info('Backup finished').withTextStyle(message: const TextStyle(fontStyle: FontStyle.italic)).withIconColor(const Color(0xFF22C55E)).show();
```

Built-in icons are glyphs of the `MaterialIcons` font (the app needs `uses-material-design: true`, the default of
`flutter create`) and of `cupertino_icons` (a dependency of this package). Without the Material font pass icons:
theme `defaultIcon`, `closeIcon`, progress `successIcon`.

Without `defaultTheme` the platform theme is used (`themeStyle`: `auto`, `material`, `cupertino`,
`windows`). Mode: `FluentBarThemeMode.system | light | dark` (bar `withThemeMode` / `dark()` / `light()`,
type `themeMode`, config `defaultThemeMode`).

### The theme of the app

With the mode `system` a bar follows the app. Nothing to set up: brightness, font and platform are found
in Material (SDK or `material_ui`), Cupertino (SDK or `cupertino_ui`) and apps without a theme. The
library imports none of these packages. Only when bars do not match the app, pass `appTheme`:

```dart
MaterialApp(
  builder: FluentBarScope.builder(
    appTheme: (context) => FluentBarAppTheme(
      brightness: Theme.of(context).brightness,
      textStyle: Theme.of(context).textTheme.bodyMedium,
    ),
  ),
);

// Without a FluentBarScope:
MaterialApp(
  builder: (context, child) => FluentBarAppThemeProvider(
    appTheme: (context) => FluentBarAppTheme(brightness: Theme.of(context).brightness),
    child: child!,
  ),
);
```

Fields of `FluentBarAppTheme`, all optional: `brightness`, `textStyle`, `platform`, `closeButtonLabel`. A field left
out is found by the library; `textStyle` changes only the fields it sets. The function may depend on inherited
widgets; bars rebuild only when its result changes. A throw is reported once as `fluentBarTheme` and the values are found.

| Value | Order, the first that has an answer wins |
|---|---|
| light or dark | theme `isDarkMode` → mode `light` / `dark` (bar, type, config) → `appTheme` → theme above the bar → system |
| base text style | `appTheme` → Material `bodyMedium` → system font |
| platform for `FluentBarThemeStyle.auto` | `appTheme` → Material theme → system |
| close button label | config `closeButtonLabel` → `appTheme` → Material localizations of the app → its language → "Close" |

A Cupertino theme set by the app wins over a Material `Theme` inside it. Progress indicators are drawn by the
library: set their look with `FluentBarProgressTheme`; `ProgressIndicatorTheme` has no effect on bars.

## Types

```dart
// Built-in types: FluentBarType.info, success, warning, error.
// A variation of a built-in type:
final quiet = FluentBarType.info.copyWith(showIcon: false, duration: const Duration(seconds: 2));
FluentBar.custom<void>(quiet, 'Synced').show();

// Change a built-in type for the whole app; existing calls stay untouched.
FluentBar.patchConfig((c) => c.copyWith(
  typeOverrides: {FluentBarType.error: FluentBarType.error.copyWith(duration: const Duration(seconds: 8))},
));

// Your own type: override only the getters that differ; null or not overridden = the config decides
// (not for haptic, progressCompletedHaptic, priority: bar, then type, then their default).
class AchievementType extends FluentBarType {
  const AchievementType();
  @override String get name => 'achievement';
  @override Duration get duration => const Duration(seconds: 7);
  @override FluentBarEntranceAnimation get entranceAnimation => FluentBarEntranceAnimation.scale;
  @override FluentBarThemeMode? get themeMode => FluentBarThemeMode.dark;
  @override Widget? get icon => const Icon(Icons.auto_awesome, color: Colors.yellowAccent);
}

FluentBar.custom<void>(const AchievementType(), 'Ten days in a row!').show();
```

- `kind` names the built-in type whose colors and icon your type takes; by default itself.
- A `typeOverrides` key is compared by identity: keep a `copyWith` type in a variable.
- A getter that throws is reported and replaced by its default. Code that reads the getters of a
  type it did not create can use `FluentBarType.guard(type)`.
- The full list of getters and their place in the lookup order: `settings.md`.

Layout and text: on a narrow bar (content row under about 150 px at text scale 1, scaled with the
text size) the action goes under the text and starts at the text edge; the icon and a centered close button
move to the top, next to the first line. Unpaired UTF-16 surrogates in the title, message, action
label and progress label are replaced by U+FFFD, so `Text` does not throw. The `windows` theme has a
readable action color in dark mode. `FluentBarTheme.isDarkMode` that throws is reported once per
frame as `darkMode`: a subclass gets the light variant, a `copyWith(isDarkMode:)` gets the answer of
the base theme.

## Builders (replace a part of the bar)

| Part | Where |
|---|---|
| Whole content | `item.withContent((context, entry) => …)`, type `builder`, config `defaultBuilder` |
| Position on screen | `FluentBarBehavior(positionBuilder: (context, child) => …)`, type, config |
| Enter / leave | `FluentBarAppearance(transitionBuilder: (context, animation, child) => …)`, type, config |
| Attention effect | `FluentBarAppearance(customEffectBuilder: …)` + `entry.customEffect(...)` |
| Progress indicator / its text | `FluentBarProgressTheme(progressBuilder: …, labelBuilder: …)` |
| Action button | `FluentBarAction(builder: …)` |
| Icon / close icon | bar `.withIcon()` / `.withCloseButton(icon:)`, type `icon` / `closeIcon`, theme `defaultIcon` / `closeIcon` |
| Container, countdown line | theme only (`wrapContainer`, `wrapInteractiveContainer`, `buildTimeoutBar`); a type does not change them |

`positionBuilder` changes only where the bar is drawn. The region and the queue follow `position`
(bar, type, config): a top bar drawn at the bottom by a builder still waits behind top bars.

Inside `withContent` you still get the queue, timers, gestures and animations; use
`entry.controller` (for example `remainingDurationNotifier`) to drive your own UI.

Two widgets of the default bar are public, so custom content can keep the standard look:
`FluentBarTaskProgressWidget(progressNotifier: entry.controller.progressStateNotifier, theme: …,
defaultColor: …, successIcon: …, textEffect: …, afterSuccess: …)` draws the indicator (`textEffect`
defaults to the theme's; `afterSuccess` is the widget shown when the success icon time runs out, and
`null` collapses the indicator), and `FluentBarProgressLabel(text: …, style: …, effect: …, duration: …,
value: …)` (`value` gives the direction of `roll` and `flip`) draws a text with the roll / flip / fade effects.
Builder signatures: `progressBuilder: (context, ValueListenable<FluentBarProgressState?> notifier) => Widget`,
`labelBuilder: (FluentBarProgressState state) => String`,
`customEffectBuilder: (context, AnimationController controller, child) => Widget`.
