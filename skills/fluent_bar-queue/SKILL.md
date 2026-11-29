---
name: fluent_bar-queue
description: Use when several fluent_bar bars can appear at once and the order matters (regions, priorities, forced bars, duplicates and the same id, tags for one screen, queue length, or a custom queue strategy).
---

Version: 1.1.0

# Queue, priority and duplicates

## Rules

1. There are two regions, top (positions `top`, `left`, `right`, `center`) and bottom. Each shows one bar at a time and has its own queue. A top bar and a bottom bar can be visible together.
2. The region follows `position` (bar, type, config), not `positionBuilder`. A builder only moves where the bar is drawn.
3. Waiting bars never stack. The next bar appears when the bar in its region closes.
4. Do not build your own queue, timers or `Future.delayed` chains. Use priority, `force` and the duplicate policy.
5. Update a bar by `id` instead of showing many similar bars. This keeps the queue short.
6. `maxQueueLength` is per region (1 to 100, default 15). A regular bar that does not fit is dropped, whatever its priority: `show()` returns `null`, handlers get a warning and analytics gets `queueOverflow`.
7. A forced bar closes the bar on screen (dismiss reason `force`) and appears at once. Use it rarely.
8. Use the new names: `setPriority`, `force`, `forceQueued`, `topQueue`, `topActiveItem`, `FluentBar...QueueStrategy`.

## Priority and forcing

```dart
FluentBar.error<void>('Connection lost').withPriority(FluentBarPriority.critical).show();
FluentBar.error<void>('Session expired').forced().show();
FluentBar.forceQueued(id: 'sync');
FluentBar.setPriority(id: 'sync', newPriority: FluentBarPriority.high);
```

`force` and `forceQueued` make the bar forced from then on. A forced bar on screen makes another forced bar wait.

## Order of waiting bars

Set it with `defaultQueueStrategy`.

- `FluentBarSmartQueueStrategy` (default): forced first, then by priority (`critical`, `high`, `normal`, `low`), then in the order of requests.
- `FluentBarFifoQueueStrategy`: order of requests, forced bars first.
- `FluentBarLifoQueueStrategy`: newest first.

```dart
FluentBar.patchConfig((c) => c.copyWith(defaultQueueStrategy: const FluentBarFifoQueueStrategy()));
```

Your own order extends `FluentBarQueueStrategy`. `onEnqueue` returns the new queue (entries left out are dropped). `onDequeue` returns the next bar and the rest.

```dart
class NewestFirstStrategy extends FluentBarQueueStrategy {
  const NewestFirstStrategy();

  @override
  FluentBarQueueOperationResult onEnqueue({
    required List<FluentBarEntry<dynamic>> queue,
    required FluentBarEntry<dynamic> incoming,
    required FluentBarConfig config,
  }) => FluentBarQueueOperationResult(queue: [incoming, ...queue].take(config.maxQueueLength).toList(), shouldForce: incoming.isForce);

  @override
  (FluentBarEntry<dynamic>?, List<FluentBarEntry<dynamic>>) onDequeue({
    required List<FluentBarEntry<dynamic>> queue,
    required FluentBarConfig config,
  }) => queue.isEmpty ? (null, queue) : (queue.first, queue.sublist(1));
}
```

## Duplicates

The same bar is what `duplicateComparator` says. Without one it is the same `id`. Bars without an `id` are the same when their content is fully equal. Both regions are searched, so the same `id` with another position updates and moves the bar.

| Policy | Result |
|---|---|
| `update` (default) | the existing bar takes the new content, the countdown goes on |
| `updateAndResetTimer` | the same, and the countdown starts over |
| `ignore` | the new bar is discarded. A changed progress still gets through |
| `allow` | always a separate bar |

```dart
FluentBar.info<void>('Syncing').withId('sync').withDuplicatePolicy(FluentBarDuplicatePolicy.updateAndResetTimer).show();
```

- A duplicate replaces the existing bar as a whole. Only a running progress is carried over.
- With `allow`, calls by `id` reach the first bar with that id. For one specific bar use its entry.
- Bars with different payload types are never duplicates, and the library warns with `payloadTypeMismatch`.

## Look at the queue

Use `FluentBar.activeItems`, `topActiveItem`, `bottomActiveItem`, `allQueue`, `topQueue`, `bottomQueue` and the `...QueueLength` getters. For widgets use the `allQueueLengthNotifier`, `topQueueLengthNotifier` and `bottomQueueLengthNotifier` listenables.

## Bars that belong to a screen

Bars are drawn above every navigator and survive `pop` and tab switches. Tag a bar that makes sense only on one screen, and let the screen own the tag.

```dart
FluentBarOwner(tag: 'checkout', child: const CheckoutBody());

FluentBar.error<void>('Card declined').withTag('checkout').show();
```

- `FluentBarOwner` closes every bar with its tag, shown and queued, when it leaves the tree.
- You set the tag by hand with `.withTag`. The owner does not tag bars.
- Do not tag bars that should outlive the screen, such as "Saved" or "Sent".
- A tag is not a priority. A forced or higher-priority bar still replaces a tagged one.

## Common mistakes

| Symptom | Cause and fix |
|---|---|
| `show()` returned `null` | The queue of the region was full. Raise `maxQueueLength`, or update a bar by `id`. |
| A second bar instead of an update | Missing or different `id`, policy `allow`, or a different type argument. |
| A bar waits although the other region is free | The region follows `position`. Set `.atBottom()` for a bar drawn at the bottom. |
| A bar left the screen after its position changed | The target region was busy and `queueNext` made it wait. Use `FluentBarRelocationStrategy.forceReplace`. |

## More

- [Queue guide](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/queue.md)
- [Troubleshooting](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/troubleshooting.md)
