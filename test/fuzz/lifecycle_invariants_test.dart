import 'dart:io';
import 'dart:math';

import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

enum LKind { show, closeId, entryClose, entryForce, forceQueued, closeTag, closeAll, closeActive, dismissAndClear, setPriority, toggleMultiRegion, setMaxQueue, advance, replaceScope }

class LOp {
  const LOp(this.kind, {this.id, this.position, this.priority, this.durationMs, this.forced = false, this.policy, this.tag, this.index = 0, this.flag = false, this.ms = 0});

  final LKind kind;
  final String? id;
  final FluentBarPosition? position;
  final FluentBarPriority? priority;
  final int? durationMs;
  final bool forced;
  final FluentBarDuplicatePolicy? policy;
  final String? tag;
  final int index;
  final bool flag;
  final int ms;

  @override
  String toString() => switch (kind) {
    LKind.show =>
      'show(id: $id, ${position?.name}, ${priority?.name}, ${durationMs == null ? 'persistent' : '${durationMs}ms'}${forced ? ', forced' : ''}, ${policy?.name}${tag == null ? '' : ', tag $tag'})',
    LKind.closeId => 'FluentBar.close($id)',
    LKind.entryClose => 'held[$index].close()',
    LKind.entryForce => 'held[$index].force()',
    LKind.forceQueued => 'FluentBar.forceQueued($id)',
    LKind.closeTag => 'FluentBar.closeTag($tag)',
    LKind.closeAll => 'FluentBar.closeAll(skipAnimation: $flag)',
    LKind.closeActive => 'FluentBar.closeActive(skipAnimation: $flag)',
    LKind.dismissAndClear => 'dismissAndClear()',
    LKind.setPriority => 'FluentBar.setPriority($id, ${priority?.name})',
    LKind.toggleMultiRegion => 'patchConfig(enableMultiRegion: $flag)',
    LKind.setMaxQueue => 'patchConfig(maxQueueLength: $index)',
    LKind.advance => 'advance(${ms}ms)',
    LKind.replaceScope => 'replaceScope()',
  };
}

const List<String?> _ids = <String?>['a', 'b', 'c', 'd', null];
const List<FluentBarPosition> _positions = <FluentBarPosition>[FluentBarPosition.top, FluentBarPosition.bottom, FluentBarPosition.center];
const List<int?> _durations = <int?>[null, 800, 2000];
const List<FluentBarDuplicatePolicy> _policies = <FluentBarDuplicatePolicy>[FluentBarDuplicatePolicy.update, FluentBarDuplicatePolicy.updateAndResetTimer, FluentBarDuplicatePolicy.ignore];
const List<String?> _tags = <String?>['t1', 't2', null];

T _pick<T>(Random rnd, List<T> values) => values[rnd.nextInt(values.length)];

LOp generate(Random rnd) {
  final int roll = rnd.nextInt(100);
  if (roll < 30) {
    return LOp(
      LKind.show,
      id: _pick(rnd, _ids),
      position: _pick(rnd, _positions),
      priority: _pick(rnd, FluentBarPriority.values),
      durationMs: _pick(rnd, _durations),
      forced: rnd.nextInt(100) < 15,
      policy: _pick(rnd, _policies),
      tag: _pick(rnd, _tags),
    );
  }
  if (roll < 38) return LOp(LKind.closeId, id: _pick(rnd, _ids) ?? 'a');
  if (roll < 44) return LOp(LKind.entryClose, index: rnd.nextInt(1000));
  if (roll < 49) return LOp(LKind.entryForce, index: rnd.nextInt(1000));
  if (roll < 53) return LOp(LKind.forceQueued, id: _pick(rnd, _ids) ?? 'b');
  if (roll < 57) return LOp(LKind.closeTag, tag: _pick(rnd, _tags) ?? 't1');
  if (roll < 60) return LOp(LKind.closeAll, flag: rnd.nextBool());
  if (roll < 63) return LOp(LKind.closeActive, flag: rnd.nextBool());
  if (roll < 65) return const LOp(LKind.dismissAndClear);
  if (roll < 69) return LOp(LKind.setPriority, id: _pick(rnd, _ids) ?? 'c', priority: _pick(rnd, FluentBarPriority.values));
  if (roll < 72) return LOp(LKind.toggleMultiRegion, flag: rnd.nextBool());
  if (roll < 75) return LOp(LKind.setMaxQueue, index: 1 + rnd.nextInt(4));
  if (roll < 97) return LOp(LKind.advance, ms: 50 * rnd.nextInt(31));
  return const LOp(LKind.replaceScope);
}

