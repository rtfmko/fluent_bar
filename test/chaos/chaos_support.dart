import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

export '../support/fluent_harness.dart';

class Boom implements Exception {
  const Boom([this.where = '']);

  final String where;

  @override
  String toString() => 'Boom($where)';
}

Never boom([String where = '']) => throw Boom(where);

bool Function() throwsFromCall(int n) {
  int calls = 0;
  return () => ++calls >= n;
}

FluentBarEntry<T> entryOf<T>(FluentBarEntry<T>? entry) => entry!;

class ToStringBomb {
  const ToStringBomb();

  @override
  String toString() => boom('toString');

  @override
  bool operator ==(Object other) => boom('==');

  @override
  int get hashCode => boom('hashCode');
}

const FluentBarConfig quickConfig = FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero);

Future<void> ensureHealthy(WidgetTester tester, FluentHarness harness, {bool uniqueIds = true}) async {
  expect(tester.takeException(), isNull);
  checkInvariants(tester, harness, uniqueIds: uniqueIds);
}

Future<void> recover(WidgetTester tester, FluentHarness harness, {bool uniqueIds = true}) async {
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
  expect(activeOf(BarRegion.top)?.item.id, 'recovery-probe');
  await harness.advance(tester, const Duration(seconds: 3));
  await harness.settle(tester);
  expect(findBar('recovery-probe'), findsNothing, reason: 'the recovery bar closed by itself');
  expect(harness.dismissalsOf(probe!), <FluentBarDismissReason>[FluentBarDismissReason.timeout]);
  for (final BarRegion region in BarRegion.values) {
    expect(activeOf(region), isNull, reason: '${region.name} has no active bar');
    expect(queueOf(region), isEmpty, reason: '${region.name} queue is empty');
  }
  expect(tester.takeException(), isNull, reason: 'during recovery');
  checkInvariants(tester, harness, uniqueIds: uniqueIds);
}

Future<void> finish(WidgetTester tester, FluentHarness harness, {bool uniqueIds = true}) async {
  await ensureHealthy(tester, harness, uniqueIds: uniqueIds);
  await recover(tester, harness, uniqueIds: uniqueIds);
  await harness.cleanup(tester);
}

bool gap(String reason) => true;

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
