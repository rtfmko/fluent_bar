# Migrations

Version: 1.1.0. Read this when code written for fluent_bar does not compile after an update, or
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
| `FluentBar.updateItemPriority` | `setPriority` | 1.1.0 | 2.0 | `updateItemPriority` | `FluentBar.updateItemPriority(id: 'a', newPriority: p)` → `FluentBar.setPriority(id: 'a', newPriority: p)` |
| `FluentBar.forceItem` | `force` | 1.1.0 | 2.0 | `FluentBar.forceItem` | `FluentBar.forceItem(item)` → `FluentBar.force(item)` |
| `FluentBar.forceItemFromQueue` | `forceQueued` | 1.1.0 | 2.0 | `forceItemFromQueue` | `FluentBar.forceItemFromQueue(id: 'a')` → `FluentBar.forceQueued(id: 'a')` |
| `QueueOperationResult` | `FluentBarQueueOperationResult` | 1.1.0 | 2.0 | `QueueOperationResult` | `QueueOperationResult(queue: q)` → `FluentBarQueueOperationResult(queue: q)` |
| `SmartQueueStrategy` | `FluentBarSmartQueueStrategy` | 1.1.0 | 2.0 | `SmartQueueStrategy` | `const SmartQueueStrategy()` → `const FluentBarSmartQueueStrategy()` |
| `FifoQueueStrategy` | `FluentBarFifoQueueStrategy` | 1.1.0 | 2.0 | `FifoQueueStrategy` | `const FifoQueueStrategy()` → `const FluentBarFifoQueueStrategy()` |
| `LifoQueueStrategy` | `FluentBarLifoQueueStrategy` | 1.1.0 | 2.0 | `LifoQueueStrategy` | `const LifoQueueStrategy()` → `const FluentBarLifoQueueStrategy()` |

The queue strategies and the result of a queue operation are type aliases of the new classes, so a
class that `implements FluentBarQueueStrategy` and returns `QueueOperationResult` keeps working
until 2.0. `FluentBar.future` is replaced by `showFuture` on a draft: the result of the future and its
error reach the caller as before, and `onError` also gets the stack trace.

## Coming in 2.0

- The extensions `FluentBarItemExt`, `FluentBarItemActionsX` and `FluentBarItemBuilder` get new names
  in 2.0: `FluentBarItemShow`, `FluentBarEntryActions` and `FluentBarItemChain`. They have no
  deprecation period, because two extensions with the same members cannot live side by side. Code
  that never names them does not change.
- The `clear...` flags of `copyWith` (`FluentBarConfig`, `FluentBarBehavior`, `FluentBarAppearance`) are
  reviewed before 2.0. Do not build on the exact names of the flags.
