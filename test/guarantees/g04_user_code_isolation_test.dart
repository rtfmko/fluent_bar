import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const Map<String, String> _known = <String, String>{};

Never _boom(String where) => throw StateError('boom: $where');

typedef _Body = Future<void> Function(WidgetTester tester, FluentHarness harness);

class _Case {
  const _Case(this.name, this.types, this.body);

  final String name;
  final Set<FluentBarErrorType> types;
  final _Body body;
}

class _ThrowingTheme extends FluentBarTheme {
  const _ThrowingTheme(this.which);

  final String which;

  static const FluentBarTheme _base = FluentBarTheme.material;

  T _t<T>(String name, T Function() value) {
    if (name == which) _boom('theme.$name');
    return value();
  }

  @override
  bool isDarkMode(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('isDarkMode', () => _base.isDarkMode(c, t, themeMode: themeMode));

  @override
  BoxConstraints constraints(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('constraints', () => _base.constraints(c, t, themeMode: themeMode));

  @override
  BoxConstraints actionsConstraints(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionsConstraints', () => _base.actionsConstraints(c, t, themeMode: themeMode));

  @override
  Color backgroundColor(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('backgroundColor', () => _base.backgroundColor(c, t, themeMode: themeMode));

  @override
  Color? iconColor(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('iconColor', () => _base.iconColor(c, t, themeMode: themeMode));

  @override
  Color? timeoutBarColor(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('timeoutBarColor', () => _base.timeoutBarColor(c, t, themeMode: themeMode));

  @override
  Color timeoutBarBackgroundColor(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) =>
      _t('timeoutBarBackgroundColor', () => _base.timeoutBarBackgroundColor(c, t, themeMode: themeMode));

  @override
  Color actionLoaderColor(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionLoaderColor', () => _base.actionLoaderColor(c, t, themeMode: themeMode));

  @override
  EdgeInsets? actionInternalPadding(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionInternalPadding', () => _base.actionInternalPadding(c, t, themeMode: themeMode));

  @override
  EdgeInsets padding(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('padding', () => _base.padding(c, t, themeMode: themeMode));

  @override
  EdgeInsets margin(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('margin', () => _base.margin(c, t, themeMode: themeMode));

  @override
  BoxDecoration boxDecoration(BuildContext c, FluentBarType t, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) =>
      _t('boxDecoration', () => _base.boxDecoration(c, t, theme, themeMode: themeMode));

  @override
  BoxDecoration? actionDecoration(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionDecoration', () => _base.actionDecoration(c, t, themeMode: themeMode));

  @override
  TextStyle titleStyle(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('titleStyle', () => _base.titleStyle(c, t, themeMode: themeMode));

  @override
  TextStyle messageStyle(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('messageStyle', () => _base.messageStyle(c, t, themeMode: themeMode));

  @override
  TextStyle actionStyle(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionStyle', () => _base.actionStyle(c, t, themeMode: themeMode));

  @override
  TextAlign? titleTextAlign(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('titleTextAlign', () => _base.titleTextAlign(c, t, themeMode: themeMode));

  @override
  TextAlign? messageTextAlign(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('messageTextAlign', () => _base.messageTextAlign(c, t, themeMode: themeMode));

  @override
  TextAlign? actionTextAlign(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionTextAlign', () => _base.actionTextAlign(c, t, themeMode: themeMode));

  @override
  TextOverflow? titleOverflow(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('titleOverflow', () => _base.titleOverflow(c, t, themeMode: themeMode));

  @override
  TextOverflow? messageOverflow(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('messageOverflow', () => _base.messageOverflow(c, t, themeMode: themeMode));

  @override
  TextOverflow? actionOverflow(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionOverflow', () => _base.actionOverflow(c, t, themeMode: themeMode));

  @override
  int maxTitleLines(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('maxTitleLines', () => _base.maxTitleLines(c, t, themeMode: themeMode));

  @override
  int maxMessageLines(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('maxMessageLines', () => _base.maxMessageLines(c, t, themeMode: themeMode));

  @override
  int actionMaxLines(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionMaxLines', () => _base.actionMaxLines(c, t, themeMode: themeMode));

  @override
  double iconSize(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('iconSize', () => _base.iconSize(c, t, themeMode: themeMode));

  @override
  double spacing(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('spacing', () => _base.spacing(c, t, themeMode: themeMode));

  @override
  double titleSpacing(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('titleSpacing', () => _base.titleSpacing(c, t, themeMode: themeMode));

  @override
  double timeoutBarMinHeight(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('timeoutBarMinHeight', () => _base.timeoutBarMinHeight(c, t, themeMode: themeMode));

  @override
  BorderRadius? timeoutBarBorderRadius(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) =>
      _t('timeoutBarBorderRadius', () => _base.timeoutBarBorderRadius(c, t, themeMode: themeMode));

  @override
  BorderRadius borderRadius(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('borderRadius', () => _base.borderRadius(c, t, themeMode: themeMode));

  @override
  Widget defaultIcon(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode, double? overrideSize}) =>
      _t('defaultIcon', () => _base.defaultIcon(c, t, themeMode: themeMode, overrideSize: overrideSize));

  @override
  Widget closeIcon(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('closeIcon', () => _base.closeIcon(c, t, themeMode: themeMode));

  @override
  double closeIconSize(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('closeIconSize', () => _base.closeIconSize(c, t, themeMode: themeMode));

  @override
  Color? closeIconColor(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('closeIconColor', () => _base.closeIconColor(c, t, themeMode: themeMode));

  @override
  EdgeInsets closeButtonPadding(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('closeButtonPadding', () => _base.closeButtonPadding(c, t, themeMode: themeMode));

  @override
  CrossAxisAlignment closeButtonAlignment(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('closeButtonAlignment', () => _base.closeButtonAlignment(c, t, themeMode: themeMode));

  @override
  Widget wrapInteractiveContainer(BuildContext c, Widget child, FluentBarType t, {FluentBarThemeMode? themeMode}) =>
      _t('wrapInteractiveContainer', () => _base.wrapInteractiveContainer(c, child, t, themeMode: themeMode));

  @override
  Widget wrapContainer(BuildContext c, Widget child, FluentBarEntry<dynamic> entry, FluentBarType t, {FluentBarThemeMode? themeMode}) =>
      _t('wrapContainer', () => _base.wrapContainer(c, child, entry, t, themeMode: themeMode));

  @override
  Widget? buildTimeoutBar(BuildContext c, FluentBarEntry<dynamic> entry, FluentBarTheme theme, FluentBarType t, {FluentBarThemeMode? themeMode}) =>
      _t('buildTimeoutBar', () => _base.buildTimeoutBar(c, entry, theme, t, themeMode: themeMode));

  @override
  Widget? actionLoadingWidget(BuildContext c, FluentBarType t, {FluentBarThemeMode? themeMode}) => _t('actionLoadingWidget', () => _base.actionLoadingWidget(c, t, themeMode: themeMode));
}

const List<String> _themeMethods = <String>[
  'constraints',
  'actionsConstraints',
  'backgroundColor',
  'iconColor',
  'timeoutBarColor',
  'timeoutBarBackgroundColor',
  'actionLoaderColor',
  'actionInternalPadding',
  'padding',
  'margin',
  'boxDecoration',
  'actionDecoration',
  'titleStyle',
  'messageStyle',
  'actionStyle',
  'titleTextAlign',
  'messageTextAlign',
  'actionTextAlign',
  'titleOverflow',
  'messageOverflow',
  'actionOverflow',
  'maxTitleLines',
  'maxMessageLines',
  'actionMaxLines',
  'iconSize',
  'spacing',
  'titleSpacing',
  'timeoutBarMinHeight',
  'timeoutBarBorderRadius',
  'borderRadius',
  'defaultIcon',
  'closeIcon',
  'closeIconSize',
  'closeIconColor',
  'closeButtonPadding',
  'closeButtonAlignment',
  'wrapInteractiveContainer',
  'wrapContainer',
  'buildTimeoutBar',
  'actionLoadingWidget',
];

class _ThrowingType extends FluentBarType {
  const _ThrowingType(this.which);

  final String which;

  T _t<T>(String name, T value) {
    if (name == which) _boom('type.$name');
    return value;
  }

  @override
  String get name => _t('name', 'custom');

  @override
  FluentBarType get kind => _t('kind', this);

  @override
  bool? get isSwipeEnabled => _t('isSwipeEnabled', null);

  @override
  bool? get isPersistent => _t('isPersistent', null);

  @override
  bool? get disableAnimations => _t('disableAnimations', null);

  @override
  bool? get dismissOnTap => _t('dismissOnTap', null);

  @override
  bool? get pauseOnTouch => _t('pauseOnTouch', null);

  @override
  FluentBarSemantics? get semantics => _t('semantics', null);

  @override
  double? get topInset => _t('topInset', null);

  @override
  double? get bottomInset => _t('bottomInset', null);

  @override
  bool? get showIcon => _t('showIcon', null);

  @override
  bool? get showTimeoutBar => _t('showTimeoutBar', null);

  @override
  bool? get showCloseButton => _t('showCloseButton', null);

  @override
  Widget? get closeIcon => _t('closeIcon', null);

  @override
  bool? get useSafeArea => _t('useSafeArea', null);

  @override
  FluentBarThemeMode? get themeMode => _t('themeMode', null);

  @override
  Color? get backgroundColor => _t('backgroundColor', null);

  @override
  Color? get timeoutBarColor => _t('timeoutBarColor', null);

  @override
  Duration? get duration => _t('duration', null);

  @override
  Duration? get transitionDuration => _t('transitionDuration', null);

  @override
  Duration? get reverseTransitionDuration => _t('reverseTransitionDuration', null);

  @override
  FluentBarPosition? get position => _t('position', null);

  @override
  DismissDirection? get dismissDirection => _t('dismissDirection', null);

  @override
  FluentBarHapticType get haptic => _t('haptic', FluentBarHapticType.none);

  @override
  FluentBarHapticType get progressCompletedHaptic => _t('progressCompletedHaptic', FluentBarHapticType.none);

  @override
  FluentBarPriority get priority => _t('priority', FluentBarPriority.normal);

  @override
  FluentBarEntranceAnimation? get entranceAnimation => _t('entranceAnimation', null);

  @override
  FluentBarTimeoutBarDirection? get timeoutBarDirection => _t('timeoutBarDirection', null);

  @override
  FluentBarTimeoutBarPosition? get timeoutBarPosition => _t('timeoutBarPosition', null);

  @override
  FluentBarProgressTheme? get progressTheme => _t('progressTheme', null);

  @override
  FluentBarDuplicatePolicy? get duplicatePolicy => _t('duplicatePolicy', null);

  @override
  FluentBarRelocationStrategy? get relocationStrategy => _t('relocationStrategy', null);

  @override
  FluentBarUpdateRate? get timeoutUpdateInterval => _t('timeoutUpdateInterval', null);

  @override
  Widget? get icon => _t('icon', null);

  @override
  Widget Function(BuildContext context, Widget child)? get positionBuilder => _t('positionBuilder', null);

  @override
  Widget Function(BuildContext context, Animation<double> animation, Widget child)? get transitionBuilder => _t('transitionBuilder', null);

  @override
  Widget Function(BuildContext context, FluentBarEntry<dynamic> entry)? get builder => _t('builder', null);

  @override
  Widget Function(BuildContext context, AnimationController controller, Widget child)? get customEffectBuilder => _t('customEffectBuilder', null);

  @override
  FutureOr<void> Function()? get customHaptic => _t('customHaptic', null);

  @override
  FutureOr<void> Function()? get customProgressCompletedHaptic => _t('customProgressCompletedHaptic', null);
}

const List<String> _typeGetters = <String>[
  'name',
  'kind',
  'isSwipeEnabled',
  'isPersistent',
  'disableAnimations',
  'dismissOnTap',
  'pauseOnTouch',
  'semantics',
  'topInset',
  'bottomInset',
  'showIcon',
  'showTimeoutBar',
  'showCloseButton',
  'closeIcon',
  'useSafeArea',
  'themeMode',
  'backgroundColor',
  'timeoutBarColor',
  'duration',
  'transitionDuration',
  'reverseTransitionDuration',
  'position',
  'dismissDirection',
  'haptic',
  'progressCompletedHaptic',
  'priority',
  'entranceAnimation',
  'timeoutBarDirection',
  'timeoutBarPosition',
  'progressTheme',
  'duplicatePolicy',
  'relocationStrategy',
  'timeoutUpdateInterval',
  'icon',
  'positionBuilder',
  'transitionBuilder',
  'builder',
  'customEffectBuilder',
  'customHaptic',
  'customProgressCompletedHaptic',
];

class _ThrowingStrategy extends FluentBarQueueStrategy {
  const _ThrowingStrategy({this.enqueue = false, this.dequeue = false});

  final bool enqueue;
  final bool dequeue;

  @override
  FluentBarQueueOperationResult onEnqueue({required List<FluentBarEntry<dynamic>> queue, required FluentBarEntry<dynamic> incoming, required FluentBarConfig config}) {
    if (enqueue) _boom('strategy.enqueue');
    return FluentBarQueueOperationResult(queue: <FluentBarEntry<dynamic>>[...queue, incoming]);
  }

  @override
  (FluentBarEntry<dynamic>?, List<FluentBarEntry<dynamic>>) onDequeue({required List<FluentBarEntry<dynamic>> queue, required FluentBarConfig config}) {
    if (dequeue) _boom('strategy.dequeue');
    if (queue.isEmpty) return (null, <FluentBarEntry<dynamic>>[]);
    return (queue.first, queue.sublist(1));
  }
}

Future<FluentBarEntry<void>> _showAndSettle(WidgetTester tester, FluentHarness harness, FluentBarItem<void> item) async {
  final FluentBarEntry<void>? entry = item.show();
  expect(entry, isNotNull);
  await harness.settle(tester);
  return entry!;
}

void _expectAlive(FluentBarEntry<void> entry) {
  expect(entry.controller.stateNotifier.value.isDismissed, isFalse, reason: 'the bar must go on');
  expect(find.text('Message'), findsOneWidget);
}

FluentBarItem<void> _bar() => FluentBar.info<void>('Message', id: 'bar').withTitle('Title').persistent();

final List<_Case> _callbackCases = <_Case>[
  _Case('onShow', <FluentBarErrorType>{FluentBarErrorType.callbackShow}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar().onShow((FluentBarItem<void> item) => _boom('onShow')));
    _expectAlive(entry);
  }),
  _Case('onTap', <FluentBarErrorType>{FluentBarErrorType.callbackTap}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar().onTap((void payload) => _boom('onTap')));
    await tester.tap(find.text('Message'));
    await harness.advance(tester, const Duration(seconds: 1));
    expect(entry.controller.stateNotifier.value.isDismissed, isTrue, reason: 'the tap still closes the bar');
  }),
  _Case('onDismiss', <FluentBarErrorType>{FluentBarErrorType.callbackDismiss}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => _boom('onDismiss')));
    entry.controller.close();
    await harness.advance(tester, const Duration(seconds: 1));
    expect(entry.controller.stateNotifier.value.isDismissed, isTrue);
    expect(find.text('Message'), findsNothing);
    expect(FluentBar.topActiveItem, isNull);
  }),
  _Case('onProgressCompleted', <FluentBarErrorType>{FluentBarErrorType.callbackProgressCompleted}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().withLinearProgress(value: 0.2).copyWith(callbacks: FluentBarCallbacks<void>(onProgressCompleted: (FluentBarItem<void> item) => _boom('onProgressCompleted'))),
    );
    entry.controller.completeProgress();
    await harness.advance(tester, const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  }),
  _Case('onProgressCanceled', <FluentBarErrorType>{FluentBarErrorType.callbackProgressCanceled}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().withLinearProgress(value: 0.2).copyWith(callbacks: FluentBarCallbacks<void>(onProgressCanceled: (FluentBarItem<void> item) => _boom('onProgressCanceled'))),
    );
    entry.controller.cancelProgress();
    await harness.advance(tester, const Duration(milliseconds: 500));
  }),
  _Case('onProgressFailed', <FluentBarErrorType>{FluentBarErrorType.callbackProgressFailed}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().withLinearProgress(value: 0.2).copyWith(callbacks: FluentBarCallbacks<void>(onProgressFailed: (FluentBarItem<void> item) => _boom('onProgressFailed'))),
    );
    entry.controller.failProgress();
    await harness.advance(tester, const Duration(milliseconds: 500));
  }),
  _Case('action onPressed', <FluentBarErrorType>{FluentBarErrorType.actionPressed}, (WidgetTester tester, FluentHarness harness) async {
    await _showAndSettle(tester, harness, _bar().withAction('Go', onPressed: (FluentBarController<void> controller, void payload) => _boom('onPressed')));
    await tester.tap(find.text('Go'));
    await harness.advance(tester, const Duration(seconds: 1));
  }),
  _Case('async action onPressed', <FluentBarErrorType>{FluentBarErrorType.actionPressed}, (WidgetTester tester, FluentHarness harness) async {
    await _showAndSettle(
      tester,
      harness,
      _bar().withAction(
        'Go',
        onPressed: (FluentBarController<void> controller, void payload) async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          _boom('async onPressed');
        },
      ),
    );
    await tester.tap(find.text('Go'));
    await harness.advance(tester, const Duration(seconds: 1));
  }),
  _Case('cancel button onCancel', <FluentBarErrorType>{FluentBarErrorType.actionPressed, FluentBarErrorType.callbackProgressCanceled}, (WidgetTester tester, FluentHarness harness) async {
    await _showAndSettle(tester, harness, _bar().withLinearProgress(value: 0.2).withCancelButton('Stop', onCancel: () => _boom('onCancel')));
    await tester.tap(find.text('Stop'));
    await harness.advance(tester, const Duration(seconds: 1));
  }),
  _Case('haptic callback', <FluentBarErrorType>{FluentBarErrorType.hapticExternal, FluentBarErrorType.hapticInternal}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar().copyWith(callbacks: FluentBarCallbacks<void>(haptic: () => _boom('haptic'))));
    _expectAlive(entry);
  }),
  _Case('async haptic callback', <FluentBarErrorType>{FluentBarErrorType.hapticExternal, FluentBarErrorType.hapticInternal}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().copyWith(
        callbacks: FluentBarCallbacks<void>(
          haptic: () async {
            await Future<void>.delayed(const Duration(milliseconds: 5));
            _boom('async haptic');
          },
        ),
      ),
    );
    await harness.advance(tester, const Duration(milliseconds: 100));
    _expectAlive(entry);
  }),
  _Case('progress completed haptic callback', <FluentBarErrorType>{FluentBarErrorType.hapticExternal, FluentBarErrorType.hapticInternal}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().withLinearProgress(value: 0.2).copyWith(callbacks: FluentBarCallbacks<void>(progressCompletedHaptic: () => _boom('progressCompletedHaptic'))),
    );
    entry.controller.updateProgress(const FluentBarProgressState.value(1.0));
    await harness.advance(tester, const Duration(milliseconds: 500));
  }),
  _Case('patchBehavior callback', <FluentBarErrorType>{FluentBarErrorType.patchCallback}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar());
    entry.controller.patchBehavior((FluentBarBehavior current) => _boom('patchBehavior'));
    await harness.advance(tester, const Duration(milliseconds: 100));
    _expectAlive(entry);
  }),
  _Case('patchAppearance callback', <FluentBarErrorType>{FluentBarErrorType.patchCallback}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar());
    entry.controller.patchAppearance((FluentBarAppearance<void> current) => _boom('patchAppearance'));
    await harness.advance(tester, const Duration(milliseconds: 100));
    _expectAlive(entry);
  }),
  _Case('patchConfig callback', <FluentBarErrorType>{FluentBarErrorType.patchCallback}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar());
    FluentBar.patchConfig((FluentBarConfig config) => _boom('patchConfig'));
    await harness.advance(tester, const Duration(milliseconds: 100));
    _expectAlive(entry);
  }),
];

final List<_Case> _builderCases = <_Case>[
  _Case('content builder', <FluentBarErrorType>{FluentBarErrorType.customBuilderAppearance}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar().withContent((BuildContext context, FluentBarEntry<void> entry) => _boom('content builder')));
    _expectAlive(entry);
  }),
  _Case('config default builder', <FluentBarErrorType>{FluentBarErrorType.customBuilderAppearance}, (WidgetTester tester, FluentHarness harness) async {
    FluentBar.patchConfig((FluentBarConfig config) => config.copyWith(defaultBuilder: (BuildContext context, FluentBarEntry<dynamic> entry) => _boom('default builder')));
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar());
    _expectAlive(entry);
  }),
  _Case('transition builder', <FluentBarErrorType>{FluentBarErrorType.customBuilderTransition}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().copyWith(appearance: FluentBarAppearance<void>(transitionBuilder: (BuildContext context, Animation<double> animation, Widget child) => _boom('transition builder'))),
    );
    _expectAlive(entry);
  }),
  _Case('effect builder', <FluentBarErrorType>{FluentBarErrorType.customBuilderEffect}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().copyWith(appearance: FluentBarAppearance<void>(customEffectBuilder: (BuildContext context, AnimationController controller, Widget child) => _boom('effect builder'))),
    );
    entry.controller.customEffect();
    await harness.advance(tester, const Duration(milliseconds: 300));
    _expectAlive(entry);
  }),
  _Case('position builder', <FluentBarErrorType>{FluentBarErrorType.fluentBarResolver}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().copyWith(behavior: FluentBarBehavior(positionBuilder: (BuildContext context, Widget child) => _boom('position builder'))),
    );
    _expectAlive(entry);
  }),
  _Case('progress builder', <FluentBarErrorType>{FluentBarErrorType.customProgressBuilder}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar()
          .withLinearProgress(value: 0.3)
          .copyWith(
            appearance: FluentBarAppearance<void>(
              progressTheme: FluentBarProgressTheme(progressBuilder: (BuildContext context, ValueListenable<FluentBarProgressState?> notifier) => _boom('progress builder')),
            ),
          ),
    );
    _expectAlive(entry);
  }),
  _Case('progress label builder', <FluentBarErrorType>{FluentBarErrorType.customProgressBuilder, FluentBarErrorType.fluentBarResolver}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar()
          .withLinearProgress(value: 0.3, showText: true)
          .copyWith(
            appearance: FluentBarAppearance<void>(progressTheme: FluentBarProgressTheme(showText: true, labelBuilder: (FluentBarProgressState state) => _boom('label builder'))),
          ),
    );
    await harness.advance(tester, const Duration(milliseconds: 500));
    _expectAlive(entry);
  }),
  _Case('action button builder', <FluentBarErrorType>{FluentBarErrorType.customButtonBuilder}, (WidgetTester tester, FluentHarness harness) async {
    final FluentBarEntry<void> entry = await _showAndSettle(
      tester,
      harness,
      _bar().copyWith(
        actions: FluentBarActions<void>(
          label: 'Go',
          builder: (BuildContext context, FluentBarController<void> controller, FluentBarType type, FluentBarThemeMode themeMode) => _boom('button builder'),
        ),
      ),
    );
    _expectAlive(entry);
  }),
];

