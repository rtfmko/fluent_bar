## 1.3.1

Fixes for the look, the buttons, the progress indicator and screen readers. No API changes.

### Changed

* The action button and the close button react to a tap up to 48 dp around their center, as far as the bar itself reaches. They are drawn at the same size and the bar keeps its height. A tap right next to a button now triggers it; before, it counted as a tap on the bar (`onTap`, `dismissOnTap`). A tap on the text next to a button is still a tap on the bar.
* For a screen reader the action button is a button of its own next to the message. Before, it was part of the bar: the whole bar was read as a button, and as a disabled one while the action ran.
* The shadow of `FluentBarTheme.liquidGlass` is rounded like the bar. Before, its square corners showed behind the rounded ones.

### Fixed

* `FluentBarTheme.liquidGlass.copyWith(borderRadius:)` also applies to the clip, the blur and the shadow, not only to the background and the border.
* `copyWith(titleStyle:)` on a theme also changes the colors that follow the title by default: the icon, the progress indicator, the loader of the action and the countdown line.
* A widget returned by `progressBuilder`, a `successIcon`, a close icon, a `loadingWidget` or the icon shown after the success icon that throws while building, laying out or painting is reported and replaced by the default; Flutter's error widget no longer appears in the bar.
* A `progressBuilder` that throws or returns nothing leaves the built-in indicator with its full layout: a ring with text gets the room it needs, and a finished ring turns into the success icon.
* A screen reader reads the progress text as one label with the `roll` and `flip` effects, not character by character, and reads the percent once.
* The countdown line fades and folds away on `makePersistent()` instead of vanishing at once.
* A size just below the next unit is shown in that unit: `1 MB`, not `1024 KB`.
* In right-to-left layouts the progress indicator and its success icon are aligned to the right edge.

## 1.3.0

Fixes the known bugs of the queue, the lifecycle and the setup. Code written for 1.2.0 compiles without changes, with one exception: a `switch` over `FluentBarPauseReason` without a `default` needs the new `background` case (see Changed). The analyzer now points at the `overlayState` arguments (see Deprecated).

### Added

* `clearDefaultDismissDirection` in `FluentBarConfig.copyWith`.

### Changed

* **Breaking for an exhaustive `switch`:** new value `FluentBarPauseReason.background`. The countdown of a bar on screen holds while the app is in the background (hidden or paused), so a bar no longer expires unseen; `paused` / `resumed` report it with this reason. A `switch` over `FluentBarPauseReason` without a `default` stops compiling until it handles `background`.
* A `FluentBarScope` inside another one is reported once as a warning (`initialization`) and does nothing: bars show in the overlay of the outer scope, and the `config` and `appTheme` of the inner one are ignored. Before, the inner scope took every bar and replaced the global config. Keep one scope, at the top of the app.
* The insets of `FluentBarTopInset` and `FluentBarBottomInset` stay while a dialog, a popup or a bottom sheet is open; they are withdrawn only under another full screen.
* A bar on screen follows a change of its duration or persistence in the config (a new `defaultDuration`, a type made persistent), keeping the time it has already been shown. Before, the new timing applied only to bars shown later.

### Fixed

* `FluentBar.find` and `FluentBar.close` with an id reach a bar waiting with that id while a bar with the same id leaves the screen; `findByTag` and `closeTag` skip bars that are already leaving.
* `force()` on a bar that has already ended does nothing; before, it closed the bar on screen and could drop a waiting bar.
* With `enableMultiRegion: false`, `force()` on a bar left in the bottom region by the config change keeps it where it is instead of closing the other bar and holding it twice.
* A bar closed by a listener of its own state as it starts showing ends once, calls `onDismiss` and frees its region.
* A waiting bar that moves to the queue of another region (a new position) keeps that queue within `maxQueueLength`.
* With `enableMultiRegion: false` and bars left in both regions by the change, a forced bar waits while one of them is forced instead of closing the other and overfilling the queue.
* `closeTag` and `FluentBarOwner` remove the waiting bars of the tag before closing the shown ones, so none of them shows for a moment.
* `FluentBarTester.reset` also ends the bars that `onDismiss` callbacks show during the reset.
* A bar whose `onTap` turns loading on or closes it is no longer closed by `dismissOnTap` after the tap; a second tap while an async `onTap` runs is ignored.
* `await closeAll()`, `closeActive()` and `closeLatest()` complete after a bar that was already leaving is gone.
* After a failed insert into an overlay, the next waiting bar is shown.
* `FluentBar.initialize` applies its config (queue limit, regions, looks) to bars requested before it.
* A bar shown again after the app replaced its `FluentBarScope` keeps following the default position of the config.
* A bar leaving by timeout that a moving bar replaces (`forceReplace`) keeps its `timeout` reason; a `forceReplace` onto a region whose bar is moving away waits for it instead of ending it.
* A rebuild of the parent of `FluentBarScope` whose config has a function written inline (a builder, the label or progress builder of `defaultProgressTheme`) no longer undoes `patchConfig`: only the functions of the scope config are taken.