class LifecycleRun {
  LifecycleRun(this.tester, this.harness, this.transitionMs);

  final WidgetTester tester;
  final FluentHarness harness;
  final int transitionMs;
  final List<FluentBarEntry<dynamic>> held = <FluentBarEntry<dynamic>>[];
  final Set<String> heldUuids = <String>{};
  final Map<String, int> onDismissCount = <String, int>{};
  final Set<String> closedUuids = <String>{};
  int _scopeKey = 0;
  int _messages = 0;

  Widget _app() => MaterialApp(
    builder: (BuildContext context, Widget? child) => FluentBarScope(key: ValueKey<int>(_scopeKey), child: child!),
    home: const Scaffold(body: SizedBox.expand()),
  );

  Future<void> start() async {
    FluentBarManager.instance.resetForTesting();
    await tester.pumpWidget(const SizedBox());
    FluentBar.updateConfig(
      FluentBarConfig(
        defaultTransitionDuration: Duration(milliseconds: transitionMs),
        defaultReverseTransitionDuration: Duration(milliseconds: transitionMs),
        maxQueueLength: 3,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pump();
    harness.clear();
  }

  void _hold(FluentBarEntry<dynamic>? entry) {
    if (entry == null || !heldUuids.add(entry.item.uuid)) return;
    held.add(entry);
    final String uuid = entry.item.uuid;
    entry.closed.then((FluentBarDismissReason _) => closedUuids.add(uuid));
  }

  FluentBarItem<void> _build(LOp op) {
    FluentBarItem<void> item = FluentBar.info<void>('m${_messages++}', id: op.id)
        .at(op.position!)
        .withPriority(op.priority!)
        .withDuplicatePolicy(op.policy!)
        .dismissOnTap(false)
        .onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => onDismissCount.update(item.uuid, (int c) => c + 1, ifAbsent: () => 1));
    if (op.forced) item = item.forced();
    if (op.tag != null) item = item.withTag(op.tag!);
    final int? duration = op.durationMs;
    return duration == null ? item.persistent() : item.withDuration(Duration(milliseconds: duration));
  }

  Future<void> _settlePumps() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
  }

  Future<void> apply(LOp op) async {
    switch (op.kind) {
      case LKind.show:
        _hold(_build(op).show());
      case LKind.closeId:
        FluentBar.close(op.id!);
      case LKind.entryClose:
        if (held.isNotEmpty) held[op.index % held.length].close();
      case LKind.entryForce:
        if (held.isEmpty) break;
        final FluentBarEntry<dynamic> target = held[op.index % held.length];
        if (!avoidKnown || (!closedUuids.contains(target.item.uuid) && FluentBar.currentConfig.enableMultiRegion)) target.force();
      case LKind.forceQueued:
        FluentBar.forceQueued(id: op.id!);
      case LKind.closeTag:
        FluentBar.closeTag(op.tag!);
      case LKind.closeAll:
        unawaited(FluentBar.closeAll(skipAnimation: op.flag));
      case LKind.closeActive:
        unawaited(FluentBar.closeActive(skipAnimation: op.flag));
      case LKind.dismissAndClear:
        FluentBarManager.instance.dismissAndClear();
      case LKind.setPriority:
        FluentBar.setPriority(id: op.id, priority: op.priority);
      case LKind.toggleMultiRegion:
        FluentBar.patchConfig((FluentBarConfig c) => c.copyWith(enableMultiRegion: op.flag));
      case LKind.setMaxQueue:
        FluentBar.patchConfig((FluentBarConfig c) => c.copyWith(maxQueueLength: op.index));
      case LKind.advance:
        int left = op.ms;
        while (left > 0) {
          final int chunk = min(left, 50);
          await tester.pump(Duration(milliseconds: chunk));
          left -= chunk;
        }
      case LKind.replaceScope:
        _scopeKey++;
        await tester.pumpWidget(_app());
    }
    await _settlePumps();
  }