final List<_Case> _infraCases = <_Case>[
  _Case('queue strategy enqueue', <FluentBarErrorType>{FluentBarErrorType.queueEnqueue}, (WidgetTester tester, FluentHarness harness) async {
    FluentBar.patchConfig((FluentBarConfig config) => config.copyWith(defaultQueueStrategy: const _ThrowingStrategy(enqueue: true)));
    FluentBar.info<void>('Message', id: 'one').persistent().show();
    FluentBar.info<void>('Second', id: 'two').persistent().show();
    await harness.settle(tester);
    expect(find.text('Message'), findsOneWidget);
  }),
  _Case('queue strategy dequeue', <FluentBarErrorType>{FluentBarErrorType.queueDequeue}, (WidgetTester tester, FluentHarness harness) async {
    FluentBar.patchConfig((FluentBarConfig config) => config.copyWith(defaultQueueStrategy: const _ThrowingStrategy(dequeue: true)));
    final FluentBarEntry<void> first = FluentBar.info<void>('Message', id: 'one').show()!;
    FluentBar.info<void>('Second', id: 'two').persistent().show();
    await harness.settle(tester);
    first.controller.close();
    await harness.advance(tester, const Duration(seconds: 1));
    expect(first.controller.stateNotifier.value.isDismissed, isTrue);
  }),
  _Case('duplicate comparator', <FluentBarErrorType>{FluentBarErrorType.callbackDuplicateComparator}, (WidgetTester tester, FluentHarness harness) async {
    FluentBar.patchConfig((FluentBarConfig config) => config.copyWith(duplicateComparator: (FluentBarItem<dynamic> incoming, FluentBarItem<dynamic> existing) => _boom('comparator')));
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar());
    FluentBar.info<void>('Other', id: 'other').persistent().show();
    await harness.settle(tester);
    _expectAlive(entry);
  }),
  _Case('analytics listener', <FluentBarErrorType>{FluentBarErrorType.callbackAnalytics}, (WidgetTester tester, FluentHarness harness) async {
    void listener(FluentBarAnalyticsPayload payload) => _boom('analytics');
    FluentBar.addAnalyticsListener(listener);
    addTearDown(() => FluentBar.removeAnalyticsListener(listener));
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar());
    _expectAlive(entry);
    entry.controller.close();
    await harness.advance(tester, const Duration(seconds: 1));
    expect(entry.controller.stateNotifier.value.isDismissed, isTrue);
  }),
  _Case('error handler that throws', <FluentBarErrorType>{FluentBarErrorType.callbackShow}, (WidgetTester tester, FluentHarness harness) async {
    void handler(FluentBarException error, StackTrace stackTrace) => _boom('handler');
    FluentBar.addErrorHandler(handler);
    addTearDown(() => FluentBar.removeErrorHandler(handler));
    final FluentBarEntry<void> entry = await _showAndSettle(tester, harness, _bar().onShow((FluentBarItem<void> item) => _boom('onShow')));
    _expectAlive(entry);
  }),
  _Case('future success message builder', <FluentBarErrorType>{}, (WidgetTester tester, FluentHarness harness) async {
    final Future<int> result = FluentBar.future<int>(Future<int>.delayed(const Duration(milliseconds: 200), () => 7), loading: 'Message', success: (int value) => _boom('success'));
    await tester.pump();
    await harness.advance(tester, const Duration(seconds: 1));
    expect(await result, 7, reason: 'the caller still gets the result');
    expect(harness.errors, isNotEmpty, reason: 'the throw of the message builder is reported');
    await harness.advance(tester, const Duration(seconds: 6));
  }),
  _Case('future error message builder', <FluentBarErrorType>{}, (WidgetTester tester, FluentHarness harness) async {
    final Future<int> result = FluentBar.future<int>(
      Future<int>.delayed(const Duration(milliseconds: 200), () => throw StateError('original')),
      loading: 'Message',
      error: (Object error) => _boom('error'),
    );
    final Future<Object?> caught = result.then<Object?>((int v) => null, onError: (Object e) => e);
    await tester.pump();
    await harness.advance(tester, const Duration(seconds: 1));
    expect(await caught, isA<StateError>(), reason: 'the caller still gets the original error');
    expect(harness.errors, isNotEmpty, reason: 'the throw of the message builder is reported');
    await harness.advance(tester, const Duration(seconds: 6));
  }),
];

