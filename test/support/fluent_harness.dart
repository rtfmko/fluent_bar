import 'package:clock/clock.dart';
import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

export 'package:fluent_bar/fluent_bar.dart';

class FluentHarness {
  final List<FluentBarException> reports = <FluentBarException>[];
  final List<FluentBarAnalyticsPayload> analytics = <FluentBarAnalyticsPayload>[];
  final Map<String, List<FluentBarDismissReason>> dismissals = <String, List<FluentBarDismissReason>>{};
  final Map<String, List<FluentBarDismissReason>> drops = <String, List<FluentBarDismissReason>>{};

  List<FluentBarException> get errors => reports.where((FluentBarException e) => e.severity.isError).toList();

  List<FluentBarException> get warnings => reports.where((FluentBarException e) => e.severity.isWarning).toList();

  List<FluentBarAnalyticsEvent> get events => analytics.map((FluentBarAnalyticsPayload p) => p.event).toList();

  List<FluentBarErrorType> get reportTypes => reports.map((FluentBarException e) => e.type).toList();

  void install() {
    setUp(_setUp);
    tearDown(_tearDown);
  }

  void _setUp() {
    FluentBarManager.instance.resetForTesting();
    FluentBarControllerImpl.stopwatchFactory = () => clock.stopwatch();
    clear();
    FluentBar.addErrorHandler(_onError);
    FluentBar.addAnalyticsListener(_onAnalytics);
  }

  void _tearDown() {
    FluentBar.removeErrorHandler(_onError);
    FluentBar.removeAnalyticsListener(_onAnalytics);
    FluentBarControllerImpl.stopwatchFactory = Stopwatch.new;
    FluentBarManager.bindingLookup = FluentBarManager.defaultBindingLookup;
    FluentBarManager.instance.resetForTesting();
  }

  void _onError(FluentBarException error, StackTrace stackTrace) => reports.add(error);

  void _onAnalytics(FluentBarAnalyticsPayload payload) {
    analytics.add(payload);
    final FluentBarDismissReason? reason = payload.metrics?.dismissReason;
    if (reason == null) return;
    if (payload.event == FluentBarAnalyticsEvent.dismissed) {
      dismissals.putIfAbsent(payload.item.uuid, () => <FluentBarDismissReason>[]).add(reason);
    } else if (payload.event == FluentBarAnalyticsEvent.queueOverflow) {
      drops.putIfAbsent(payload.item.uuid, () => <FluentBarDismissReason>[]).add(reason);
    }
  }

  void clear() {
    reports.clear();
    analytics.clear();
    dismissals.clear();
    drops.clear();
  }

  List<FluentBarDismissReason> dismissalsOf(FluentBarEntry<dynamic> entry) => dismissals[entry.item.uuid] ?? const <FluentBarDismissReason>[];

