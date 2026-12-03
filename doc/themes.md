# Themes

[Back to the README](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/README.md)

## Themes

<p align="center"><img src="https://raw.githubusercontent.com/rtfmko/fluent_bar/v1.2.0/doc/media/themes.gif" width="300" alt="The same bar in the built-in themes"></p>

A **theme** decides how a bar looks: colors, shape, text styles, icons, padding. What kind of bar it
is and how it behaves by default is the job of a [type](types.md).

```dart
// Built-in themes: material, cupertino, windows, minimal, modern, liquidGlass.
FluentBar.patchConfig((config) => config.copyWith(defaultTheme: FluentBarTheme.minimal));

// One bar only.
FluentBar.info<void>('Saved').withTheme(FluentBarTheme.cupertino).dark().show();

// Tweak a built-in theme instead of writing your own.
final rounded = FluentBarTheme.material.copyWith(
  borderRadius: (context, type, mode) => BorderRadius.circular(24),
);
```

Without `defaultTheme` the theme of the platform is used (`themeStyle`: `auto`, `material`,
`cupertino`, `windows`). Light or dark: `FluentBarThemeMode.system`, `light`, `dark`, on the bar
(`.dark()`, `.light()`, `.withThemeMode()`), on its type (`themeMode`) or in the config
(`defaultThemeMode`). What `system` follows: [The theme of the app](#the-theme-of-the-app).

`copyWith` takes one callback for each method of the theme, `(context, type, mode) => value`; a few
get more arguments, and the hooks with a widget (`wrapContainer`, `wrapInteractiveContainer`,
`buildTimeoutBar`) are listed in [Builders](builders.md). The theme also has the methods
`timeoutBarColor`, `timeoutBarBackgroundColor`, `timeoutBarMinHeight`, `timeoutBarBorderRadius`,
`actionInternalPadding`, `actionDecoration`, `actionStyle`, `actionMaxLines` and `titleSpacing`,
which you override only if the default does not fit. `buildTimeoutBar` as a `copyWith` callback gets
`(context, entry, type, mode)`, without the `theme` that the method has.

**Layout and text.** On a narrow bar (a content row under about 150 px at normal text size, scaled
with the text size) the action button goes under the text instead of beside it. It starts at the left edge of the text
(the right edge in right-to-left), and the icon and a centered close button move to the top, next to
the first line. Text with unpaired
UTF-16 surrogates (a lone half of an emoji, for example) is repaired: each one is replaced by U+FFFD in
the title, the message, the action label and the progress label, so `Text` never throws. The
`windows` theme uses a readable action color in dark mode.

**Colors, icons and text without a widget of your own.** Every color, icon and text style a built-in
theme draws can be replaced: for one bar with `.withBackground()`, `.withIcon(icon, color:)`,
`.withIconColor()`, `.withTextStyle(title:, message:, action:)`, `.withTimeoutBar(color:)`,
`.withCloseButton(icon:)` and the
`color` of `.withLinearProgress()` / `.withCircularProgress()`; for a group with a [type](types.md)
(`icon`, `iconColor`, `titleStyle`, `messageStyle`, `actionStyle`, `backgroundColor`, `closeIcon`,
`timeoutBarColor`); for everything with the config (`defaultTitleStyle`, `defaultMessageStyle`,
`defaultActionStyle`, `defaultIconColor`, `defaultTimeoutBarColor`, `defaultProgressTheme` with `progressColor`, `successIcon`,
`successIconColor`) and with the `copyWith` of the theme (`defaultIcon`, `closeIcon`, `closeIconColor`,
`backgroundColor` and the rest). A text style is merged over the one of the theme, so
`TextStyle(color: …)` changes the color and keeps the font and size:

```dart
FluentBar.patchConfig((config) => config.copyWith(
  defaultTitleStyle: const TextStyle(color: Color(0xFF0EA5E9)),
  defaultIconColor: const Color(0xFF0EA5E9),
));

FluentBar.info('Backup finished', title: 'Done')
    .withTextStyle(title: const TextStyle(color: Color(0xFF22C55E)))
    .withIconColor(const Color(0xFF22C55E))
    .show();
```
 The table in
[Overriding settings](settings.md#overriding-settings) shows each place.

**Icons.** The built-in icons are glyphs of two fonts: `MaterialIcons`, which an app gets with
`uses-material-design: true` in its `pubspec.yaml` (`flutter create` sets it), and `cupertino_icons`,
which comes with this package. Without the Material font give the bars your own icons: `defaultIcon`
and `closeIcon` of the theme, `successIcon` of the progress theme.

A custom theme extends `FluentBarTheme` and needs three methods: `boxDecoration`, `titleStyle` and
`messageStyle`. Everything else has a default. A method that throws is reported and the built-in
theme of the platform draws the bar. Themes plug into the same lookup order as every setting: see
[Overriding settings](settings.md#overriding-settings).

> **Demo:** [Themes & types → Theme of one bar](https://rtfmko.github.io/fluent_bar/#/themes/theme) (`themes/theme`) · [Themes & types → Tweak a built-in theme](https://rtfmko.github.io/fluent_bar/#/themes/tweak) (`themes/tweak`) · [Themes & types → Text and icon colors](https://rtfmko.github.io/fluent_bar/#/themes/colors) (`themes/colors`)<br>
> **API:** [`FluentBarTheme`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarTheme-class.html)

## The theme of the app

A bar whose mode is `system` follows the app. The library finds the brightness, the font and the
platform of the app by itself, and it depends neither on Material nor on Cupertino: the theme of the
Flutter SDK, `material_ui`, `cupertino_ui` and an app without any theme all work, with no setup.

When bars do not match the app (you have a theme of your own, for example), tell the library what the
app looks like with `appTheme`:

```dart
MaterialApp(
  builder: FluentBarScope.builder(
    appTheme: (context) => FluentBarAppTheme(
      brightness: Theme.of(context).brightness,
      textStyle: Theme.of(context).textTheme.bodyMedium,
    ),
  ),
);
```

`Theme` here is whichever your app uses. The function may read any inherited widget, and bars follow
when its result changes. A field you leave out is still found by the library, and a `textStyle`
changes only the fields it sets. A function that throws is reported (`fluentBarTheme`) and the library
finds the values by itself. Without `FluentBarScope`, put `FluentBarAppThemeProvider` into the
`builder` of the app:

```dart
MaterialApp(
  builder: (context, child) => FluentBarAppThemeProvider(
    appTheme: (context) => FluentBarAppTheme(brightness: Theme.of(context).brightness),
    child: child!,
  ),
);
```

Who decides, the first that has an answer wins:

| Value | Order |
|---|---|
| Light or dark | `isDarkMode` of the theme of the bar, then the mode `light` or `dark` (the bar, its type, the config), then `appTheme`, then the theme found above the bar, then the system |
| Base text style | `appTheme`, then the body text of the Material theme, then the system font |
| Platform of `FluentBarThemeStyle.auto` | `appTheme`, then the Material theme, then the system |
| Label of the close button | `closeButtonLabel` of the config, then `appTheme`, then the Material localizations of the app, then its language, then "Close" |

A Cupertino theme set by the app wins over a Material `Theme` inside it, as it does for the Cupertino
widgets of Flutter. Progress indicators are drawn by the library: their look comes from
`FluentBarProgressTheme`, a `ProgressIndicatorTheme` of the app does not change them.

> **Demo:** [Themes & types → Theme of the app](https://rtfmko.github.io/fluent_bar/#/themes/app-theme) (`themes/app-theme`)<br>
> **API:** [`FluentBarAppTheme`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarAppTheme-class.html) · [`FluentBarAppThemeProvider`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarAppThemeProvider-class.html)
