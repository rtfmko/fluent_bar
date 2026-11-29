---
name: fluent_bar-migration
description: Use when upgrading fluent_bar from 1.0.x to 1.1.0, when the analyzer reports a deprecated fluent_bar member, or when code uses names such as FluentBar.future, mainQueue, forceItem or SmartQueueStrategy.
---

Version: 1.1.0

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

## Before and after

Old code, to be replaced:

```text
FluentBar.future<User>(api.save(), loading: 'Saving', success: f, error: g)
FluentBar.mainQueueLength
FluentBar.updateItemPriority(id: 'a', newPriority: p)
FluentBar.forceItemFromQueue(id: 'a')
const SmartQueueStrategy()
```

New code:

```dart
final User user = await FluentBar.loading<void>('Saving').showFuture(
  api.saveProfile(),
  success: (User u) => 'Saved',
  onError: (Object e, StackTrace s) => 'Failed',
);
final int waiting = FluentBar.topQueueLength;
FluentBar.setPriority(id: 'a', newPriority: FluentBarPriority.high);
FluentBar.forceQueued(id: 'a');
const FluentBarQueueStrategy strategy = FluentBarSmartQueueStrategy();
```

The old strategy names and `QueueOperationResult` are type aliases of the new classes. A class that `implements FluentBarQueueStrategy` and returns `QueueOperationResult` keeps working until 2.0.

`showFuture` returns the same future, so the result and the error reach the caller as before. `onError` also gets the stack trace.

## Tests

In widget tests call `FluentBarTester.reset()` from `package:fluent_bar/testing.dart` in `setUp`, instead of `FluentBar.dismissAndClear()` in `tearDown`.

```dart
setUp(FluentBarTester.reset);
```

## Coming in 2.0

- The extensions `FluentBarItemExt`, `FluentBarItemActionsX` and `FluentBarItemBuilder` get the new names `FluentBarItemShow`, `FluentBarEntryActions` and `FluentBarItemChain`. There is no deprecation period, because two extensions with the same members cannot live side by side. Code that never names them does not change.
- The `clear...` flags of `copyWith` (`FluentBarConfig`, `FluentBarBehavior`, `FluentBarAppearance`) are reviewed before 2.0. Do not build on the exact names of the flags.

## More

- [Migrations](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/migrations.md)
- [Changelog](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/CHANGELOG.md)