void _generate(FluentHarness harness, List<_Case> cases) {
  for (final _Case c in cases) {
    final String title = '${c.name} that throws is reported, the bar goes on and nothing reaches the caller';
    final String? known = _known[c.name];
    testWidgets(known == null ? title : '$title [$known]', (WidgetTester tester) async {
      await harness.boot(tester, size: const Size(320, 480));
      await c.body(tester, harness);
      expect(tester.takeException(), isNull, reason: 'nothing may be thrown back');
      if (c.types.isNotEmpty) {
        expect(
          harness.reportTypes.any(c.types.contains),
          isTrue,
          reason: 'expected one of ${c.types.map((FluentBarErrorType t) => t.name).join(', ')}, got ${harness.reportTypes.map((FluentBarErrorType t) => t.name).join(', ')}',
        );
      }
      expect(harness.errors, isNotEmpty, reason: 'a throw is an error');
      await harness.cleanup(tester);
    }, skip: known != null);
  }
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G4: Your code never breaks a bar or the app', () {
    group('callbacks', () => _generate(harness, _callbackCases));
    group('builders', () => _generate(harness, _builderCases));
    group('queue, comparator, analytics, handler and futures', () => _generate(harness, _infraCases));

    group('theme methods', () {
      for (final String method in _themeMethods) {
        final String title = '$method of a theme that throws is reported and the bar is drawn with a default';
        final String? known = _known['theme.$method'];
        testWidgets(known == null ? title : '$title [$known]', (WidgetTester tester) async {
          await harness.boot(
            tester,
            size: const Size(320, 480),
            config: FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultTheme: _ThrowingTheme(method)),
          );
          final Completer<void> pending = Completer<void>();
          final FluentBarEntry<void> entry = await _showAndSettle(
            tester,
            harness,
            _bar()
                .withAction('Go', onPressed: (FluentBarController<void> controller, void payload) => pending.future, closeOnAction: false)
                .withCloseButton()
                .withTimeoutBar()
                .withLinearProgress(value: 0.4, showText: true),
          );
          await tester.tap(find.text('Go'));
          await harness.advance(tester, const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull, reason: 'nothing may be thrown back');
          expect(
            harness.reportTypes.any(<FluentBarErrorType>{FluentBarErrorType.fluentBarTheme, FluentBarErrorType.darkMode}.contains),
            isTrue,
            reason: 'got ${harness.reportTypes.map((FluentBarErrorType t) => t.name).join(', ')}',
          );
          expect(entry.controller.stateNotifier.value.isDismissed, isFalse);
          expect(find.text('Message'), findsOneWidget);
          pending.complete();
          await harness.cleanup(tester);
        }, skip: known != null);
      }
    });

    group('type getters', () {
      for (final String getter in _typeGetters) {
        final String title = '$getter of a type that throws is reported and the bar goes on';
        final String? known = _known['type.$getter'];
        testWidgets(known == null ? title : '$title [$known]', (WidgetTester tester) async {
          await harness.boot(tester, size: const Size(320, 480));
          final _ThrowingType type = _ThrowingType(getter);
          final FluentBarEntry<void> timed = await _showAndSettle(tester, harness, FluentBar.custom<void>(type, 'Timed', id: 'timed', duration: const Duration(seconds: 3)).withTimeoutBar());
          await harness.advance(tester, const Duration(milliseconds: 500));
          timed.controller.close();
          await harness.advance(tester, const Duration(seconds: 1));
          final FluentBarEntry<void> entry = await _showAndSettle(
            tester,
            harness,
            FluentBar.custom<void>(type, 'Message', id: 'bar', duration: const Duration(seconds: 3)).withTitle('Title').withLinearProgress(value: 0.4).withTimeoutBar().withCloseButton(),
          );
          FluentBar.custom<void>(type, 'Again', id: 'bar').show();
          FluentBar.custom<void>(type, 'Queued', id: 'queued').show();
          FluentBar.custom<void>(type, 'Queued2', id: 'queued2').show();
          FluentBar.custom<void>(type, 'Bottom', id: 'bottom').atBottom().show();
          await harness.advance(tester, const Duration(milliseconds: 500));
          entry.controller.customEffect();
          await harness.advance(tester, const Duration(milliseconds: 600));
          entry.controller.updateProgress(const FluentBarProgressState.value(1.0));
          await harness.advance(tester, const Duration(seconds: 1));
          entry.controller.patchBehavior((FluentBarBehavior b) => b.copyWith(position: FluentBarPosition.bottom));
          await harness.advance(tester, const Duration(seconds: 1));
          entry.controller.close();
          await harness.advance(tester, const Duration(seconds: 1));

          expect(tester.takeException(), isNull, reason: 'nothing may be thrown back');
          expect(harness.reportTypes, contains(FluentBarErrorType.fluentBarType), reason: 'got ${harness.reportTypes.map((FluentBarErrorType t) => t.name).join(', ')}');
          expect(entry.controller.stateNotifier.value.isDismissed, isTrue, reason: 'the bar can still be closed');
          await harness.cleanup(tester);
        }, skip: known != null);
      }
    });
  });
}
