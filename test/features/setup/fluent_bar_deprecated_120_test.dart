import 'dart:async';

import 'package:fluent_bar/src/widgets/fluent_bar_action_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  for (final bool isOldCall in <bool>[true, false]) {
    for (final bool isLeaving in <bool>[false, true]) {
      testWidgets('${isOldCall ? 'dismissAndClear' : 'closeAll(skipAnimation: true)'} ends everything at once${isLeaving ? ', a leaving bar too' : ''}', (WidgetTester tester) async {
        await harness.boot(tester, config: const FluentBarConfig());
        final List<String> ended = <String>[];
        FluentBarEntry<void>? show(String id, FluentBarPosition position) =>
            FluentBar.info<void>(id, id: id).at(position).persistent().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => ended.add('$id ${metrics.dismissReason.name}')).show();
        show('top', FluentBarPosition.top);
        show('bottom', FluentBarPosition.bottom);
        show('top waits', FluentBarPosition.top);
        show('bottom waits', FluentBarPosition.bottom);
        await harness.settle(tester);
        if (isLeaving) {
          FluentBar.close('top');
          await tester.pump(const Duration(milliseconds: 50));
        }

        if (isOldCall) {
          // ignore: deprecated_member_use_from_same_package
          FluentBar.dismissAndClear();
        } else {
          unawaited(FluentBar.closeAll(skipAnimation: true));
        }

        expect(FluentBar.activeItems, isEmpty);
        expect(FluentBar.allQueueLength, 0);
        expect(ended, unorderedEquals(<String>['top manual', 'bottom manual', 'top waits manual', 'bottom waits manual']));
        await tester.pump();
        expect(find.byType(Text), findsNothing);
        await harness.cleanup(tester);
      });
    }
  }

  test('the old names of the config give and take the same values', () {
    const FluentBarQueueStrategy strategy = FluentBarFifoQueueStrategy();
    const FluentBarProgressTheme look = FluentBarProgressTheme(showText: true);
    // ignore: deprecated_member_use_from_same_package
    const FluentBarConfig old = FluentBarConfig(topInset: 1, bottomInset: 2, defaultQueueStrategy: strategy, progressTheme: look);
    const FluentBarConfig renamed = FluentBarConfig(defaultTopInset: 1, defaultBottomInset: 2, queueStrategy: strategy, defaultProgressTheme: look);

    expect(old, renamed);
    expect(old.hashCode, renamed.hashCode);
    // ignore: deprecated_member_use_from_same_package
    expect(<Object?>[renamed.topInset, renamed.bottomInset, renamed.defaultQueueStrategy, renamed.progressTheme], <Object?>[1, 2, strategy, look]);
    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarConfig().copyWith(topInset: 1, bottomInset: 2, defaultQueueStrategy: strategy, progressTheme: look), renamed);
    expect(const FluentBarConfig().copyWith(defaultTopInset: 1, defaultBottomInset: 2, queueStrategy: strategy, defaultProgressTheme: look), renamed);
    expect(renamed.copyWith(), renamed);
    // ignore: deprecated_member_use_from_same_package
    expect(renamed.copyWith(clearTopInset: true, clearBottomInset: true), renamed.copyWith(clearDefaultTopInset: true, clearDefaultBottomInset: true));
    expect(renamed.copyWith(clearDefaultTopInset: true).defaultTopInset, isNull);
    expect(renamed.copyWith(clearDefaultBottomInset: true).defaultBottomInset, isNull);
  });

  testWidgets('FluentBarActions and showItem do what the new names do', (WidgetTester tester) async {
    await harness.boot(tester);
    // ignore: deprecated_member_use_from_same_package
    const FluentBarActions<void> actions = FluentBarActions<void>(label: 'Undo');
    // ignore: deprecated_member_use_from_same_package
    FluentBar.showItem<void>(FluentBar.info<void>('shown').persistent().copyWith(actions: actions));
    await harness.settle(tester);
    expect(find.text('shown'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(actions, isA<FluentBarAction<void>>());
    await harness.cleanup(tester);
  });

  testWidgets('a patch that returns a new object does what the update methods do', (WidgetTester tester) async {
    await harness.boot(tester);
    const FluentBarBehavior behavior = FluentBarBehavior(dismissOnTap: false);
    const FluentBarAppearance<void> appearance = FluentBarAppearance<void>(backgroundColor: Colors.teal);
    for (final bool isOld in <bool>[true, false]) {
      final FluentBarEntry<void> entry = FluentBar.info<void>('a', id: 'a').persistent().swipeable(false).withoutIcon().show()!;
      await harness.settle(tester);
      if (isOld) {
        entry.controller
          // ignore: deprecated_member_use_from_same_package
          ..updateBehavior(behavior: behavior)
          // ignore: deprecated_member_use_from_same_package
          ..updateAppearance(appearance);
      } else {
        entry.controller
          ..patchBehavior((FluentBarBehavior current) => behavior)
          ..patchAppearance((FluentBarAppearance<void> current) => appearance);
      }
      expect(entry.item.behavior, behavior, reason: 'old: $isOld');
      expect(entry.item.appearance, appearance, reason: 'old: $isOld');
      await FluentBar.closeAll(skipAnimation: true);
      await harness.settle(tester);
    }
    await harness.cleanup(tester);
  });

  testWidgets('the old names of the positions are the same values', (WidgetTester tester) async {
    // ignore: deprecated_member_use_from_same_package
    expect(<Object>[FluentBarPosition.left, FluentBarPosition.right], <Object>[FluentBarPosition.centerLeft, FluentBarPosition.centerRight]);
    // ignore: deprecated_member_use_from_same_package
    expect(<Object>[FluentBarProgressPosition.left, FluentBarProgressPosition.right], <Object>[FluentBarProgressPosition.start, FluentBarProgressPosition.end]);
    // ignore: deprecated_member_use_from_same_package
    expect(<Object>[FluentBarProgressTextAlign.left, FluentBarProgressTextAlign.right], <Object>[FluentBarProgressTextAlign.start, FluentBarProgressTextAlign.end]);
  });

  for (final TextDirection direction in TextDirection.values) {
    for (final FluentBarProgressPosition position in <FluentBarProgressPosition>[FluentBarProgressPosition.start, FluentBarProgressPosition.end]) {
      testWidgets('a progress at the ${position == FluentBarProgressPosition.start ? 'start' : 'end'} is mirrored in ${direction.name}', (WidgetTester tester) async {
        await harness.boot(tester, textDirection: direction);
        FluentBar.info<void>('text', id: 'x').persistent().withCircularProgress(value: 0.5, position: position, showText: false).show();
        await harness.settle(tester);
        await harness.frames(tester);

        final double ring = tester.getCenter(find.byType(FluentBarTaskProgressWidget)).dx;
        final double text = tester.getCenter(find.text('text')).dx;
        final bool isFirst = position == FluentBarProgressPosition.start;
        expect(ring < text, isFirst == (direction == TextDirection.ltr));
        await harness.cleanup(tester);
      });
    }
  }

  test('the old names of an action give and take the same values', () {
    const Widget loading = SizedBox();
    // ignore: deprecated_member_use_from_same_package
    const FluentBarAction<void> old = FluentBarAction<void>(maxActionLines: 3, actionOverflow: TextOverflow.fade, actionLoaderColor: Colors.teal, actionLoadingWidget: loading);
    const FluentBarAction<void> renamed = FluentBarAction<void>(maxLines: 3, overflow: TextOverflow.fade, loaderColor: Colors.teal, loadingWidget: loading);
    expect(old, renamed);
    expect(old.loadingWidget, same(loading));
    // ignore: deprecated_member_use_from_same_package
    expect(<Object?>[renamed.maxActionLines, renamed.actionOverflow, renamed.actionLoaderColor, renamed.actionLoadingWidget], <Object?>[3, TextOverflow.fade, Colors.teal, loading]);
    // ignore: deprecated_member_use_from_same_package
    final FluentBarAction<void> copied = const FluentBarAction<void>().copyWith(maxActionLines: 3, actionOverflow: TextOverflow.fade, actionLoaderColor: Colors.teal, actionLoadingWidget: loading);
    expect(copied, renamed);
    expect(copied.loadingWidget, same(loading));
    expect(const FluentBarAction<void>().copyWith(maxLines: 3, overflow: TextOverflow.fade, loaderColor: Colors.teal, loadingWidget: loading), renamed);
    expect(renamed.copyWith(), renamed);
    expect(renamed.copyWith().loadingWidget, same(loading));
  });

  test('actions and clearActions of a bar are action and clearAction', () {
    const FluentBarAction<void> button = FluentBarAction<void>(label: 'Undo');
    const FluentBarAction<void> other = FluentBarAction<void>(label: 'Retry');
    // ignore: deprecated_member_use_from_same_package
    final FluentBarItem<void> old = FluentBarItem<void>(type: FluentBarType.info, message: 'm', actions: button);
    expect(old.action, same(button));
    // ignore: deprecated_member_use_from_same_package
    expect(old.actions, same(button));
    expect(old.copyWith().action, same(button));
    // ignore: deprecated_member_use_from_same_package
    expect(old.copyWith(actions: other).action, same(other));
    expect(old.copyWith(action: other).action, same(other));
    // ignore: deprecated_member_use_from_same_package
    expect(old.copyWith(clearActions: true).action, isNull);
    expect(old.copyWith(clearAction: true).action, isNull);
    // ignore: deprecated_member_use_from_same_package
    const FluentBarOptions<void> options = FluentBarOptions<void>(actions: button);
    expect(options.action, same(button));
    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarOptions<void>(action: button).actions, same(button));
  });

  test('isForce is isForced, and a behavior without it is not forced', () {
    // ignore: deprecated_member_use_from_same_package
    const FluentBarBehavior old = FluentBarBehavior(isForce: true);
    expect(old, const FluentBarBehavior(isForced: true));
    // ignore: deprecated_member_use_from_same_package
    expect(old.isForce, isTrue);
    expect(old.copyWith().isForced, isTrue);
    expect(old.copyWith(isForced: false).isForced, isFalse);
    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarBehavior().copyWith(isForce: true).isForced, isTrue);
    expect(const FluentBarBehavior().isForced, isNull);
    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarBehavior().isForce, isFalse);
    expect(const FluentBarBehavior(), const FluentBarBehavior(isForced: false));
    expect(const FluentBarBehavior().hashCode, const FluentBarBehavior(isForced: false).hashCode);
    expect(const FluentBarBehavior(isForced: true).withGestures(isSwipeEnabled: null, dismissOnTap: null).isForced, isTrue);
  });

  test('the old names of the custom haptics, the icons and the limits of the action', () {
    void first() {}
    void second() {}
    // ignore: deprecated_member_use_from_same_package
    final FluentBarCallbacks<void> old = FluentBarCallbacks<void>(haptic: first, progressCompletedHaptic: second);
    expect(<Object?>[old.customHaptic, old.customProgressCompletedHaptic], <Object?>[first, second]);
    // ignore: deprecated_member_use_from_same_package
    expect(<Object?>[old.haptic, old.progressCompletedHaptic], <Object?>[first, second]);
    expect(<Object?>[old.copyWith().customHaptic, old.copyWith().customProgressCompletedHaptic], <Object?>[first, second]);
    // ignore: deprecated_member_use_from_same_package
    final FluentBarCallbacks<void> copied = const FluentBarCallbacks<void>().copyWith(haptic: first, progressCompletedHaptic: second);
    expect(<Object?>[copied.customHaptic, copied.customProgressCompletedHaptic], <Object?>[first, second]);
    final FluentBarCallbacks<void> renamed = old.copyWith(customHaptic: second, customProgressCompletedHaptic: first);
    expect(<Object?>[renamed.customHaptic, renamed.customProgressCompletedHaptic], <Object?>[second, first]);

    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarConfig(defaultShowIcons: false), const FluentBarConfig(defaultShowIcon: false));
    expect(const FluentBarConfig().defaultShowIcon, isTrue);
    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarConfig(defaultShowIcon: false).defaultShowIcons, isFalse);
    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarConfig().copyWith(defaultShowIcons: false).defaultShowIcon, isFalse);
    expect(const FluentBarConfig(defaultShowIcon: false).copyWith().defaultShowIcon, isFalse);

    const BoxConstraints limits = BoxConstraints(maxWidth: 70);
    // ignore: deprecated_member_use_from_same_package
    const FluentBarAppearance<void> look = FluentBarAppearance<void>(actionsConstraints: limits);
    expect(look, const FluentBarAppearance<void>(actionConstraints: limits));
    expect(look.copyWith().actionConstraints, limits);
    // ignore: deprecated_member_use_from_same_package
    expect(look.actionsConstraints, limits);
    // ignore: deprecated_member_use_from_same_package
    expect(const FluentBarAppearance<void>().copyWith(actionsConstraints: limits).actionConstraints, limits);
  });

  for (final (String name, FluentBarTheme theme) in <(String, FluentBarTheme)>[
    // ignore: deprecated_member_use_from_same_package
    ('an overridden old method', const _OldTheme()),
    ('an overridden old method, copied', const _OldTheme().copyWith(iconSize: (_, _, _) => 20)),
    ('an overridden new method', const _NewTheme()),
    // ignore: deprecated_member_use_from_same_package
    ('the old argument of copyWith', FluentBarTheme.material.copyWith(actionsConstraints: (_, _, _) => const BoxConstraints(maxWidth: 70))),
    ('the new argument of copyWith', FluentBarTheme.material.copyWith(actionConstraints: (_, _, _) => const BoxConstraints(maxWidth: 70))),
  ]) {
    testWidgets('a theme limits the action by $name', (WidgetTester tester) async {
      await harness.boot(tester);
      FluentBar.info<void>('m', id: 'm').persistent().withTheme(theme).withAction('A label that is longer than the limit').show();
      await harness.settle(tester);
      expect(tester.getSize(find.byType(FluentBarActionButton<void>)).width, lessThanOrEqualTo(70));
      final BuildContext context = tester.element(find.text('m'));
      expect(theme.actionConstraints(context, FluentBarType.info).maxWidth, 70);
      if (theme is! _NewTheme) {
        // ignore: deprecated_member_use_from_same_package
        expect(theme.actionsConstraints(context, FluentBarType.info).maxWidth, 70);
      }
      await harness.cleanup(tester);
    });
  }

  testWidgets('updateActions replaces and removes the action', (WidgetTester tester) async {
    await harness.boot(tester);
    final FluentBarEntry<void> entry = FluentBar.info<void>('m', id: 'm').persistent().show()!;
    await harness.settle(tester);
    // ignore: deprecated_member_use_from_same_package
    entry.updateActions(const FluentBarAction<void>(label: 'One'));
    await harness.settle(tester);
    expect(find.text('One'), findsOneWidget);
    // ignore: deprecated_member_use_from_same_package
    entry.controller.updateActions(const FluentBarAction<void>(label: 'Two'));
    await harness.settle(tester);
    expect(find.text('Two'), findsOneWidget);
    // ignore: deprecated_member_use_from_same_package
    entry.controller.updateActions(null);
    await harness.settle(tester);
    expect(entry.item.action, isNull);
    await harness.cleanup(tester);
  });

  for (final bool isEntry in <bool>[true, false]) {
    testWidgets('cancelProgress of ${isEntry ? 'the entry' : 'the controller'} takes the old and the new texts', (WidgetTester tester) async {
      await harness.boot(tester);
      FluentBarEntry<void> start() => FluentBar.loading<void>('Uploading', id: 'm').show()!;
      FluentBarEntry<void> entry = start();
      await harness.settle(tester);
      if (isEntry) {
        // ignore: deprecated_member_use_from_same_package
        entry.cancelProgress(fallbackMessage: 'Old', fallbackType: FluentBarType.warning);
      } else {
        // ignore: deprecated_member_use_from_same_package
        entry.controller.cancelProgress(fallbackMessage: 'Old', fallbackType: FluentBarType.warning);
      }
      expect((entry.item.message, entry.item.type, entry.item.title), ('Old', FluentBarType.warning, null));
      await FluentBar.closeAll(skipAnimation: true);
      await harness.settle(tester);

      entry = start();
      await harness.settle(tester);
      if (isEntry) {
        entry.cancelProgress(message: 'New', title: 'Title', type: FluentBarType.error);
      } else {
        entry.controller.cancelProgress(message: 'New', title: 'Title', type: FluentBarType.error);
      }
      expect((entry.item.message, entry.item.type, entry.item.title), ('New', FluentBarType.error, 'Title'));
      await harness.cleanup(tester);
    });
  }

  testWidgets('setPriority takes the old and the new name, and reports a call without a priority', (WidgetTester tester) async {
    await harness.boot(tester);
    FluentBar.info<void>('front', id: 'front').persistent().show();
    await harness.settle(tester);
    final FluentBarEntry<void> waiting = FluentBar.info<void>('waits', id: 'waits').persistent().show()!;

    FluentBar.setPriority(id: 'waits', priority: FluentBarPriority.high);
    expect(waiting.priority, FluentBarPriority.high);
    // ignore: deprecated_member_use_from_same_package
    FluentBar.setPriority(id: 'waits', newPriority: FluentBarPriority.low);
    expect(waiting.priority, FluentBarPriority.low);
    expect(harness.reports, isEmpty);
    FluentBar.setPriority(id: 'waits');
    expect(waiting.priority, FluentBarPriority.low);
    expect(harness.reportTypes, <FluentBarErrorType>[FluentBarErrorType.invalidCall]);
    await harness.cleanup(tester);
  });
}

class _PlainTheme extends FluentBarTheme {
  const _PlainTheme();

  @override
  BoxDecoration boxDecoration(BuildContext context, FluentBarType type, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) => const BoxDecoration(color: Color(0xFF222222));

  @override
  TextStyle titleStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle(color: Color(0xFFFFFFFF));

  @override
  TextStyle messageStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const TextStyle(color: Color(0xFFFFFFFF));
}

class _OldTheme extends _PlainTheme {
  const _OldTheme();

  @override
  BoxConstraints actionsConstraints(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const BoxConstraints(maxWidth: 70);
}

class _NewTheme extends _PlainTheme {
  const _NewTheme();

  @override
  BoxConstraints actionConstraints(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const BoxConstraints(maxWidth: 70);
}