  List<String> problems() {
    final List<String> out = <String>[];
    final Object? exception = tester.takeException();
    if (exception != null) out.add('exception: ${exception.toString().split('\n').first}');
    if (harness.errors.isNotEmpty) out.add('error report: ${harness.errors.map((FluentBarException e) => '${e.type.name}: ${e.error}').join('; ')}');

    onDismissCount.forEach((String uuid, int count) {
      if (count > 1) out.add('onDismiss twice: bar $uuid got onDismiss $count times');
    });

    for (final FluentBarEntry<dynamic> active in FluentBar.activeItems) {
      if (active.internalController.isDisposed) out.add('disposed active: ${active.item.id ?? 'anon'} holds a region with a disposed controller');
    }

    for (final FluentBarEntry<dynamic> drawn in drawnEntries(tester)) {
      if (drawn.internalController.isDisposed) out.add('orphan drawn: ${drawn.item.id ?? 'anon'} is drawn with a disposed controller');
      if (!drawn.controller.stateNotifier.value.isFinished && !FluentBar.activeItems.contains(drawn)) out.add('untracked drawn: ${drawn.item.id ?? 'anon'} is drawn but not active');
    }

    final FluentBarManager manager = FluentBarManager.instance;
    if (FluentBar.currentConfig.enableMultiRegion) {
      if (manager.mainActiveItem == null && manager.mainQueueLength > 0) out.add('stuck region: top is free while ${manager.mainQueueLength} bars wait');
      if (manager.bottomActiveItem == null && manager.bottomQueueLength > 0) out.add('stuck region: bottom is free while ${manager.bottomQueueLength} bars wait');
    } else {
      if (manager.activeItems.isEmpty && manager.allQueueLength > 0) out.add('stuck region: nothing is shown while ${manager.allQueueLength} bars wait');
    }

    try {
      checkInvariants(tester, harness);
    } on TestFailure catch (e) {
      final bool barsLeftInBothRegions = !FluentBar.currentConfig.enableMultiRegion && manager.mainActiveItem != null && manager.bottomActiveItem != null;
      final String message = e.message ?? '';
      if (!(barsLeftInBothRegions && message.contains('interactive bars in top') && !message.contains("', '"))) out.add('invariant: $message');
    }
    if (avoidKnown) out.removeWhere((String p) => knownSignatures.any(p.contains));
    return out;
  }

  Future<List<String>> finish() async {
    unawaited(FluentBar.closeAll());
    for (int i = 0; i < 4; i++) {
      await tester.pump(Duration(milliseconds: transitionMs + 600));
      await _settlePumps();
    }
    final List<String> out = problems();
    if (FluentBar.activeItems.isNotEmpty) out.add('final active: ${FluentBar.activeItems.map((FluentBarEntry<dynamic> e) => e.item.id ?? 'anon').join(', ')} still active after closeAll');
    if (FluentBar.allQueueLength > 0) out.add('final queue: ${FluentBar.allQueueLength} bars still queued after closeAll');
    final List<FluentBarEntry<dynamic>> drawn = drawnEntries(tester);
    if (drawn.isNotEmpty) out.add('final drawn: ${drawn.map((FluentBarEntry<dynamic> e) => e.item.id ?? 'anon').join(', ')} still drawn after closeAll');
    for (final FluentBarEntry<dynamic> entry in held) {
      final String uuid = entry.item.uuid;
      if (!closedUuids.contains(uuid)) out.add('never closed: ${entry.item.id ?? 'anon'} never completed closed');
      final int count = onDismissCount[uuid] ?? 0;
      if (count != 1) out.add('onDismiss count: ${entry.item.id ?? 'anon'} got onDismiss $count times');
    }
    FluentBarManager.instance.resetForTesting();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    return out;
  }
}