### Deprecated

Removed in 2.0; see [Migrations](https://github.com/rtfmko/fluent_bar/blob/v1.3.0/doc/ai/migrations.md).

* The `overlayState` of `show`, `showItem`, the `show…` calls, `showFuture`, `FluentBar.future`, `force`, `forceItem`, `forceQueued`, `forceItemFromQueue`, and of `show()` / `force()` on a draft and on a shown bar: leave it out, bars are shown in the overlay of `FluentBarScope`.

## 1.2.0

Works with every Flutter from 3.32: with Material and Cupertino of the SDK, with `material_ui` and `cupertino_ui`, and without any of them. The library no longer imports Material or Cupertino. Code written for 1.1.0 compiles without changes, except a class of the app that implements `FluentBarController` itself (see Deprecated).

### Added

* `appTheme` on `FluentBarScope` and `FluentBarScope.builder`, and `FluentBarAppTheme`: give the bars the brightness, text style, platform and close label of an app whose theme the library cannot find by itself. A field left out is found by the library.
* `FluentBarAppThemeProvider` does the same in an app without a `FluentBarScope`.
* The label of the close button is translated into the languages of Material also in apps without `MaterialLocalizations`.
* The color of text, icons and the countdown line on every level, without a theme of your own: `withTextStyle(title:, message:, action:)`, `withIconColor()` and `withTimeoutBar(color:)` on a bar, `titleStyle`, `messageStyle`, `actionStyle` and `timeoutBarColor` in `FluentBarAppearance`, `titleStyle`, `messageStyle`, `actionStyle` and `iconColor` on `FluentBarType` (next to its `timeoutBarColor`), `defaultTitleStyle`, `defaultMessageStyle`, `defaultActionStyle`, `defaultIconColor` and `defaultTimeoutBarColor` in `FluentBarConfig`. They resolve bar, then type, then config, then theme; a text style is merged over the one below, so `TextStyle(color: …)` changes only the color.
* `FluentBarAction`, `FluentBarPosition.centerLeft` and `centerRight`, `FluentBarProgressPosition.start` and `end`, `FluentBarProgressTextAlign.start` and `end`, `FluentBarConfig.defaultProgressTheme`, `defaultTopInset`, `defaultBottomInset`, `defaultShowIcon` and `queueStrategy`.
* New names for the action and the rest of the API, see Deprecated. `cancelProgress` also takes a `title`.

### Fixed

* In an app on `material_ui` or `cupertino_ui` without the compatibility bridge, a bar follows the brightness of the app instead of the system. On `material_ui` it also takes the font of the app.
* A rebuild of the app no longer rebuilds the bars on screen through `FluentBarScope`.
* A long action on a narrow screen leaves the text some room instead of running over the edge of the bar.
* A `reverseTransitionDuration` changed on a bar that is on screen is used when the bar leaves.
* Text a custom content leaves unstyled is readable on a dark bar in an app without a Material theme.

### Changed

* The `timeoutBarColor` of a type now beats the `timeoutBarColor` of a theme (set with `copyWith` or in a subclass), as the other settings of a type do. Built-in themes do not set it, so they look the same.
* Progress indicators are drawn by the library and look as before. A test that looks for `CircularProgressIndicator` or `LinearProgressIndicator` inside a bar finds `FluentBarTaskProgressWidget` instead, and a `ProgressIndicatorTheme` of the app no longer changes them (`FluentBarProgressTheme` does).

### Deprecated

Removed in 2.0. The old names work until then; see [Migrations](https://github.com/rtfmko/fluent_bar/blob/v1.2.0/doc/ai/migrations.md).

* `FluentBar.dismissAndClear`: use `closeAll(skipAnimation: true)`. `FluentBar.showItem`: use `item.show()`.
* `FluentBarActions`: use `FluentBarAction`.
* `FluentBarPosition.left` and `right`: use `centerLeft` and `centerRight`. `left` and `right` of `FluentBarProgressPosition` and `FluentBarProgressTextAlign`: use `start` and `end` (they were already mirrored in right-to-left languages).
* `FluentBarConfig.progressTheme`, `topInset`, `bottomInset` (with `clearTopInset`, `clearBottomInset`): use `defaultProgressTheme`, `defaultTopInset`, `defaultBottomInset`. `defaultQueueStrategy`: use `queueStrategy`.
* `FluentBarController.updateBehavior` and `updateAppearance`: use `patchBehavior` and `patchAppearance`. The `overlayState` of `force` on the controller, `closeActive`, `closeLatest` and `closeAll`: leave it out.
* `maxActionLines`, `actionOverflow`, `actionLoaderColor` and `actionLoadingWidget` of `FluentBarAction`: use `maxLines`, `overflow`, `loaderColor` and `loadingWidget`.
* `actions` of a bar and of `FluentBarOptions` (with `clearActions`): use `action` and `clearAction`. `updateActions`: use `updateAction`. `actionsConstraints` of `FluentBarAppearance` and of a theme: use `actionConstraints`.
* `isForce` of `FluentBarBehavior` and of the entry: use `isForced`, which is nullable in the behavior.
* `cancelProgress(fallbackMessage:, fallbackType:)`: use `message` and `type`. `setPriority(newPriority:)`: use `priority`; a call without a priority is reported as `invalidCall` and changes nothing.
* `haptic` and `progressCompletedHaptic` of `FluentBarCallbacks`: use `customHaptic` and `customProgressCompletedHaptic`, as in a type.
* `FluentBarConfig.defaultShowIcons`: use `defaultShowIcon`.
* A class that implements `FluentBarController` itself gets `updateAction` and new parameters of `cancelProgress` to add.

The `clear...` flags of `copyWith` stay in 2.0. What else changes in 2.0 is listed in Migrations.

## 1.1.0

### Added

* `FluentBar.closeLatest()` closes the bar that appeared last.
* `FluentBar.closeActive(position:)` closes the bar of one region. With `enableMultiRegion: false` it closes everything on screen.
* `FluentBarEntry.closed`, a future that completes once with the dismiss reason when the bar has ended, after `onDismiss`. It also completes for a bar that was dropped or removed while waiting.
* `FluentBarEntry.state`, `id`, `isOnScreen`, `position` and `priority` (both resolved).
* `showFuture` on a draft: `FluentBar.loading(...).showFuture(future, success:, onError:)`. `onError` gets the error and the stack trace. A draft without a progress gets an indeterminate one.
* `FluentBarConfig.debugLogFilter` and `debugLogger` choose what is printed in debug builds and where. Error handlers are not affected. A throwing filter or logger is caught. `copyWith` has `clearDebugLogFilter` and `clearDebugLogger`.
* `package:fluent_bar/testing.dart` with `FluentBarTester.reset()`, `useStopwatch` and `isBar` for widget tests.
* `FluentBar.setPriority`, `force`, `forceQueued`, `topActiveItem`, `topQueue`, `topQueueLength` and `topQueueLengthNotifier`.
* `FluentBarQueueOperationResult`, `FluentBarSmartQueueStrategy`, `FluentBarFifoQueueStrategy` and `FluentBarLifoQueueStrategy`.
* Agent Skills in `skills/` (`fluent_bar-setup`, `-showing`, `-progress`, `-queue`, `-theming`, `-testing`, `-migration`), installed into an app with `dart run skills@ get`.

### Changed

* On a narrow bar or with large text, the action under the text starts at the text edge. The icon and a centered close button move to the top.
* In widget tests use `FluentBarTester.reset()` instead of `FluentBar.dismissAndClear()` in `tearDown`.

### Deprecated

Removed in 2.0. The old names work until then; see [Migrations](https://github.com/rtfmko/fluent_bar/blob/v1.1.0/doc/ai/migrations.md).

* `FluentBar.future`: use `FluentBar.loading(...).showFuture(...)`.
* `mainActiveItem`, `mainQueue`, `mainQueueLength`, `mainQueueLengthNotifier`: use the `top...` names.
* `updateItemPriority`: use `setPriority`. `forceItem`: use `force`. `forceItemFromQueue`: use `forceQueued`.
* `QueueOperationResult`, `SmartQueueStrategy`, `FifoQueueStrategy`, `LifoQueueStrategy`: use the `FluentBar...` names.

In 2.0 the extensions `FluentBarItemExt`, `FluentBarItemActionsX` and `FluentBarItemBuilder` are renamed to `FluentBarItemShow`, `FluentBarEntryActions` and `FluentBarItemChain`, without a deprecation period. Two extensions with the same members cannot live side by side. The `clear...` flags of `copyWith` are reviewed before 2.0.

### Guarantees

* Version 2.0 will publish a list of guarantees: what the library promises whatever the app does. 1.1.0 meets them in part.

### Tests

* The tests are grouped by feature, with tests per guarantee, fuzz, chaos and stress tests, and golden images of every theme, layout and progress look (compared on Windows in CI).

## 1.0.1

Bug fixes. No API changes.

### Queue and lifecycle

* A waiting bar removed by `close`, `closeAll`, `closeTag`, `clearQueue`, `dismissAndClear` or a `FluentBarOwner` leaving the tree now ends like a shown bar: `onDismiss` runs once and `dismissed` fires once, with the reason given to the call (`closeAll(reason:)`, `close(id, reason:)` and `closeTag(reason:)` no longer drop it for waiting bars).
* A waiting bar pushed out of the queue (by a forced bar, a lower `maxQueueLength`, a queue strategy or a relocation) gets `queueOverflow`, then `dismissed` with `dropped`, and `onDismiss` once. Before, it got no `dismissed` event and no `onDismiss`.
* The `onDismiss` and the events of waiting bars run after the call that ended them has finished with the queues, so a bar shown from such an `onDismiss` is not removed by that call.
* A bar that cannot be inserted into the overlay ends with `onDismiss` too (reason `manual`), like any other bar that ends.
* `FluentBar.forceItem` and forcing a bar find duplicates the way `show` does: forcing the id of a bar on screen or in the queue updates that bar instead of putting the id in two places.
* An `ignore` duplicate of a waiting progress bar passes on only its progress; it no longer changes the waiting bar's priority.
* `updateConfig`, `patchConfig` and a rebuilt `FluentBarScope` with an equal config do nothing: no rebuild of the bars, no queue rebalance.

### Errors

* With no error handler registered, errors (not warnings) go to `FlutterError.reportError`, in release builds too. Before, they were only printed in debug builds.
* A content widget (`withContent`, a type's `builder`, `defaultBuilder`), a custom icon or an action widget that throws while building, laying out or painting is reported and replaced by the default; Flutter's error widget no longer appears in the bar.
* `updateValue` / `updateFraction` with a value out of range, and `shake` / `pulse` with a non-finite intensity, are ignored and reported as an `invalidCall` warning instead of failing an assert. The asserts on `FluentBarProgressState.value` and `fraction` are gone.
* A theme's `isDarkMode` is called through the error handler: a throw is reported once per theme as `darkMode`; a theme subclass gets the light variant, a `copyWith(isDarkMode:)` the answer of the base theme.
* Listening to the notifiers of a bar that has ended no longer throws.
* Unpaired UTF-16 surrogates in a title, message, action label or progress label are replaced with U+FFFD instead of breaking the text.

### Progress

* `failProgress(isPersistent: false)` lets a persistent bar leave by its timer.
* `completeProgress` after `failProgress` takes the success type, unless a type is given.
* A progress re-show with the same id and no title removes the title.
* A completed ring leaves one icon; a linear indicator in place of the icon shows its whole label (`3 / 8`, `40%`); the label inside a ring is larger.

### Layout and look

* On very small screens and at large text scales the bar clips its content instead of overflowing.
* On narrow bars the action moves under the text, so the message keeps a usable width; the action keeps its state when it moves.
* `windows` theme, dark: the action text has a readable colour.
* The action throttle counts a fixed window from the last accepted tap, on the library clock.

### Docs and package

* The docs now match the code: corrected signatures, defaults and behaviour, and every public member is described in the guide for people and the guide for AI assistants.
* Working files no longer ship in the package (7 MB less).

## 1.0.0

Initial release.

* Bars shown in an overlay above the navigator: `FluentBarScope`, `FluentBarObserver` or a navigator key. No `BuildContext` needed.
* Three ways to show a bar: one-liners (`FluentBar.showSuccess`), a chain (`FluentBar.info(...).withTitle(...).show()`), and a full `FluentBar.show`.
* Presets: `snack`, `toast`, `banner`, `loading`.
* Two regions (top and bottom) with their own queues, priorities, forced bars and queue strategies (`smart`, `fifo`, `lifo`, custom).
* Duplicate policies (`update`, `updateAndResetTimer`, `ignore`, `allow`) and a custom duplicate comparator.
* Live updates of a visible bar through its controller, its entry (texts, look, behavior, duration with `updateDuration`, `addDuration`, `subtractDuration`), or a re-show with the same id; relocation between regions with a strategy.
* Progress: linear and circular indicators, value / fraction / bytes / indeterminate states, complete / fail / cancel outcomes, `FluentBar.future`.
* Actions with async handlers, a loader on the button and throttling; `analyticsName` gives a button a stable key in analytics (`action_name`).
* An optional close button: `.withCloseButton()`, `FluentBarType.showCloseButton`, `FluentBarConfig.defaultShowCloseButton`, styled by the theme, its icon set by the bar, the type (`FluentBarType.closeIcon`) or the theme, and `FluentBarCloseButton` for custom content.
* Themes: `material`, `cupertino`, `windows`, `minimal`, `modern`, `liquidGlass`, `copyWith`, and custom themes. Types: built-in, `copyWith`, custom, and global `typeOverrides`.
* One resolution order for every setting: the bar, then its type, then `FluentBarConfig`.
* Builders for content, position, transition, attention effect, progress indicator, label and action.
* `FluentBarTopInset` and `FluentBarBottomInset`; bottom bars stay above the on-screen keyboard.
* Getters on `FluentBarLifecycleState` (`isQueued`, `isShowing`, `isVisible`, `isHiding`, `isDismissed`, `isOnScreen`, `isInteractive`, `isAnimating`, `isFinished`) and on `FluentBarAnalyticsEvent` (`isLifecycle`, `isInteraction`, `isProgress`, `isRejected`, `isCountdown`, `hasMetrics`) and on `FluentBarDismissReason` (`isByUser`, `isByCode`, `isAutomatic`) and on `FluentBarErrorSeverity` (`isWarning`, `isError`).
* Tags: `.withTag()`, `FluentBar.closeTag()`, `FluentBar.findByTag()` and the `FluentBarOwner` widget, which closes the bars of a screen when it leaves the tree.
* `.withCancelButton()`: a Cancel action for a bar with progress, with the loader, the cancellation and the clean-up built in; `FluentBarActions.removeWhenProgressEnds` for your own buttons. `failProgress(retryLabel:, onRetry:)` offers a second try on the same bar; with only one of the two the bar fails without a Retry button and an `invalidCall` warning is reported.
* The dismiss gesture of a screen reader closes a bar with its own reason, `FluentBarDismissReason.accessibility`.
* Analytics events and per-bar metrics; error handlers with isolation of user callbacks, builders, themes and types. Nothing is thrown back at the caller: a call with arguments that do not fit together is reported as `FluentBarErrorType.invalidCall` and takes the safe way.
* Accessibility: `FluentBarSemantics` (`announce`, `quiet`, `hidden`) on the bar (`.withSemantics()`), the type and the config; progress values are not read out on every update; live region for screen readers, system "reduce motion" support, pause on touch.
* A guide for AI coding assistants that ships with the package: `AI_GUIDE.md` (rules and an index), one topic per file in `doc/ai/`, `doc/ai/migrations.md` for renamed API, a pointer for `AGENTS.md` in `ai/AGENTS.md`, and `llms.txt`.
