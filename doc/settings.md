# Settings

[Back to the README](https://github.com/rtfmko/fluent_bar/blob/v1.3.0/README.md)

## Overriding settings

Every setting is looked up in the same order, and the first place that sets it wins:

**the bar → its type → `FluentBarConfig` → the built-in default**

```dart
// For the whole app.
FluentBar.patchConfig((config) => config.copyWith(
  defaultDuration: const Duration(seconds: 5),
  defaultPosition: FluentBarPosition.bottom,
));

// For one kind of bar: a type. A getter you do not override means "ask the config".
class SaleType extends FluentBarType {
  const SaleType();
  @override String get name => 'sale';
  @override Duration? get duration => const Duration(seconds: 8);
}

// For one bar.
FluentBar.showInfo('Saved');                                         // 5 s, bottom  (config)
FluentBar.showCustom<void>(const SaleType(), '20% off');            // 8 s, bottom  (type, then config)
FluentBar.custom<void>(const SaleType(), '20% off')
    .withDuration(const Duration(seconds: 3))
    .atTop()
    .show();                                                         // 3 s, top     (the bar)
```

| To change… | Do this |
|---|---|
| A default for every bar | `FluentBar.patchConfig((c) => c.copyWith(…))`. Applies at once, also to bars on screen (a new duration or persistence counts from the time already shown) |
| A built-in type everywhere, without touching the calls | `typeOverrides: {FluentBarType.error: FluentBarType.error.copyWith(duration: …)}` in the config |
| A group of bars | your own `FluentBarType`, or `FluentBarType.info.copyWith(…)` kept in a variable |
| One bar | the `.with…()` chain, or `FluentBarOptions(behavior: …, appearance: …)` |
| A bar that is already on screen | `entry.patchBehavior(…)`, `entry.patchAppearance(…)`, `entry.update(…)` |
| The look of a built-in theme | `FluentBarTheme.material.copyWith(…)` as `defaultTheme` or `.withTheme(…)` |
| One visual detail of one bar | `.withBackground(…)`, `.withIcon(…)`, `.withIconColor(…)`, `.withTextStyle(…)`, or `FluentBarAppearance(padding: …, decoration: …)`. These beat the theme |
| The color of text, icons and the countdown line | `.withTextStyle(…)`, `.withIconColor(…)` and `.withTimeoutBar(color: …)` on the bar, `titleStyle`, `messageStyle`, `actionStyle`, `iconColor`, `timeoutBarColor` on the type, `defaultTitleStyle`, `defaultMessageStyle`, `defaultActionStyle`, `defaultIconColor`, `defaultTimeoutBarColor` in the config. The color of a progress indicator is `progressColor` of the progress theme on the same three levels. A text style is merged over the theme: `TextStyle(color: …)` changes only the color |
| The progress indicator | `defaultProgressTheme` in the config, `progressTheme` in the type or the bar; the three are merged field by field |
| Back to the default | `config.copyWith(clearDefaultTheme: true)` and the other `clear…` flags; passing `null` keeps the value |

**Every setting and where it lives.** Read a row left to right: the first filled place wins.

<details>
<summary>The full table (37 settings)</summary>

| Setting | Bar: chain | Bar: field | Type | Config |
|---|---|---|---|---|
| Position | `.at()`, `.atTop()`, `.atBottom()`, `.atCenter()` | `behavior.position` | `position` | `defaultPosition` |
| Lifetime | `.withDuration()` | `duration` | `duration` | `defaultDuration` |
| Stay until closed | `.persistent()` | `isPersistent` | `isPersistent` | - |
| Swipe to dismiss | `.swipeable()` | `behavior.isSwipeEnabled` | `isSwipeEnabled` | `defaultIsSwipeEnabled` |
| Swipe direction | - | `behavior.dismissDirection` | `dismissDirection` | `defaultDismissDirection` |
| Tap to dismiss | `.dismissOnTap()` | `behavior.dismissOnTap` | `dismissOnTap` | `defaultDismissOnTap` |
| Pause on touch | `.pauseOnTouch()` | `behavior.pauseOnTouch` | `pauseOnTouch` | `defaultPauseOnTouch` |
| Screen reader | `.withSemantics()` | `behavior.semantics` | `semantics` | `defaultSemantics` |
| Safe area | `.withoutSafeArea()` | `behavior.useSafeArea` | `useSafeArea` | `defaultUseSafeArea` |
| Insets | `.withInsets()` | `behavior.topInset`, `bottomInset` | `topInset`, `bottomInset` | `defaultTopInset`, `defaultBottomInset` (then measured) |
| Priority | `.withPriority()` | `behavior.priority` | `priority` (`normal`) | - |
| Duplicate policy | `.withDuplicatePolicy()` | `behavior.duplicatePolicy` | `duplicatePolicy` | `defaultDuplicatePolicy` |
| Relocation strategy | `.withRelocationStrategy()` | `behavior.relocationStrategy` | `relocationStrategy` | `defaultRelocationStrategy` |
| Haptic | `.withHaptic()` | `behavior.haptic` | `haptic` | - (`enableHaptics` switches all) |
| Countdown update rate | - | `behavior.timeoutUpdateInterval` | `timeoutUpdateInterval` | `defaultTimeoutUpdateInterval` |
| Icon shown | `.withoutIcon()`, `.withIcon()` | `appearance.showIcon` | `showIcon` | `defaultShowIcon` |
| Icon | `.withIcon()` | `appearance.icon` | `icon` | theme `defaultIcon` |
| Icon color | `.withIconColor()`, `.withIcon(…, color:)` | `appearance.iconColor` | `iconColor` | `defaultIconColor`, then theme `iconColor` |
| Icon size | `.withIcon(…, size:)` | `appearance.iconSize` | - | theme `iconSize` |
| Text style | `.withTextStyle(title:, message:, action:)` | `appearance.titleStyle`, `messageStyle`, `actionStyle` | `titleStyle`, `messageStyle`, `actionStyle` | `defaultTitleStyle`, `defaultMessageStyle`, `defaultActionStyle`, then theme (merged field by field) |
| Background | `.withBackground()` | `appearance.backgroundColor` | `backgroundColor` | theme `backgroundColor` |
| Close button | `.withCloseButton()`, `.withoutCloseButton()` | `appearance.showCloseButton` | `showCloseButton` | `defaultShowCloseButton` |
| Close icon | `.withCloseButton(icon:)` | `appearance.closeIcon` | `closeIcon` | theme `closeIcon` |
| Countdown line | `.withTimeoutBar()`, `.withoutTimeoutBar()` | `appearance.showTimeoutBar` | `showTimeoutBar` | `defaultShowTimeoutBar` |
| Countdown line place | `.withTimeoutBar(position:)` | `appearance.timeoutBarPosition` | `timeoutBarPosition` | `defaultTimeoutBarPosition` |
| Countdown line direction | `.withTimeoutBar(direction:)` | `appearance.timeoutBarDirection` | `timeoutBarDirection` | `defaultTimeoutBarDirection` |
| Countdown line color | `.withTimeoutBar(color:)` | `appearance.timeoutBarColor` | `timeoutBarColor` | `defaultTimeoutBarColor`, then theme `timeoutBarColor` |
| Light / dark | `.dark()`, `.light()`, `.withThemeMode()` | `appearance.themeMode` | `themeMode` | `defaultThemeMode` |
| Theme | `.withTheme()` | `appearance.theme` | - | `defaultTheme` (then `themeStyle`) |
| Entrance animation | `.withEntrance()` | `appearance.entranceAnimation` | `entranceAnimation` | `defaultEntranceAnimation` |
| Enter / leave duration | - | `appearance.transitionDuration`, `reverseTransitionDuration` | the same names | `defaultTransitionDuration`, `defaultReverseTransitionDuration` |
| No animations | `.withoutAnimations()` | `appearance.disableAnimations` | `disableAnimations` | `defaultDisableAnimations` |
| Progress look | `.withLinearProgress()`, `.withCircularProgress()` | `appearance.progressTheme` | `progressTheme` | `defaultProgressTheme` (merged field by field) |
| Content builder | `.withContent()` | `appearance.builder` | `builder` | `defaultBuilder` |
| Position builder | - | `behavior.positionBuilder` | `positionBuilder` | `defaultPositionBuilder` |
| Transition builder | - | `appearance.transitionBuilder` | `transitionBuilder` | `defaultTransitionBuilder` |
| Effect builder | - | `appearance.customEffectBuilder` | `customEffectBuilder` | - |

"-" means that level does not exist for the setting. Visual details that only a theme knows
resolve **bar → theme**. `FluentBarAppearance` sets padding, margin, decoration, constraints, line
limits, alignment and overflow of one bar. Text styles and the icon color have every level: bar, type,
config, then the theme. Text styles are merged level over level, so a title color from the bar and an
italic from the type both apply. For anything else of all bars use `FluentBarTheme.copyWith(…)` as
`defaultTheme`.

</details>

Good to know:

- The built-in `error` type sets its own values (6 s, high priority, no swipe), so config defaults
  do not reach them. Change them with `typeOverrides` or on the bar.
- A type has a few getters that are not in the table: `customHaptic` and `customProgressCompletedHaptic` (a callback instead of a built-in vibration).
  `haptic`, `progressCompletedHaptic` and `priority` have no config level: bar, then type, then
  their default (`none`, `none`, `normal`).
- An explicit `false` counts as set: `.swipeable(false)` on a bar beats a type that allows swiping.
- One rule for every `copyWith` and `update…`: an omitted argument keeps the value. To remove one
  use the `clear…` flag (`clearTitle`, `clearAction`, …) or `entry.removeAction()` /
  `entry.makePersistent()`.
- `copyWith(behavior: …)` replaces the whole object (the same for
  appearance), and so does a patch that returns a new object instead of a copy. To change one setting use `.with…()` on a draft and `patchBehavior` /
  `patchAppearance` on a bar that is shown.

> **Demo:** [Overriding settings → Who wins?](https://rtfmko.github.io/fluent_bar/#/overrides/who-wins) (`overrides/who-wins`) · [Overriding settings → Where to put a setting](https://rtfmko.github.io/fluent_bar/#/overrides/where) (`overrides/where`) · [Themes & types → Override a built-in type everywhere](https://rtfmko.github.io/fluent_bar/#/themes/type-overrides) (`themes/type-overrides`) · [Global config](https://rtfmko.github.io/fluent_bar/#/config) (`config`)<br>
> **API:** [`FluentBarConfig`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarConfig-class.html) · [`FluentBarType`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarType-class.html) · [`FluentBarBehavior`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarBehavior-class.html) · [`FluentBarAppearance`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarAppearance-class.html)

## Global config

Every default lives in one place and can be changed at any time, also for bars already on screen (a bar on screen takes a new `defaultDuration` or persistence and keeps the time it has already been shown):

```dart
FluentBar.patchConfig((config) => config.copyWith(
  defaultPosition: FluentBarPosition.bottom,
  defaultDuration: const Duration(seconds: 5),
  defaultShowTimeoutBar: true,
  maxQueueLength: 5,
));
```

`FluentBar.updateConfig(config)` replaces the whole config (a config equal to the current one, functions included, changes nothing; `FluentBarScope` re-applies its config only when it differs from the previous one), `patchConfig` changes a part of it,
`FluentBar.currentConfig` reads it and `FluentBar.configNotifier` lets a widget follow it.

`debugLogFilter` and `debugLogger` choose what is printed in debug builds and where, see
[Errors](errors.md#receiving-the-reports).

Motion: with `respectSystemReduceMotion` (on by default) bars fade instead of sliding and skip
attention effects when the system asks to reduce motion. In your own builders ask
`config.reducesMotion(context)`.

> **Demo:** [Global config](https://rtfmko.github.io/fluent_bar/#/config) (`config`) · [Global config → Your config as code](https://rtfmko.github.io/fluent_bar/#/config/code) (`config/code`)<br>
> **API:** [`FluentBarConfig`](https://pub.dev/documentation/fluent_bar/latest/fluent_bar/FluentBarConfig-class.html)

