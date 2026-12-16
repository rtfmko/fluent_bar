# Reference

[Back to the README](https://github.com/rtfmko/fluent_bar/blob/v1.3.0/README.md)

## Reference

Everything public, by where you meet it. The [API reference](https://pub.dev/documentation/fluent_bar/latest/)
has the signatures and an example for each member.

<details>
<summary><b>FluentBar</b> - the static entry point</summary>

| Group | Members |
|---|---|
| Set up | `initialize` (takes `config` and an optional `navigatorKey`), `updateConfig`, `patchConfig`, `currentConfig`, `configNotifier` |
| Show now (returns the entry) | `show`, `showInfo`, `showSuccess`, `showWarning`, `showError`, `showCustom`, `showSnack`, `showToast`, `showBanner`, `showLoading` |
| Make a draft for a chain | `info`, `success`, `warning`, `error`, `custom`, `snack`, `toast`, `banner`, `loading` |
| A Future | `loading(...).showFuture(...)` on a draft (`future` is deprecated) |
| Find | `find`, `findByTag`, `activeItems`, `topActiveItem`, `bottomActiveItem`, `lastActiveItem` |
| Close | `close`, `closeTag`, `closeActive` (the bars on screen, one per region, or one region with `position:`), `closeLatest`, `closeAll`, `clearQueue` |
| The queue | `allQueue`, `topQueue`, `bottomQueue`, `allQueueLength`, `topQueueLength`, `bottomQueueLength`, `allQueueLengthNotifier`, `topQueueLengthNotifier`, `bottomQueueLengthNotifier`, `force`, `forceQueued`, `setPriority` |
| Insets measured by the inset widgets | `measuredTopInset`, `measuredBottomInset` |
| Listeners | `addAnalyticsListener`, `removeAnalyticsListener`, `addErrorHandler`, `removeErrorHandler` |

The `overlayState:` of `show`, the other `show…` calls, `showFuture`, `force` and `forceQueued`
(and `show()` / `force()` on a draft or a shown bar) is deprecated: bars are shown in the overlay of
`FluentBarScope`. `close`, `closeTag`,
`closeActive` and `closeAll` (and `entry.close`) take a `reason:` (a `FluentBarDismissReason`,
default `manual`; it applies to waiting bars too, which get `dismissed` and `onDismiss` once);
`clearQueue` uses `manual`. `closeActive` and `closeAll` also take `skipAnimation: true` to remove the bars
without the exit animation. `FluentBar.show` and the `show…` calls also take `isPersistent` and
`options` (a `FluentBarOptions<T>` with `meta`, `tags`, `behavior`, `action`, `appearance`,
`callbacks`, `progressState`). `showFuture` takes `success`, `onError` (with the stack trace), `successType` and `errorType`; a draft without a progress gets an indeterminate one.

The presets set these: `toast` lasts 2 s, sits at the bottom and has no swipe, tap, pause on touch,
icon or close button; `banner` is persistent, at the top, and cannot be dismissed by hand; `loading`
is an indeterminate progress without swipe and tap (`linear: true` for a line); `snack` sits at the
bottom without an icon and takes an `action` and `onAction`. A preset can still be changed with the chain.

`FluentBarType.guard(type)` returns the type wrapped so that a getter that throws gives a default
instead. The library does it itself; use it in your own builder or listener that reads a type it
did not create: `FluentBarType.guard(entry.item.type).name`.

Widgets: `FluentBarScope` (the overlay; `appTheme` gives a `FluentBarAppTheme`), `FluentBarAppThemeProvider` (the same without a scope), `FluentBarTopInset` and `FluentBarBottomInset` (keep bars clear of
the app bar and the bottom navigation), `FluentBarOwner` (closes the bars of a screen),
`FluentBarCloseButton`, `FluentBarTaskProgressWidget` and `FluentBarProgressLabel` (standard parts for
your own content builder).

"main" is the top region (positions `top`, `left`, `right`, `center`).

</details>

<details>
<summary><b>A shown bar</b> - FluentBarEntry and FluentBarController</summary>

`show()` returns a `FluentBarEntry<T>`: `entry.item` is the current content, `entry.controller`
changes it. The same bar is reachable later with `FluentBar.find(id)`. Most controller methods
also exist on the entry as shortcuts (`entry.pause()` is `entry.controller.pause()`).

| I want to... | On the entry | On the controller |
|---|---|---|
| Change texts, payload | `update(title:, message:, payload:, clearTitle:)` | `updateContent(...)` - also takes `type:` |
| Change one behavior / look setting | `patchBehavior`, `patchAppearance` | the same |
| Replace all behavior / look settings | `patchBehavior`, `patchAppearance` that return a new object | the same |
| Change or remove the button | `updateAction`, `removeAction` | the same |
| Change the lifetime | `updateDuration`, `addDuration`, `subtractDuration`, `makePersistent` | the same |
| Stop and continue the countdown | `pause`, `resume` | the same |
| Update progress | `updateValue`, `updateFraction`, `updateBytes`, `updateProgress` | `updateProgress` |
| Finish progress | `completeProgress`, `failProgress`, `cancelProgress` | the same |
| Draw attention | `shake`, `bounce`, `pulse`, `heartbeat`, `customEffect`, `triggerEffect` | the same |
| Put the bar into a loading state | controller only | `setLoading(isLoading:)` |
| Run an action like the button does | controller only | `handleAction(onPressed:, closeOnAction:)` |
| Show it out of turn | `force` (and `isForced` to check) | `force` |
| Close it | `close` | `close` |

Values to listen to (`ValueListenable`s on the controller) instead of polling:

| Listenable | Value |
|---|---|
| `itemNotifier` | the current `FluentBarItem` |
| `stateNotifier` | the [lifecycle](behavior.md#lifecycle) state |
| `remainingDurationNotifier`, `elapsedDurationNotifier`, `totalDurationNotifier` | the countdown as durations |
| `remainingProgressNotifier` (1 → 0), `elapsedProgressNotifier` (0 → 1) | the countdown as a fraction |
| `progressStateNotifier`, `taskProgressNotifier` | the progress state / its 0...1 value |
| `isActionExecutingNotifier` | whether an action handler runs or the bar is loading |

Adding a listener to the notifiers of a bar that has ended is ignored; it does not throw.

The entry also has `sequence`, the creation order (useful in a custom queue strategy).

The entry also tells where the bar is: `state` (queued, showing, visible, hiding, dismissed), `id`,
`isOnScreen`, `position` and `priority` (both resolved: the bar, then its type, then the config).
`entry.closed` is a `Future<FluentBarDismissReason>` that completes once, after `onDismiss`, when the
bar has ended, also for a bar that was dropped or removed while waiting.

For widget tests, `package:fluent_bar/testing.dart` has `FluentBarTester.reset()`,
`useStopwatch(...)` and `isBar(...)`; see "Testing your app" in the README.

</details>

<details>
<summary><b>A draft</b> - FluentBarItem, the chain and its parts</summary>

A `FluentBarItem<T>` is an immutable description of a bar; `T` is the type of its `payload`.
`FluentBar.info(...)` and friends create one, the `.with...()` chain returns changed copies.

| Field | Meaning | Chain |
|---|---|---|
| `id` | lets you find, update and de-duplicate the bar | `.withId()` |
| `uuid` | always set and unique; the identity of a bar without an `id` | - |
| `type` | info / success / warning / error / your own | chosen by the factory, `updateContent(type:)` later |
| `title`, `message` | the texts | `.withTitle()` |
| `duration`, `isPersistent` | the lifetime | `.withDuration()`, `.persistent()` |
| `payload` | your typed data, handed back in `onTap` and in the action | `.withPayload()` |
| `meta` | free-form data for analytics and for a custom duplicate rule | `.withMeta()` |
| `preset` | a label for logs (`snack`, `toast`, or your own) | `.withPreset()` |
| `tags` | labels that group bars, to close them together | `.withTag()`, `.withTags()` |
| `progressState` | the progress of a task | `.withProgress()`, `.withLinearProgress()`, `.withCircularProgress()` |
| `behavior` | where, how long, which gestures: `FluentBarBehavior` | `.at...()`, `.swipeable()`, `.withPriority()` ... |
| `appearance` | how it looks: `FluentBarAppearance` | `.withTheme()`, `.withIcon()`, `.withBackground()` ... |
| `action` | the button: `FluentBarAction` | `.withAction()`, `.withCancelButton()` |
| `callbacks` | per-bar hooks: `FluentBarCallbacks` | `.onShow()`, `.onTap()`, `.onDismiss()` |

Parts that have no chain method are set through the objects themselves:

- `FluentBarAction`: `label` or `child`, `onPressed`, `closeOnAction`, `analyticsName`, `removeWhenProgressEnds`, `builder`, `throttleDuration`,
  `maxLines`, `overflow`, `loaderColor`, `loadingWidget`.
- `FluentBarCallbacks`: `onShow`, `onTap`, `onDismiss`, `onProgressCompleted`, `onProgressFailed`,
  `onProgressCanceled`, and custom haptics `customHaptic`, `customProgressCompletedHaptic`.
- `FluentBarAppearance` text and layout: `maxTitleLines`, `maxMessageLines`, `titleOverflow`,
  `messageOverflow`, `titleTextAlign`, `messageTextAlign`, `actionTextAlign`, `iconColor`,
  `iconSize`, `constraints`, `actionConstraints`. The rest is in the table under
  [Overriding settings](settings.md#overriding-settings).
- `FluentBarBehavior`: everything is in that table, plus `progressCompletedHaptic` and
  `withGestures(isSwipeEnabled:, dismissOnTap:)`.
- `withLinearProgress` and `withCircularProgress` take `value`, `state`, `showText`, `position`,
  `color`, `textEffect`, `successIconDuration` and `animationDuration` (circular also `size`). The
  default `position` is `bottom` for the line and `replaceIcon` for the ring.
- `FluentBarCloseButton`: `controller`, `icon`, `size` (18), `color`, `padding`, `semanticLabel`.
- `FluentBarUpdateRate` intervals: `low` 100 ms, `medium` 50, `high` 33, `fps60` 16, `fps120` 8; a
  custom interval is kept between 5 ms and 1 s.
- `FluentBarProgressTheme`: `style`, `position`, `showText`, `textAlign`, `textEffect`,
  `textEffectDuration`, `animationDuration`, `thickness`, `size`, `progressColor`,
  `trackDecoration`, `textStyle`, `successIcon`, `successIconColor`, `successIconDuration`,
  `labelBuilder`, `progressBuilder`, `announceUpdates`.

```dart
FluentBar.show<Order>(
  message: 'Order shipped',
  type: FluentBarType.success,
  payload: order,
  options: FluentBarOptions<Order>(
    action: FluentBarAction<Order>(label: 'Track', onPressed: (controller, order) => openTracking(order?.id)),
    callbacks: FluentBarCallbacks<Order>(onProgressCompleted: (item) => log('done')),
    appearance: const FluentBarAppearance<Order>(maxMessageLines: 2, messageOverflow: TextOverflow.ellipsis),
  ),
);
```

</details>

<details>
<summary><b>Enums</b> - every value</summary>

| Enum | Values |
|---|---|
| `FluentBarPosition` | `top`, `bottom`, `left`, `right`, `center` |
| `FluentBarPriority` | `low`, `normal`, `high`, `critical` |
| `FluentBarDuplicatePolicy` | `update`, `updateAndResetTimer`, `ignore`, `allow` |
| `FluentBarRelocationStrategy` | `queueNext`, `forceReplace`, `ignore` |
| `FluentBarEntranceAnimation` | `slide`, `fadeSlide`, `bouncingSlide`, `fade`, `scale`, `flip3d`, `elastic` |
| `FluentBarEffect` | `shake`, `bounce`, `pulse`, `heartbeat`, `custom` |
| `FluentBarHapticType` | `none`, `light`, `medium`, `heavy` |
| `FluentBarThemeMode` | `system`, `light`, `dark` |
| `FluentBarThemeStyle` | `auto`, `material`, `cupertino`, `windows` |
| `FluentBarTimeoutBarPosition` | `top`, `bottom` |
| `FluentBarTimeoutBarDirection` | `forward`, `reverse` |
| `FluentBarProgressStyle` | `linear`, `circular` |
| `FluentBarProgressPosition` | `top`, `bottom`, `left`, `right`, `replaceIcon` |
| `FluentBarProgressTextAlign` | `left`, `right`, `center` |
| `FluentBarProgressTextEffect` | `none`, `count`, `fade`, `roll`, `flip`, `pop` |
| `FluentBarProgressOutcome` | `completed`, `failed`, `canceled` |
| `FluentBarSemantics` | `announce`, `quiet`, `hidden` |
| `FluentBarBytesLabel` | `amount`, `percent`, `both` |
| `FluentBarLifecycleState` | `queued`, `showing`, `visible`, `hiding`, `dismissed`. Getters: `isQueued`, `isShowing`, `isVisible`, `isHiding`, `isDismissed`, `isOnScreen`, `isInteractive`, `isAnimating`, `isFinished` |
| `FluentBarDismissReason` | `timeout`, `swipe`, `tap`, `actionButton`, `closeButton`, `accessibility`, `manual`, `force`, `dropped`. Getters: `isByUser`, `isByCode`, `isAutomatic` |
| `FluentBarPauseReason` | `manual`, `loading`, `action`, `touch`, `background` |
| `FluentBarInteraction` | `tap`, `action`, `hold`, `swipe`, `close`, `accessibility` |
| `FluentBarAnalyticsEvent` | `requested`, `queued`, `shown`, `updated`, `ignoredDuplicate`, `relocated`, `tapped`, `actionTapped`, `paused`, `resumed`, `progressCompleted`, `progressFailed`, `progressCanceled`, `queueOverflow`, `dismissed`. Getters: `isLifecycle`, `isInteraction`, `isProgress`, `isRejected`, `isCountdown`, `hasMetrics` |
| `FluentBarErrorSeverity` | `warning`, `error`. Getters: `isWarning`, `isError` |
| `FluentBarErrorType` | see [Errors](errors.md) |
| `FluentBarUpdateRate` (a class with constants) | `low`, `medium`, `high`, `fps60`, `fps120`, or `FluentBarUpdateRate(interval)`, `.custom(interval)`, `.ms(milliseconds)` |

Progress states are classes: `FluentBarProgressState.value(0...1)` (`FluentBarProgressValue`),
`.fraction(current, total)` (`FluentBarProgressFraction`), `.bytes(received, total)`
(`FluentBarProgressBytes`), `.indeterminate()` (`FluentBarProgressIndeterminate`). `state.format()` gives the text the default label shows (`updateBytes` also takes a `label`: `FluentBarBytesLabel.amount`, `percent` or `both`), and
`FluentBarProgressLabel` is the widget that draws it with the text effects.

</details>

## Deprecated names

These names still work and are removed in 2.0. The analyzer points at each use.

| Old name | New name |
|---|---|
| `FluentBar.future` | `FluentBar.loading(...).showFuture(...)` |
| `mainActiveItem`, `mainQueue`, `mainQueueLength`, `mainQueueLengthNotifier` | `topActiveItem`, `topQueue`, `topQueueLength`, `topQueueLengthNotifier` |
| `updateItemPriority` | `setPriority` |
| `forceItem` | `force` |
| `forceItemFromQueue` | `forceQueued` |
| `QueueOperationResult` | `FluentBarQueueOperationResult` |
| `SmartQueueStrategy`, `FifoQueueStrategy`, `LifoQueueStrategy` | `FluentBarSmartQueueStrategy`, `FluentBarFifoQueueStrategy`, `FluentBarLifoQueueStrategy` |
| `dismissAndClear` | `closeAll(skipAnimation: true)` |
| `showItem(item)` | `item.show()` |
| `FluentBarActions` | `FluentBarAction` |
| `left`, `right` of `FluentBarPosition` | `centerLeft`, `centerRight` |
| `left`, `right` of `FluentBarProgressPosition` and `FluentBarProgressTextAlign` | `start`, `end` |
| `progressTheme`, `topInset`, `bottomInset` of `FluentBarConfig` (with `clearTopInset`, `clearBottomInset`) | `defaultProgressTheme`, `defaultTopInset`, `defaultBottomInset` (`clearDefaultTopInset`, `clearDefaultBottomInset`) |
| `defaultQueueStrategy` of `FluentBarConfig` | `queueStrategy` |
| `updateBehavior`, `updateAppearance` of the controller | `patchBehavior`, `patchAppearance` |
| `overlayState` of `controller.force`, `closeActive`, `closeLatest` and `closeAll` | leave it out |
| `overlayState` of `show`, the `show…` calls, `showFuture`, `future`, `force`, `forceQueued` and `show()` / `force()` on a draft or a shown bar | leave it out; bars are shown in the overlay of `FluentBarScope` |
| `FluentBarAction(maxActionLines:, actionOverflow:, actionLoaderColor:, actionLoadingWidget:)` | `maxLines`, `overflow`, `loaderColor`, `loadingWidget` |
| `actions` of a bar and of `FluentBarOptions` | `action` |
| `copyWith(clearActions:)` of a bar | `clearAction` |
| `updateActions` of the controller and the entry | `updateAction` |
| `actionsConstraints` of `FluentBarAppearance` and of a theme | `actionConstraints` |
| `isForce` of `FluentBarBehavior` and of the entry | `isForced` |
| `cancelProgress(fallbackMessage:, fallbackType:)` | `message`, `type` |
| `setPriority(newPriority:)` | `priority` |
| `haptic`, `progressCompletedHaptic` of `FluentBarCallbacks` | `customHaptic`, `customProgressCompletedHaptic` |
| `FluentBarConfig.defaultShowIcons` | `defaultShowIcon` |

In 2.0 the extensions `FluentBarItemExt`, `FluentBarItemActionsX` and `FluentBarItemBuilder` get
new names, listed in [Migrations](https://github.com/rtfmko/fluent_bar/blob/v1.3.0/doc/ai/migrations.md). They have no
deprecation period, because two extensions with the same members cannot live side by side. Code
that never names them does not change. The `clear...` flags of `copyWith` stay.
