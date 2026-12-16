---
name: fluent_bar-migration
description: Use when upgrading fluent_bar to 1.1.0, 1.2.0 or 1.3.0, when the analyzer reports a deprecated fluent_bar member, or when code uses names such as FluentBar.future, mainQueue, forceItem, SmartQueueStrategy, FluentBarActions or dismissAndClear.
---

Version: 1.3.0

# Migrate fluent_bar

## Rules

1. Every renamed public member keeps its old name with `@Deprecated('Use <new name> instead')` for at least one minor version. The analyzer points at every place to change.
2. Use the new name in all new code. Never write a deprecated name.
3. To migrate, search the code for the text in the "Search for" column and rewrite each match as shown.
4. Old names are removed in 2.0. Migrate before updating to 2.0.
5. Do not rename anything by guessing. If a name is not in the table, read `lib/` of the installed package.

## Renamed in 1.1.0

| Old name | New name | Search for |
|---|---|---|
| `FluentBar.future` | `FluentBar.loading(...).showFuture(...)` | `FluentBar.future` |
| `FluentBar.mainActiveItem` | `topActiveItem` | `mainActiveItem` |
| `FluentBar.mainQueue` | `topQueue` | `mainQueue` |
| `FluentBar.mainQueueLength` | `topQueueLength` | `mainQueueLength` |
| `FluentBar.mainQueueLengthNotifier` | `topQueueLengthNotifier` | `mainQueueLengthNotifier` |
| `FluentBar.updateItemPriority` | `setPriority` | `updateItemPriority` |
| `FluentBar.forceItem` | `force` | `FluentBar.forceItem` |
| `FluentBar.forceItemFromQueue` | `forceQueued` | `forceItemFromQueue` |
| `QueueOperationResult` | `FluentBarQueueOperationResult` | `QueueOperationResult` |
| `SmartQueueStrategy` | `FluentBarSmartQueueStrategy` | `SmartQueueStrategy` |
| `FifoQueueStrategy` | `FluentBarFifoQueueStrategy` | `FifoQueueStrategy` |
| `LifoQueueStrategy` | `FluentBarLifoQueueStrategy` | `LifoQueueStrategy` |

## Renamed in 1.2.0 (and `overlayState`, deprecated in 1.3.0)

| Old name | New name | Search for |
|---|---|---|
| `FluentBar.dismissAndClear` | `closeAll(skipAnimation: true)` | `dismissAndClear` |
| `FluentBar.showItem` | `item.show()` | `showItem` |
| `FluentBarActions` | `FluentBarAction` | `FluentBarActions` |
| `FluentBarPosition.left`, `right` | `centerLeft`, `centerRight` | `FluentBarPosition.left` |
| `FluentBarProgressPosition.left`, `right` | `start`, `end` | `FluentBarProgressPosition.left` |
| `FluentBarProgressTextAlign.left`, `right` | `start`, `end` | `FluentBarProgressTextAlign.left` |
| `FluentBarConfig.progressTheme` | `defaultProgressTheme` | `progressTheme` |
| `FluentBarConfig.topInset`, `bottomInset` | `defaultTopInset`, `defaultBottomInset` | `topInset` |
| `copyWith(clearTopInset:, clearBottomInset:)` of `FluentBarConfig` | `clearDefaultTopInset`, `clearDefaultBottomInset` | `clearTopInset` |
| `FluentBarConfig.defaultQueueStrategy` | `queueStrategy` | `defaultQueueStrategy` |
| `controller.updateBehavior` | `patchBehavior`, `makePersistent`, `updateDuration` | `updateBehavior` |
| `controller.updateAppearance` | `patchAppearance` | `updateAppearance` |
| `overlayState` of `controller.force` | none | `force(overlayState` |
| `FluentBarAction(maxActionLines:, actionOverflow:, actionLoaderColor:, actionLoadingWidget:)` | `maxLines`, `overflow`, `loaderColor`, `loadingWidget` | `maxActionLines` |
| `actions` of a bar and of `FluentBarOptions` | `action` | `actions:` |
| `copyWith(clearActions:)` of a bar | `clearAction` | `clearActions` |
| `updateActions` of the controller and the entry | `updateAction` | `updateActions` |
| `actionsConstraints` of `FluentBarAppearance` and of a theme | `actionConstraints` | `actionsConstraints` |
| `isForce` of `FluentBarBehavior` and of the entry | `isForced` | `isForce` |
| `cancelProgress(fallbackMessage:, fallbackType:)` | `message`, `type` | `fallbackMessage` |
| `setPriority(newPriority:)` | `priority` | `newPriority` |
| `haptic`, `progressCompletedHaptic` of `FluentBarCallbacks` | `customHaptic`, `customProgressCompletedHaptic` | `FluentBarCallbacks` |
| `FluentBarConfig.defaultShowIcons` | `defaultShowIcon` | `defaultShowIcons` |
| `overlayState` of `closeActive`, `closeLatest`, `closeAll` | none | `overlayState` |
| `overlayState` of `show`, the `show…` calls, `showFuture`, `FluentBar.future`, `force`, `forceQueued`, `show()` / `force()` on a draft and on a shown bar | none: wrap the app in `FluentBarScope` | `overlayState` |

