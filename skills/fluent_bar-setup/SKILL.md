---
name: fluent_bar-setup
description: Use when adding fluent_bar to a Flutter app, when no bar appears on screen, or when setting global defaults (FluentBarConfig, FluentBarScope, navigator key, observer, insets, debug logging).
---

Version: 1.1.0

# Set up fluent_bar

## Rules

1. Set up an overlay once. Without it nothing is shown: the library reports a warning and keeps the bars in the queue.
2. Prefer `MaterialApp(builder: FluentBarScope.builder())`. Bars then live above the navigator and survive route changes.
3. Import only `package:fluent_bar/fluent_bar.dart`. Never import `package:fluent_bar/src/...`.
4. No `BuildContext` is needed to show a bar. Call `FluentBar.showInfo(...)` from widgets, blocs, services or `main()`.
5. Do not wrap library calls in try/catch. User callbacks, builders, themes and types are guarded: a throw is reported to the error handlers and a default is used.
6. Settings resolve in one order: the bar, then its type, then the global config. Put a value in the config only when it should apply to every bar.
7. `copyWith(null)` keeps a value. To clear one, use the `clear...` flag of `copyWith`.

## Pick one overlay setup

```dart
// A. Recommended.
MaterialApp(builder: FluentBarScope.builder(config: const FluentBarConfig()), home: const Home());

// B. Navigator overlay through an observer.
MaterialApp(navigatorObservers: [FluentBarObserver.instance], home: const Home());

// C. Your own navigator key.
final navigatorKey = GlobalKey<NavigatorState>();
FluentBar.initialize(config: const FluentBarConfig(), navigatorKey: navigatorKey);
MaterialApp(navigatorKey: navigatorKey, home: const Home());
```

Bars requested before the overlay exists wait in the queue and appear when it exists.

## Change the config

The config can be set at any time, also before `runApp`.

```dart
FluentBar.updateConfig(const FluentBarConfig(defaultPosition: FluentBarPosition.bottom));
FluentBar.patchConfig((c) => c.copyWith(maxQueueLength: 5));
```

A config equal to the current one changes nothing. `FluentBarScope` applies its config again only when it differs from the previous one.

Common fields: `defaultPosition` (top), `defaultDuration` (4 s), `defaultTheme`, `defaultThemeMode`, `defaultShowCloseButton` (false), `maxQueueLength` (15 per region), `enableMultiRegion` (true), `defaultQueueStrategy`, `defaultDuplicatePolicy`.

## Keep bars clear of the app chrome

Wrap the app bar and the bottom bar once. Heights are measured automatically.

```dart
Scaffold(
  appBar: FluentBarTopInset(child: AppBar(title: const Text('Inbox'))),
  bottomNavigationBar: FluentBarBottomInset(child: NavigationBar(destinations: destinations)),
);
```

Bottom bars also rise above the keyboard on their own. A bar shown while a dialog covers the screen can use `.withInsets(bottom: 80)`.

## Debug output

In debug builds every error report is printed. Change what is printed with the config. Error handlers still get every report.

```dart
FluentBar.patchConfig(
  (c) => c.copyWith(
    debugLogFilter: (error) => error.type != FluentBarErrorType.queueOverflow,
    debugLogger: (line) => logger.fine(line),
  ),
);
FluentBar.addErrorHandler((FluentBarException error, StackTrace stackTrace) {
  if (error.severity.isWarning) return;
  crashReporter.record(error.error, stackTrace, reason: error.type.displayName);
});
```

Clear them with `copyWith(clearDebugLogFilter: true)` and `clearDebugLogger: true`. Use the getters `severity.isWarning` and `severity.isError`, not `==`.

## Common mistakes

| Symptom | Cause and fix |
|---|---|
| Nothing appears | No overlay. Add `FluentBarScope.builder()`, the observer or a navigator key. |
| Bar covers the app bar or the bottom navigation | Wrap them in `FluentBarTopInset` and `FluentBarBottomInset`. |
| Settings set earlier are lost | A later `copyWith(appearance: ...)` replaced the whole object. |
| A bar of a screen stays after the screen closes | Tag the bar with `.withTag` and wrap the screen in `FluentBarOwner`. |

## More

- [Setup guide for assistants](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/setup.md)
- [Global config](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/settings.md)
- [Errors and debug logging](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/errors.md)
- [Troubleshooting](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/troubleshooting.md)