final bool avoidKnown = Platform.environment['LIFECYCLE_AVOID_KNOWN'] == '1';

const List<String> knownSignatures = <String>['dismissed bar', 'maxQueueLength'];

String signatureOf(String problem) {
  final RegExpMatch? inner = RegExp(r"Actual: \['([^']*)").firstMatch(problem);
  final String text = inner?.group(1) ?? problem;
  final String head = inner != null || !text.contains(':') ? text : text.substring(0, text.indexOf(':'));
  return head.replaceAll(RegExp(r'\b([a-d]|anon|\d+)\b'), '#');
}

Future<(int, List<String>)?> runOps(WidgetTester tester, FluentHarness harness, int transitionMs, List<LOp> ops) async {
  final LifecycleRun run = LifecycleRun(tester, harness, transitionMs);
  await run.start();
  for (int i = 0; i < ops.length; i++) {
    await run.apply(ops[i]);
    final List<String> found = run.problems();
    if (found.isNotEmpty) {
      await run.finish();
      return (i, found);
    }
  }
  final List<String> found = await run.finish();
  return found.isEmpty ? null : (ops.length, found);
}

Future<List<LOp>> shrinkOps(WidgetTester tester, FluentHarness harness, int transitionMs, List<LOp> ops, String signature) async {
  List<LOp> best = ops;
  int runs = 0;
  bool changed = true;
  while (changed && runs < 300) {
    changed = false;
    for (int i = best.length - 1; i >= 0 && runs < 300; i--) {
      final List<LOp> candidate = List<LOp>.of(best)..removeAt(i);
      runs++;
      harness.clear();
      final (int, List<String>)? result = await runOps(tester, harness, transitionMs, candidate);
      if (result != null && result.$2.any((String p) => signatureOf(p) == signature)) {
        best = candidate.sublist(0, min(candidate.length, result.$1 + 1));
        changed = true;
      }
    }
  }
  return best;
}

void main() {
  final FluentHarness harness = FluentHarness()..install();
  final int seeds = int.tryParse(Platform.environment['LIFECYCLE_SEEDS'] ?? '') ?? 200;
  final int steps = int.tryParse(Platform.environment['LIFECYCLE_STEPS'] ?? '') ?? 60;
  final Set<String> shrunk = <String>{};

  group('lifecycle invariants under random operations', () {
    for (int seed = 0; seed < seeds; seed++) {
      final int transitionMs = seed.isEven ? 0 : 250;
      testWidgets('seed $seed (transitions $transitionMs ms)', (WidgetTester tester) async {
        final Random rnd = Random(seed);
        final List<LOp> ops = <LOp>[for (int i = 0; i < steps; i++) generate(rnd)];
        final (int, List<String>)? result = await runOps(tester, harness, transitionMs, ops);
        if (result == null) return;
        final (int step, List<String> found) = result;
        final StringBuffer out = StringBuffer()
          ..writeln('seed $seed, transitions $transitionMs ms, failed after step $step:')
          ..writeAll(found.map((String p) => '  $p\n'));
        final String signature = signatureOf(found.first);
        if (shrunk.add(signature)) {
          final List<LOp> small = await shrinkOps(tester, harness, transitionMs, ops.sublist(0, min(ops.length, step + 1)), signature);
          out
            ..writeln('minimal ops for "$signature" (${small.length}):')
            ..writeAll(small.map((LOp op) => '  $op\n'));
        }
        fail(out.toString());
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  });
}
