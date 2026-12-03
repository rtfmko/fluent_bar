---
name: fluent_bar-showing
description: Use when showing, updating, finding or closing a fluent_bar notification (snackbar, toast, banner, loading bar), adding an action or close button, or waiting for a bar to end.
---

Version: 1.2.0

# Show and change bars

## Rules

1. Use the shortest form that does the job: a one-liner, then the chain, then the full `show(...)`.
2. Do not pass a `BuildContext`. Call `FluentBar...` from anywhere.
3. To change a bar that is on screen, update it. Do not show a second one. Use the returned `FluentBarEntry`, `FluentBar.find(id)`, or show again with the same `id`.
4. Showing again with the same `id` replaces the whole item. Repeat everything the bar needs, `persistent()` included. Only a running progress is carried over.
5. Give an `id` to every bar you will update, close or de-duplicate later.
6. Use the same type argument for all bars that share an `id`. `info<void>` and `info<Order>` with one id are different bars.
7. Do not wrap `show()` in try/catch. Callbacks are guarded.
8. `show` returns `null` only when the bar was dropped (the queue is full).
9. An omitted or `null` argument keeps a value. To remove one, use `clearTitle: true`, `removeAction()` or `makePersistent()`.
10. To change one setting of a shown bar use `patchBehavior` or `patchAppearance` and return a copy of the given object; a new object replaces all the settings.
11. Use the getters of enums (`state.isOnScreen`, `reason.isByUser`) instead of `==`.

## Show

```dart
FluentBar.showInfo('Profile saved');
FluentBar.showSuccess('Done', title: 'Upload', id: 'upload');
FluentBar.showWarning('Low storage');
FluentBar.showError('Payment failed');

FluentBar.success('Order #1042 has been shipped')
    .withTitle('On its way')
    .withAction('Track', onPressed: (controller, payload) => openTracking())
    .withTimeoutBar()
    .withDuration(const Duration(seconds: 6))
    .atBottom()
    .show();
```

Presets: `FluentBar.snack` / `showSnack`, `toast` / `showToast`, `banner` / `showBanner` (persistent, pinned at the top), `loading` / `showLoading`. A name without `show` returns a draft for a chain that ends with `.show()`.

`withDuration` turns `persistent` off, so the order matters. `.persistent().withDuration(d)` is a timed bar. `.withDuration(d).persistent()` stays.

## Action and close button

```dart
FluentBar.info<void>('Message deleted')
    .withId('deleted')
    .withAction('Undo', onPressed: (controller, payload) async => restore(), closeOnAction: false, analyticsName: 'undo')
    .withCloseButton()
    .show();
```

- `withAction` describes the whole button. A second call replaces the label and the handler.
- `closeOnAction: true` (default) closes the bar at the tap, before `onPressed` runs. For "loader, then close" pass `false` and call `controller.close()` at the end.
- An async `onPressed` shows a loader and ignores repeated taps. Do not add your own debounce.
- The close button only closes the bar and never stops a task. For "Cancel" use `.withCancelButton()`.

## Change a bar on screen

```dart
final entry = FluentBar.info<void>('Saving').withId('save').persistent().show();

entry?.update(title: 'Almost there', message: 'Uploading attachments');
entry?.controller.updateContent(type: FluentBarType.success, message: 'Saved');
entry?.addDuration(const Duration(seconds: 5));
entry?.update(clearTitle: true);
entry?.removeAction();
entry?.makePersistent();
entry?.patchBehavior((b) => b.copyWith(position: FluentBarPosition.bottom));
entry?.patchAppearance((a) => a.copyWith(backgroundColor: Colors.teal));
entry?.shake();
entry?.close();

FluentBar.find('save')?.controller.updateContent(message: 'Saved');
```

## Find and close

```dart
FluentBar.close('save');
FluentBar.closeLatest();
FluentBar.closeActive();
FluentBar.closeActive(position: FluentBarPosition.bottom);
FluentBar.closeTag('checkout');
FluentBar.closeAll();
FluentBar.clearQueue();
```

- `closeLatest` closes the bar that appeared last and does nothing when none is on screen.
- `closeActive(position:)` closes one region. `bottom` is the bottom region, any other position is the top one.
- `closeTag` returns the count and removes queued bars too. `clearQueue` drops waiting bars only.
- Closing from code gives the dismiss reason `manual`. Pass `reason:` when another is more accurate.
- These calls are safe in `initState`, `build` and `dispose`. Do not add `addPostFrameCallback`.

## Wait for the end of a bar

`entry.closed` completes once with the dismiss reason, after `onDismiss`. It also completes for a bar that was dropped or removed while waiting.

```dart
final entry = FluentBar.info<void>('Message deleted').withAction('Undo', onPressed: (_, _) => restore()).show();
if (entry != null && await entry.closed != FluentBarDismissReason.actionButton) deleteForGood();
```

Getters of an entry: `state`, `id`, `isOnScreen`, `position` and `priority` (both resolved).

```dart
final current = FluentBar.find('save');
if (current != null && current.state.isVisible) startReading();
if (current != null && !current.state.isFinished) current.update(message: 'Almost done');
```

## Accessibility

A bar is a live region and is read out when it appears or when its text changes. Use `.withSemantics(FluentBarSemantics.quiet)` for bars that repeat what the screen shows. Do not use `hidden` unless the user asks.

## Common mistakes

| Symptom | Cause and fix |
|---|---|
| A second bar instead of an update | Missing or different `id`, policy `allow`, or a different type argument. |
| Bar never closes | Unfinished progress, `persistent()`, a `banner`, or `isPersistent: true`. |
| Taps on the bar do nothing | `dismissOnTap(false)`, a `toast`, `banner` or `loading` preset, or the bar is loading. |
| Icon animates on every update | A different glyph each time. The same `Icon(glyph)` re-created does not animate. |
| A bar keeps the old language | Texts are plain strings. Show the bar again with the same `id`. |

## More

- [Showing a bar](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/showing.md)
- [Changing a bar after it is shown](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/live-bars.md)
- [Every per-bar option](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/options.md)
- [Troubleshooting](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/troubleshooting.md)