  Widget app({
    FluentBarConfig config = quickConfig,
    Widget? home,
    Widget? bottomNavigationBar,
    ThemeData? theme,
    ThemeData? darkTheme,
    ThemeMode themeMode = ThemeMode.light,
    TextDirection textDirection = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final TransitionBuilder scope = FluentBarScope.builder(config: config);
    return MaterialApp(
      theme: theme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: textDirection,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: scope(context, child),
        ),
      ),
      home: home ?? Scaffold(body: const SizedBox.expand(), bottomNavigationBar: bottomNavigationBar),
    );
  }

  Future<void> boot(
    WidgetTester tester, {
    FluentBarConfig config = quickConfig,
    Widget? home,
    Widget? bottomNavigationBar,
    ThemeData? theme,
    ThemeData? darkTheme,
    ThemeMode themeMode = ThemeMode.light,
    TextDirection textDirection = TextDirection.ltr,
    double textScale = 1.0,
    Size? size,
  }) async {
    FluentBarManager.instance.resetForTesting();
    if (size != null) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(config: config, home: home, bottomNavigationBar: bottomNavigationBar, theme: theme, darkTheme: darkTheme, themeMode: themeMode, textDirection: textDirection, textScale: textScale),
    );
    await tester.pump();
    clear();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    final FluentBarConfig config = FluentBar.currentConfig;
    await tester.pump(config.defaultTransitionDuration > config.defaultReverseTransitionDuration ? config.defaultTransitionDuration : config.defaultReverseTransitionDuration);
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<void> advance(WidgetTester tester, Duration duration) async {
    await tester.pump(duration);
    await tester.pump();
  }

  Future<void> frames(WidgetTester tester, {int count = 30}) async {
    for (int i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> cleanup(WidgetTester tester) async {
    FluentBarManager.instance.resetForTesting();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  void expectNoReports() => expect(reports, isEmpty, reason: 'unexpected reports: ${reports.map((FluentBarException e) => '${e.type.name}/${e.severity.name}: ${e.error}').join('; ')}');

  void expectReported({FluentBarErrorType? type, FluentBarErrorSeverity? severity, int? count}) {
    final List<FluentBarException> matching = reports.where((FluentBarException e) => (type == null || e.type == type) && (severity == null || e.severity == severity)).toList();
    if (count == null) {
      expect(matching, isNotEmpty, reason: 'expected a report ${type?.name ?? ''} ${severity?.name ?? ''}, got: ${reportTypes.map((FluentBarErrorType t) => t.name).join(', ')}');
    } else {
      expect(matching, hasLength(count), reason: 'expected $count report(s) ${type?.name ?? ''} ${severity?.name ?? ''}, got: ${reportTypes.map((FluentBarErrorType t) => t.name).join(', ')}');
    }
  }

  void expectReportedOnce({FluentBarErrorType? type, FluentBarErrorSeverity? severity}) => expectReported(type: type, severity: severity, count: 1);
}

const FluentBarConfig quickConfig = FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero);

enum BarRegion { top, bottom }

BarRegion regionOf(FluentBarEntry<dynamic> entry) {
  final FluentBarConfig config = FluentBar.currentConfig;
  if (!config.enableMultiRegion) return BarRegion.top;
  return entry.resolvePosition(config).toRegion() == FluentBarRegion.bottom ? BarRegion.bottom : BarRegion.top;
}

List<FluentBarEntry<dynamic>> drawnEntries(WidgetTester tester) =>
    tester.widgetList<FluentBarWrapper<dynamic>>(find.byWidgetPredicate((Widget w) => w is FluentBarWrapper)).map((FluentBarWrapper<dynamic> w) => w.entry).toList();

List<FluentBarEntry<dynamic>> queueOf(BarRegion region) => region == BarRegion.top ? FluentBar.topQueue : FluentBar.bottomQueue;

FluentBarEntry<dynamic>? activeOf(BarRegion region) => region == BarRegion.top ? FluentBar.topActiveItem : FluentBar.bottomActiveItem;

List<String?> queueIds(BarRegion region) => queueOf(region).map((FluentBarEntry<dynamic> e) => e.item.id).toList();

Finder findBar(String id) => find.byWidgetPredicate((Widget w) => w is FluentBarWrapper && w.entry.item.id == id);

Rect barRect(WidgetTester tester, String id) => tester.getRect(findBar(id));

Future<TestGesture> holdBar(WidgetTester tester, String id) => tester.startGesture(tester.getCenter(find.descendant(of: findBar(id), matching: find.byType(Text)).first));

Finder findBarChrome(String id) => find.descendant(of: findBar(id), matching: find.byType(DecoratedBox)).first;

Rect barChromeRect(WidgetTester tester, String id) => tester.getRect(findBarChrome(id));

void checkInvariants(WidgetTester tester, FluentHarness harness, {bool uniqueIds = true}) {
  final List<String> problems = <String>[];

  for (final BarRegion region in BarRegion.values) {
    final List<FluentBarEntry<dynamic>> interactive = drawnEntries(tester).where((FluentBarEntry<dynamic> e) => regionOf(e) == region && e.controller.stateNotifier.value.isInteractive).toList();
    if (interactive.length > 1) problems.add('G7: ${interactive.length} interactive bars in ${region.name}: ${interactive.map((FluentBarEntry<dynamic> e) => e.item.id).join(', ')}');

    final int length = queueOf(region).length;
    if (length > FluentBar.currentConfig.maxQueueLength) problems.add('G8: ${region.name} queue holds $length > maxQueueLength ${FluentBar.currentConfig.maxQueueLength}');

    for (final FluentBarEntry<dynamic> queued in queueOf(region)) {
      if (queued.controller.stateNotifier.value.isDismissed) problems.add('G9: a dismissed bar ${queued.item.id} is still in the ${region.name} queue');
    }
  }

  for (final (String name, int length, int notified) in <(String, int, int)>[
    ('top', FluentBar.topQueue.length, FluentBar.topQueueLengthNotifier.value),
    ('bottom', FluentBar.bottomQueue.length, FluentBar.bottomQueueLengthNotifier.value),
    ('all', FluentBar.allQueue.length, FluentBar.allQueueLengthNotifier.value),
  ]) {
    if (length != notified) problems.add('G8: the $name queue holds $length bars, its length notifier says $notified');
  }

  final List<FluentBarEntry<dynamic>> alive = <FluentBarEntry<dynamic>>[
    ...?(FluentBar.topActiveItem == null ? null : <FluentBarEntry<dynamic>>[FluentBar.topActiveItem!]),
    ...?(FluentBar.bottomActiveItem == null ? null : <FluentBarEntry<dynamic>>[FluentBar.bottomActiveItem!]),
    ...FluentBar.topQueue,
    ...FluentBar.bottomQueue,
  ];
  final Set<String> uuids = <String>{};
  final Set<String> ids = <String>{};
  for (final FluentBarEntry<dynamic> entry in alive) {
    if (!uuids.add(entry.item.uuid)) problems.add('G7: bar ${entry.item.id ?? entry.item.uuid} is held twice');
    final String? id = entry.item.id;
    if (entry.controller.stateNotifier.value.isFinished) continue;
    if (uniqueIds && id != null && !ids.add(id)) problems.add('G7: id $id is on screen or queued twice');
  }

  harness.dismissals.forEach((String uuid, List<FluentBarDismissReason> reasons) {
    if (reasons.length > 1) problems.add('G9: bar $uuid ended ${reasons.length} times: ${reasons.map((FluentBarDismissReason r) => r.name).join(', ')}');
  });

  expect(problems, isEmpty, reason: problems.join('\n'));
}