`progressTheme`, `topInset` and `bottomInset` are renamed only in `FluentBarConfig`. On a bar and on a type they keep their names. `haptic` and `progressCompletedHaptic` are renamed only in `FluentBarCallbacks`, `actionOverflow`, `actionLoaderColor` and `actionLoadingWidget` only in `FluentBarAction`: the fields of a behavior and of a type and the methods of a theme keep their names.

## Before and after

Old code, to be replaced:

```text
FluentBar.future<User>(api.save(), loading: 'Saving', success: f, error: g)
FluentBar.mainQueueLength
FluentBar.updateItemPriority(id: 'a', newPriority: p)
FluentBar.forceItemFromQueue(id: 'a')
const SmartQueueStrategy()
FluentBar.dismissAndClear()
FluentBar.patchConfig((c) => c.copyWith(topInset: 96));
controller.updateBehavior(behavior: b)
entry.updateActions(null)
entry.cancelProgress(fallbackMessage: 'Cancelled')
```

New code:

```dart
final User user = await FluentBar.loading<void>('Saving').showFuture(
  api.saveProfile(),
  success: (User u) => 'Saved',
  onError: (Object e, StackTrace s) => 'Failed',
);
final int waiting = FluentBar.topQueueLength;
FluentBar.setPriority(id: 'a', priority: FluentBarPriority.high);
FluentBar.forceQueued(id: 'a');
const FluentBarQueueStrategy strategy = FluentBarSmartQueueStrategy();
await FluentBar.closeAll(skipAnimation: true);
FluentBar.patchConfig((c) => c.copyWith(defaultTopInset: 96));
FluentBar.find('a')?.patchBehavior((_) => const FluentBarBehavior(position: FluentBarPosition.bottom));
FluentBar.find('a')?.updateAction(null);
FluentBar.find('a')?.cancelProgress(message: 'Cancelled');
```

The old strategy names and `QueueOperationResult` are type aliases of the new classes. A class that `implements FluentBarQueueStrategy` and returns `QueueOperationResult` keeps working until 2.0.

`showFuture` returns the same future, so the result and the error reach the caller as before. `onError` also gets the stack trace.

## Tests

In widget tests call `FluentBarTester.reset()` from `package:fluent_bar/testing.dart` in `setUp`, instead of `FluentBar.dismissAndClear()` in `tearDown`. Since 1.2.0 a test finds the indicator of a bar by `FluentBarTaskProgressWidget`, not by `CircularProgressIndicator`.

```dart
setUp(FluentBarTester.reset);
```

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

## More

- [Migrations](https://github.com/rtfmko/fluent_bar/blob/v1.3.0/doc/ai/migrations.md)
- [Changelog](https://github.com/rtfmko/fluent_bar/blob/v1.3.0/CHANGELOG.md)
