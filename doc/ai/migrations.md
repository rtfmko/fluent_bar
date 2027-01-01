# Migrations

Version: 1.3.1. Read this when code written for fluent_bar does not compile after an update, or
when the analyzer reports a deprecated member of fluent_bar.

Every renamed or removed public member is listed here. Its old name stays in the code with
`@Deprecated('Use <new name> instead')` for at least one minor version before it is removed, so
the analyzer points at every place to change.

To migrate: search the code for the text in the "Search for" column and rewrite each match as
shown in "Before → After". Use the new name in new code, never the deprecated one.

| Old name | New name | Deprecated in | Removed in | Search for | Before → After |
|---|---|---|---|---|---|
| `FluentBar.future` | `FluentBar.loading(...).showFuture(...)` | 1.1.0 | 2.0 | `FluentBar.future` | `FluentBar.future<User>(api.save(), loading: 'Saving', success: f, error: g)` → `FluentBar.loading<void>('Saving').showFuture(api.save(), success: f, onError: (e, st) => g(e))` |
| `FluentBar.mainActiveItem` | `topActiveItem` | 1.1.0 | 2.0 | `mainActiveItem` | `FluentBar.mainActiveItem` → `FluentBar.topActiveItem` |
| `FluentBar.mainQueue` | `topQueue` | 1.1.0 | 2.0 | `mainQueue` | `FluentBar.mainQueue` → `FluentBar.topQueue` |
| `FluentBar.mainQueueLength` | `topQueueLength` | 1.1.0 | 2.0 | `mainQueueLength` | `FluentBar.mainQueueLength` → `FluentBar.topQueueLength` |
| `FluentBar.mainQueueLengthNotifier` | `topQueueLengthNotifier` | 1.1.0 | 2.0 | `mainQueueLengthNotifier` | `FluentBar.mainQueueLengthNotifier` → `FluentBar.topQueueLengthNotifier` |
| `FluentBar.updateItemPriority` | `setPriority` | 1.1.0 | 2.0 | `updateItemPriority` | `FluentBar.updateItemPriority(id: 'a', newPriority: p)` → `FluentBar.setPriority(id: 'a', priority: p)` |
| `FluentBar.forceItem` | `force` | 1.1.0 | 2.0 | `FluentBar.forceItem` | `FluentBar.forceItem(item)` → `FluentBar.force(item)` |
| `FluentBar.forceItemFromQueue` | `forceQueued` | 1.1.0 | 2.0 | `forceItemFromQueue` | `FluentBar.forceItemFromQueue(id: 'a')` → `FluentBar.forceQueued(id: 'a')` |
| `QueueOperationResult` | `FluentBarQueueOperationResult` | 1.1.0 | 2.0 | `QueueOperationResult` | `QueueOperationResult(queue: q)` → `FluentBarQueueOperationResult(queue: q)` |
| `SmartQueueStrategy` | `FluentBarSmartQueueStrategy` | 1.1.0 | 2.0 | `SmartQueueStrategy` | `const SmartQueueStrategy()` → `const FluentBarSmartQueueStrategy()` |
| `FifoQueueStrategy` | `FluentBarFifoQueueStrategy` | 1.1.0 | 2.0 | `FifoQueueStrategy` | `const FifoQueueStrategy()` → `const FluentBarFifoQueueStrategy()` |
| `LifoQueueStrategy` | `FluentBarLifoQueueStrategy` | 1.1.0 | 2.0 | `LifoQueueStrategy` | `const LifoQueueStrategy()` → `const FluentBarLifoQueueStrategy()` |
| `FluentBar.dismissAndClear` | `closeAll(skipAnimation: true)` | 1.2.0 | 2.0 | `dismissAndClear` | `FluentBar.dismissAndClear()` → `FluentBar.closeAll(skipAnimation: true)` |
| `FluentBar.showItem` | `item.show()` | 1.2.0 | 2.0 | `showItem` | `FluentBar.showItem(item)` → `item.show()` |
| `FluentBarActions` | `FluentBarAction` | 1.2.0 | 2.0 | `FluentBarActions` | `FluentBarActions(label: 'Undo')` → `FluentBarAction(label: 'Undo')` |
| `FluentBarPosition.left`, `right` | `centerLeft`, `centerRight` | 1.2.0 | 2.0 | `FluentBarPosition.left` | `FluentBarPosition.left` → `FluentBarPosition.centerLeft` |
| `FluentBarProgressPosition.left`, `right` | `start`, `end` | 1.2.0 | 2.0 | `FluentBarProgressPosition.left` | `FluentBarProgressPosition.right` → `FluentBarProgressPosition.end` |
| `FluentBarProgressTextAlign.left`, `right` | `start`, `end` | 1.2.0 | 2.0 | `FluentBarProgressTextAlign.left` | `FluentBarProgressTextAlign.left` → `FluentBarProgressTextAlign.start` |
| `FluentBarConfig.progressTheme` | `defaultProgressTheme` | 1.2.0 | 2.0 | `progressTheme` | `FluentBarConfig(progressTheme: t)` → `FluentBarConfig(defaultProgressTheme: t)`; the field of a bar and of a type keeps its name |
| `FluentBarConfig.topInset`, `bottomInset` | `defaultTopInset`, `defaultBottomInset` | 1.2.0 | 2.0 | `topInset` | `config.copyWith(topInset: 96)` → `config.copyWith(defaultTopInset: 96)`; the field of a bar and of a type keeps its name |
| `copyWith(clearTopInset:, clearBottomInset:)` of `FluentBarConfig` | `clearDefaultTopInset`, `clearDefaultBottomInset` | 1.2.0 | 2.0 | `clearTopInset` | `clearTopInset: true` → `clearDefaultTopInset: true` |
| `FluentBarConfig.defaultQueueStrategy` | `queueStrategy` | 1.2.0 | 2.0 | `defaultQueueStrategy` | `FluentBarConfig(defaultQueueStrategy: s)` → `FluentBarConfig(queueStrategy: s)` |
| `controller.updateBehavior` | `patchBehavior`, `makePersistent`, `updateDuration` | 1.2.0 | 2.0 | `updateBehavior` | `controller.updateBehavior(behavior: b)` → `controller.patchBehavior((_) => b)`; `updateBehavior(isPersistent: true)` → `makePersistent()` |
| `controller.updateAppearance` | `patchAppearance` | 1.2.0 | 2.0 | `updateAppearance` | `controller.updateAppearance(a)` → `controller.patchAppearance((_) => a)` |
| `overlayState` of `controller.force` | none | 1.2.0 | 2.0 | `force(overlayState` | `controller.force(overlayState: o)` → `controller.force()` |
| `FluentBarAction(maxActionLines:, actionOverflow:, actionLoaderColor:, actionLoadingWidget:)` | `maxLines`, `overflow`, `loaderColor`, `loadingWidget` | 1.2.0 | 2.0 | `maxActionLines` | `FluentBarAction(label: 'Undo', maxActionLines: 2)` → `FluentBarAction(label: 'Undo', maxLines: 2)`; the methods of a theme keep their names |
| `actions` of a bar and of `FluentBarOptions` | `action` | 1.2.0 | 2.0 | `actions:` | `item.copyWith(actions: a)` → `item.copyWith(action: a)` |
| `copyWith(clearActions:)` of a bar | `clearAction` | 1.2.0 | 2.0 | `clearActions` | `clearActions: true` → `clearAction: true` |
| `updateActions` of the controller and the entry | `updateAction` | 1.2.0 | 2.0 | `updateActions` | `entry.updateActions(a)` → `entry.updateAction(a)` |
| `actionsConstraints` of `FluentBarAppearance` and of a theme | `actionConstraints` | 1.2.0 | 2.0 | `actionsConstraints` | `FluentBarAppearance(actionsConstraints: c)` → `FluentBarAppearance(actionConstraints: c)`; a theme that overrides the old method keeps working |
| `isForce` of `FluentBarBehavior` and of the entry | `isForced` | 1.2.0 | 2.0 | `isForce` | `FluentBarBehavior(isForce: true)` → `FluentBarBehavior(isForced: true)`; in the behavior it is `bool?` and `null` is not set |
| `cancelProgress(fallbackMessage:, fallbackType:)` | `message`, `type` | 1.2.0 | 2.0 | `fallbackMessage` | `entry.cancelProgress(fallbackMessage: 'Cancelled')` → `entry.cancelProgress(message: 'Cancelled')` |
| `setPriority(newPriority:)` | `priority` | 1.2.0 | 2.0 | `newPriority` | `FluentBar.setPriority(id: 'a', newPriority: p)` → `FluentBar.setPriority(id: 'a', priority: p)` |
| `haptic`, `progressCompletedHaptic` of `FluentBarCallbacks` | `customHaptic`, `customProgressCompletedHaptic` | 1.2.0 | 2.0 | `FluentBarCallbacks` | `FluentBarCallbacks(haptic: f)` → `FluentBarCallbacks(customHaptic: f)`; the fields of a behavior and of a type keep their names |
| `FluentBarConfig.defaultShowIcons` | `defaultShowIcon` | 1.2.0 | 2.0 | `defaultShowIcons` | `FluentBarConfig(defaultShowIcons: false)` → `FluentBarConfig(defaultShowIcon: false)` |
| `overlayState` of `closeActive`, `closeLatest`, `closeAll` | none | 1.2.0 | 2.0 | `overlayState` | `FluentBar.closeAll(overlayState: o)` → `FluentBar.closeAll()` |
| `overlayState` of `show`, `showItem`, `showInfo` and the other `show…` calls, `showFuture`, `FluentBar.future`, `force`, `forceItem`, `forceQueued`, `forceItemFromQueue`, `show()` / `force()` on a draft and on a shown bar | none: wrap the app in `FluentBarScope` | 1.3.0 | 2.0 | `overlayState` | `item.show(overlayState: o)` → `item.show()` |

