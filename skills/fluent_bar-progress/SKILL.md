---
name: fluent_bar-progress
description: Use when a fluent_bar must show progress for a download, upload or long task, wrap a Future (showFuture), or offer a Cancel or Retry button.
---

Version: 1.1.0

# Progress bars

## Rules

1. Progress values are fractions from 0.0 to 1.0, not percents. A bad value (`updateValue(1.2)`, `.fraction(5, 3)`) is ignored and reported as an `invalidCall` warning. `withLinearProgress(value:)` clamps for you.
2. A bar with unfinished progress never times out. End it with `completeProgress`, `failProgress` or `cancelProgress`. Then the normal countdown starts.
3. For downloads and uploads use `entry.updateBytes(received, total)`. Do not convert to a fraction yourself. A `null`, zero or negative total means "size unknown".
4. Give the bar an `id`. Showing it again with the same `id` and a progress updates it in place.
5. Do not smooth or throttle updates. The indicator animates by distance.
6. For a Cancel button use `withCancelButton`. Do not hand-write `withAction('Cancel', closeOnAction: false, ...)`.
7. For a Retry button use `failProgress(retryLabel:, onRetry:)`. Do not build it with `updateActions` and `makePersistent`. Pass both `retryLabel` and `onRetry`, or neither.
8. Whether progress is endless or filled is decided by the state: `indeterminate()`, bytes without a total, or `withLinearProgress()` without a value are endless.

## Show and update

```dart
final entry = FluentBar.info<void>('Uploading photos')
    .withId('upload')
    .withLinearProgress(value: 0, showText: true)
    .show();

entry?.updateValue(0.42);
entry?.controller.updateProgress(const FluentBarProgressState.fraction(3, 8));
entry?.updateBytes(3200000, 50000000);
```

States: `FluentBarProgressState.value(0.4)`, `.fraction(current, total)`, `.bytes(received, total)`, `.indeterminate()`. Use `withCircularProgress()` for a ring. A ring shows only the percent.

## Finish

```dart
final entry = FluentBar.find('upload');
entry?.completeProgress(message: 'Uploaded', type: FluentBarType.success);
entry?.failProgress(message: 'Upload failed');
entry?.cancelProgress(fallbackMessage: 'Upload cancelled', fallbackType: FluentBarType.warning);
entry?.cancelProgress(dismiss: true);
```

- Reaching the total with `updateBytes` completes the progress.
- `cancelProgress` on a bar whose progress has ended changes nothing. Only `dismiss: true` still closes it.
- A screen reader does not read every percent. To announce the result, give the bar a new message in `completeProgress`.

## A Future

```dart
final user = await FluentBar.loading<void>('Saving').showFuture(
  api.saveProfile(),
  success: (user) => 'Profile of ${user.name} saved',
  onError: (error, stackTrace) => 'Could not save',
);
```

`showFuture` is a call on a draft, so the chain sets title, id and look. A draft without progress gets an indeterminate one. It returns the same future: the result and the error still reach the caller. Without `success` or `onError` the text stays and only the type changes. Other parameters: `successType`, `errorType`, `overlayState`.

## Cancel button

```dart
final entry = FluentBar.info<void>('Downloading the map')
    .withId('download')
    .withLinearProgress(value: 0, showText: true)
    .withCancelButton(
      'Cancel',
      onCancel: () => download.cancel(),
      canceledMessage: 'Download cancelled',
      canceledType: FluentBarType.warning,
    )
    .show();

download.onProgress = (received, total) => entry?.updateBytes(received, total);
```

After a tap, late updates of the stopped task are ignored, `failProgress` included. A cancelled request usually ends with an error, so do not special-case it. The button leaves when the progress ends.

## Failure with Retry

```dart
void startDownload() {
  final entry = FluentBar.info<void>('Downloading the map')
      .withId('map')
      .withLinearProgress(value: 0, showText: true)
      .withCancelButton('Cancel', onCancel: () => task.cancel(), canceledMessage: 'Download cancelled')
      .show();

  task.start(
    onProgress: (received, total) => entry?.updateBytes(received, total),
    onDone: () => entry?.completeProgress(message: 'Map downloaded', type: FluentBarType.success),
    onError: () => entry?.failProgress(
      message: 'Download failed',
      type: FluentBarType.warning,
      retryLabel: 'Retry',
      onRetry: startDownload,
    ),
  );
}
```

A bar with a Retry button is held on screen until the user answers. `onRetry` is called without being awaited, so it may be the whole task. Restart by showing the bar again with the same `id` and a progress. It is updated in place.

## Common mistakes

| Symptom | Cause and fix |
|---|---|
| Progress shows the wrong number | Percents were passed. Use 0.0 to 1.0. |
| Bar never closes | Progress was never completed, failed or cancelled. |
| No Retry button | Only one of `retryLabel` and `onRetry` was passed. |
| The ring shows `42%`, not `3 / 8` | In `replaceIcon` position a ring shows only the percent. Use another position, for example `FluentBarProgressPosition.bottom`. |

## More

- [Progress guide](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/progress.md)
- [Changing a bar after it is shown](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/live-bars.md)
- [Recipes for dio, bloc and others](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/recipes.md)
