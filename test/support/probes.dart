import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fluent_harness.dart';

class TrackedTimer implements Timer {
  TrackedTimer(this.inner, this.periodic, this.origin);

  final Timer inner;
  final bool periodic;
  final String origin;

  @override
  void cancel() => inner.cancel();

  @override
  bool get isActive => inner.isActive;

  @override
  int get tick => inner.tick;
}

class TimerTracker {
  final List<TrackedTimer> all = <TrackedTimer>[];

  List<TrackedTimer> get active => all.where((TrackedTimer t) => t.isActive).toList();

  List<TrackedTimer> get activePeriodic => active.where((TrackedTimer t) => t.periodic).toList();

  String describe(List<TrackedTimer> timers) => timers.map((TrackedTimer t) => '${t.periodic ? 'periodic' : 'once'} from ${t.origin}').join('; ');

  String _origin() {
    final Iterable<String> frames = StackTrace.current.toString().split('\n').where((String l) => l.contains('fluent_bar/src') || l.contains('fluent_bar\\src'));
    return frames.isEmpty ? 'unknown' : frames.first.trim();
  }

  Future<void> run(Future<void> Function() body) => runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      createTimer: (Zone self, ZoneDelegate parent, Zone zone, Duration duration, void Function() f) {
        final TrackedTimer tracked = TrackedTimer(parent.createTimer(zone, duration, f), false, _origin());
        all.add(tracked);
        return tracked;
      },
      createPeriodicTimer: (Zone self, ZoneDelegate parent, Zone zone, Duration period, void Function(Timer) f) {
        final TrackedTimer tracked = TrackedTimer(parent.createPeriodicTimer(zone, period, f), true, _origin());
        all.add(tracked);
        return tracked;
      },
    ),
  );
}

class RebuildCounter {
  int total = 0;
  final Map<String, int> texts = <String, int>{};

  void start() {
    debugOnRebuildDirtyWidget = (Element element, bool builtOnce) {
      bool inBar = false;
      element.visitAncestorElements((Element ancestor) {
        if (ancestor.widget.runtimeType.toString().startsWith('FluentBarWrapper')) {
          inBar = true;
          return false;
        }
        return true;
      });
      if (!inBar) return;
      total++;
      final Widget widget = element.widget;
      if (widget is Text && widget.data != null) texts[widget.data!] = (texts[widget.data!] ?? 0) + 1;
    };
    addTearDown(stop);
  }

  void stop() => debugOnRebuildDirtyWidget = null;

  void reset() {
    total = 0;
    texts.clear();
  }
}

Rect visibleBarRect(WidgetTester tester, String id) {
  final Rect wrapper = tester.getRect(findBar(id));
  Rect? union;
  for (final Element element in find.descendant(of: findBar(id), matching: find.byType(Widget)).evaluate()) {
    final RenderObject? render = element.renderObject;
    if (render is! RenderBox || !render.hasSize || !render.attached) continue;
    final Rect rect = MatrixUtils.transformRect(render.getTransformTo(null), Offset.zero & render.size);
    if (rect.size == wrapper.size) continue;
    union = union == null ? rect : union.expandToInclude(rect);
  }
  return union ?? Rect.zero;
}

Future<void> expectRecovers(WidgetTester tester, FluentHarness harness) async {
  unawaited(FluentBar.closeAll());
  await harness.settle(tester);
  await harness.advance(tester, const Duration(seconds: 1));
  await harness.settle(tester);
  expect(tester.takeException(), isNull, reason: 'during closeAll');

  harness.clear();
  final FluentBarEntry<void>? probe = FluentBar.info<void>('recovery', id: 'recovery-probe').withDuration(const Duration(seconds: 2)).show();
  await harness.settle(tester);
  expect(probe, isNotNull, reason: 'a plain bar is shown after the scenario');
  expect(findBar('recovery-probe'), findsOneWidget, reason: 'the recovery bar is drawn');
  await harness.advance(tester, const Duration(seconds: 3));
  await harness.settle(tester);
  expect(findBar('recovery-probe'), findsNothing, reason: 'the recovery bar closed by itself');
  expect(harness.dismissalsOf(probe!), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
  for (final BarRegion region in BarRegion.values) {
    expect(activeOf(region), isNull, reason: '${region.name} has no active bar');
    expect(queueOf(region), isEmpty, reason: '${region.name} queue is empty');
  }
  expect(tester.takeException(), isNull, reason: 'during recovery');
  checkInvariants(tester, harness);
}