The queue strategies and the result of a queue operation are type aliases of the new classes, so a
class that `implements FluentBarQueueStrategy` and returns `QueueOperationResult` keeps working
until 2.0. `FluentBar.future` is replaced by `showFuture` on a draft: the result of the future and its
error reach the caller as before, and `onError` also gets the stack trace.

The renamed enum values are the same values in 1.x: `FluentBarPosition.left == FluentBarPosition.centerLeft`, and a
`switch` may use either name. `FluentBarActions` is a type alias of `FluentBarAction`.

## Changes in 1.2.0 to know about

- Progress indicators are drawn by the library. A test that looks for `CircularProgressIndicator` or
  `LinearProgressIndicator` inside a bar does not find it: look for `FluentBarTaskProgressWidget`.
- A class that implements `FluentBarController` itself (a hand-written mock) needs `updateAction` and the new
  parameters of `cancelProgress`. A mock that extends `Fake` and does not override them needs nothing.
- A `ProgressIndicatorTheme` of the app does not change the indicators of bars; use `FluentBarProgressTheme`.
- The brightness, font and platform of the app are found without Material; if a bar does not match the app, see
  "The theme of the app" in [look.md](look.md).

## Changes in 1.3.0 to know about

- `FluentBarPauseReason` has a new value `background`. A `switch` over it without a `default` stops compiling until it
  handles `background` (the countdown of a bar holds while the app is hidden or paused).
- A `FluentBarScope` inside another one does nothing and reports a warning (`initialization`): keep one scope, at the top
  of the app. Its `config` and `appTheme` are ignored.
- The insets of `FluentBarTopInset` and `FluentBarBottomInset` stay under a dialog, a popup or a bottom sheet.

## Changes in 1.3.1 to know about

- A tap next to the action or the close button, up to 48 dp around its center, triggers the button; before, it was a tap on the bar.
- The action button is its own semantics node: a test that looks for the action label in the node of the bar must look at the button.
- The shadow of `FluentBarTheme.liquidGlass` is rounded: golden files of an app that show it change.

## Coming in 2.0

- The extensions `FluentBarItemExt`, `FluentBarItemActionsX` and `FluentBarItemBuilder` get new names
  in 2.0: `FluentBarItemShow`, `FluentBarEntryActions` and `FluentBarItemChain`. They have no
  deprecation period, because two extensions with the same members cannot live side by side. Code
  that never names them does not change.
- `.name` of the renamed enum values changes (`left` becomes `centerLeft` or `start`). Do not store it.
- These change in place, an old and a new form cannot live side by side: `show()` returns an entry
  that is never `null`; `patchAppearance` returns `FluentBarAppearance<T>`; `onTap` keeps its name and also gets
  the controller (`(controller, payload)`, as `onPressed` of an action); the margins and paddings of themes become `EdgeInsetsGeometry`; members marked `@internal` go away.
- New enum values: corner positions, a pause while the app is not on screen, the swap of two waiting bars. A
  `switch` without `default` (or `_`) needs a branch for them.
- `maxQueueLength` becomes 20 by default; a bar gets a height limit; a value that cannot work is reported and replaced.
- An update that does not set `isForced` leaves a forced bar forced.
- The `clear...` flags of `copyWith` stay.
