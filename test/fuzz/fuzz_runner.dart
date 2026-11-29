import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'queue_model.dart';

class FuzzFailure {
  const FuzzFailure(this.step, this.signature, this.message);

  final int step;
  final String signature;
  final String message;
}

const List<FluentBarPosition> _positions = <FluentBarPosition>[FluentBarPosition.top, FluentBarPosition.top, FluentBarPosition.bottom, FluentBarPosition.bottom, FluentBarPosition.center];
const List<int> _durations = <int>[1050, 2050, 3050, 4050];
const List<String> _tags = <String>['t1', 't2'];

class FuzzScenario {
  FuzzScenario(this.tester, this.harness, this.settings) : model = QueueModel(settings);

  final WidgetTester tester;
  final FluentHarness harness;
  final FuzzSettings settings;
  final QueueModel model;
  final Map<int, String> uuidOf = <int, String>{};
  final Map<String, int> serialOf = <String, int>{};
  final Map<String, int> onDismissCount = <String, int>{};
  final List<FuzzOp> applied = <FuzzOp>[];
  TestGesture? _gesture;
  int _messages = 0;

  FluentBarConfig get config => FluentBarConfig(
    defaultTransitionDuration: Duration(milliseconds: settings.transitionMs),
    defaultReverseTransitionDuration: Duration(milliseconds: settings.transitionMs),
    maxQueueLength: settings.maxQueueLength,
  );

  Future<void> start() => harness.boot(tester, config: config);

  Future<void> finish() async {
    final TestGesture? gesture = _gesture;
    _gesture = null;
    if (gesture != null) await gesture.up();
    await harness.cleanup(tester);
  }

  Future<FuzzFailure?> step(FuzzOp op) async {
    if (model.check(op) != null) return null;
    final int index = applied.length;
    applied.add(op);
    final String? immediate = await _apply(op);
    final Object? exception = tester.takeException();
    if (exception != null) return _failure(index, 'G4 exception: $exception');
    if (immediate != null && !(settings.avoidKnown && _isKnown(immediate))) return _failure(index, immediate);
    if (!model.comparable) return null;
    final String? mismatch = compare();
    return mismatch == null ? null : _failure(index, mismatch);
  }

  Future<FuzzFailure?> drain() async {
    for (int i = 0; i < 20 && !model.comparable; i++) {
      final FuzzFailure? failure = await step(const AdvanceOp(500));
      if (failure != null) return failure;
    }
    return null;
  }

  FuzzFailure _failure(int index, String message) {
    final int colon = message.indexOf(':');
    return FuzzFailure(index, colon < 0 ? message : message.substring(0, colon), message);
  }

  Future<void> _pump() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    model.advance(1);
  }

  FluentBarItem<void> _build(ShowOp eff, String? id) {
    FluentBarItem<void> item = FluentBar.info<void>('m${_messages++}', id: id)
        .withPriority(eff.priority)
        .withDuplicatePolicy(eff.policy)
        .withRelocationStrategy(eff.relocation)
        .dismissOnTap(false)
        .pauseOnTouch()
        .at(eff.position)
        .onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => onDismissCount.update(item.uuid, (int c) => c + 1, ifAbsent: () => 1));
    if (eff.forced) item = item.forced();
    final String? tag = eff.tag;
    if (tag != null) item = item.withTag(tag);
    final int? duration = eff.durationMs;
    item = duration == null ? item.persistent() : item.withDuration(Duration(milliseconds: duration));
    if (eff.progress) item = item.withProgress(FluentBarProgressState.value((_messages % 9 + 1) / 10));
    return item;
  }

  String _labelOfSerial(int serial) => model.bars[serial].label;

  String _labelOf(FluentBarEntry<dynamic>? entry) {
    if (entry == null) return '-';
    final int? serial = serialOf[entry.item.uuid];
    return serial == null ? '?${entry.item.id ?? 'anon'}' : _labelOfSerial(serial);
  }

  Future<String?> _show(ShowOp eff, String? id, ShowOutcome Function() modelStep) async {
    final FluentBarEntry<void>? entry = _build(eff, id).show();
    final ShowOutcome outcome = modelStep();
    await _pump();
    final ModelBar? created = outcome.created;
    if (entry == null) {
      return 'G9 show null: show() returned null for ${created?.label ?? id ?? 'anon'}${outcome.dropped == null ? '' : ' (the model drops ${outcome.dropped!.label})'}';
    }
    if (created != null) {
      final String uuid = entry.item.uuid;
      final int? known = serialOf[uuid];
      if (known != null) return 'G8 merged: the library treated ${created.label} as the same bar as ${_labelOfSerial(known)}';
      serialOf[uuid] = created.serial;
      uuidOf[created.serial] = uuid;
    }
    return null;
  }

  Future<String?> _apply(FuzzOp op) async {
    switch (op) {
      case ShowOp():
        final ShowOp eff = model.effectiveShow(op);
        final String? id = op.slot == null ? null : model.idFor(op.slot!);
        return _show(eff, id, () => model.show(op));
      case MoveOp():
        final ModelBar bar = model.aliveSlot(op.slot)!;
        final ShowOp eff = ShowOp(
          slot: op.slot,
          position: op.position,
          priority: bar.priority,
          tag: bar.tags.isEmpty ? null : bar.tags.first,
          durationMs: bar.durationMs,
          progress: bar.progress,
          relocation: bar.relocation,
        );
        return _show(eff, bar.id, () {
          model.move(op);
          return const ShowOutcome();
        });
      case UpdateOp():
        FluentBar.find(model.idFor(op.slot))?.update(message: 'u${_messages++}');
      case CloseOp():
        FluentBar.close(model.idFor(op.slot));
      case ForceQueuedOp():
        FluentBar.forceQueued(id: model.idFor(op.slot));
      case PriorityOp():
        FluentBar.setPriority(id: model.idFor(op.slot), newPriority: op.priority);
      case CloseTagOp():
        FluentBar.closeTag(op.tag);
      case ClearQueueOp():
        FluentBar.clearQueue();
      case CloseAllOp():
        unawaited(FluentBar.closeAll());
      case HoldOp():
        final Finder finder = findBar(model.idFor(op.slot));
        final int count = finder.evaluate().length;
        if (count != 1) {
          model.apply(op);
          return 'G7 hold target: ${model.idFor(op.slot)} is drawn $count times';
        }
        _gesture = await tester.startGesture(tester.getCenter(find.descendant(of: finder, matching: find.byType(Text)).first));
      case ReleaseOp():
        final TestGesture? gesture = _gesture;
        _gesture = null;
        if (gesture != null) await gesture.up();
      case AdvanceOp():
        int left = op.ms;
        while (left > 0) {
          final int chunk = min(left, settings.chunkMs);
          await tester.pump(Duration(milliseconds: chunk));
          left -= chunk;
        }
      case CompleteOp():
        FluentBar.find(model.idFor(op.slot))?.completeProgress(message: 'done');
      case FailOp():
        FluentBar.find(model.idFor(op.slot))?.failProgress(message: 'failed');
    }
    model.apply(op);
    await _pump();
    return null;
  }

  String? compare() {
    final List<String> problems = <String>[];
    for (final ModelRegion region in ModelRegion.values) {
      final BarRegion barRegion = region == ModelRegion.top ? BarRegion.top : BarRegion.bottom;
      final RegionModel expected = model.regions[region]!;
      final String expectedActive = expected.active?.label ?? '-';
      final String actualActive = _labelOf(activeOf(barRegion));
      if (expectedActive != actualActive) problems.add('G8 active ${region.name}: expected $expectedActive, got $actualActive');
      final List<String> expectedQueue = expected.queue.map((ModelBar b) => b.label).toList();
      final List<String> actualQueue = queueOf(barRegion).map(_labelOf).toList();
      if (expectedQueue.join(',') != actualQueue.join(',')) problems.add('G8 queue ${region.name}: expected [${expectedQueue.join(', ')}], got [${actualQueue.join(', ')}]');
    }
    for (final ModelBar bar in model.bars) {
      final String? uuid = uuidOf[bar.serial];
      if (uuid == null) continue;
      final List<FluentBarDismissReason> actual = harness.dismissals[uuid] ?? const <FluentBarDismissReason>[];
      final int callbacks = onDismissCount[uuid] ?? 0;
      final String reasons = actual.map((FluentBarDismissReason r) => r.name).join(', ');
      if (!bar.ended) {
        if (actual.isNotEmpty) problems.add('G9 alive bar ended: ${bar.label} is alive in the model, the library ended it with [$reasons]');
        if (callbacks != 0) problems.add('G9 alive bar onDismiss: ${bar.label} is alive in the model, onDismiss fired $callbacks times');
        continue;
      }
      if (bar.reason == FluentBarDismissReason.dropped) {
        if (actual.length != 1 || actual.single != FluentBarDismissReason.dropped || callbacks != 1) {
          problems.add('G9 dropped: ${bar.label} was dropped, dismissed events: [$reasons], onDismiss fired $callbacks times');
        }
        continue;
      }
      if (actual.length != 1) {
        problems.add('G9 dismissed count: ${bar.label} should end once (${bar.anyReason ? 'any reason' : bar.reason!.name}), dismissed events: [$reasons]');
      } else if (!bar.anyReason && actual.single != bar.reason) {
        problems.add('G9 reason: ${bar.label} should end with ${bar.reason!.name}, got ${actual.single.name}');
      }
      if (callbacks != 1) {
        problems.add('G9 onDismiss${bar.endedWaiting ? ' of a waiting bar' : ''}: onDismiss of ${bar.label} (${bar.anyReason ? 'any reason' : bar.reason!.name}) fired $callbacks times');
      }
    }
    if (harness.errors.isNotEmpty) problems.add('G4 error report: ${harness.errors.map((FluentBarException e) => '${e.type.name}: ${e.error}').join('; ')}');
    try {
      checkInvariants(tester, harness);
    } on TestFailure catch (e) {
      problems.add('G7 invariant: ${e.message}');
    }
    if (settings.avoidKnown) problems.removeWhere(_isKnown);
    return problems.isEmpty ? null : problems.join('\n');
  }
}

bool _isKnown(String problem) => knownFindingSignatures.any(problem.startsWith);

FuzzOp generateOp(Random rnd, QueueModel model) {
  if (model.uncertain) return AdvanceOp(100 * (1 + rnd.nextInt(10)));
  for (int attempt = 0; attempt < 25; attempt++) {
    final FuzzOp op = _candidate(rnd, model);
    if (model.check(op) == null) return op;
  }
  return AdvanceOp(model.settings.transitionMs > 0 ? 100 : 500);
}

T _pick<T>(Random rnd, List<T> values) => values[rnd.nextInt(values.length)];

int _slot(Random rnd, QueueModel model) {
  final List<int> alive = <int>[
    for (final ModelBar bar in model.aliveBars)
      if (bar.id != null) model.slotOf(bar.id)!,
  ];
  if (alive.isNotEmpty && rnd.nextDouble() < 0.85) return _pick(rnd, alive);
  return rnd.nextInt(6);
}

FuzzOp _candidate(Random rnd, QueueModel model) {
  final bool transitions = model.settings.transitionMs > 0;
  final int roll = rnd.nextInt(100);
  if (roll < 34) {
    final bool progress = rnd.nextDouble() < 0.15;
    final double policyRoll = rnd.nextDouble();
    return ShowOp(
      slot: rnd.nextDouble() < 0.8 ? rnd.nextInt(6) : null,
      position: _pick(rnd, _positions),
      priority: _pick(rnd, FluentBarPriority.values),
      policy: policyRoll < 0.4
          ? FluentBarDuplicatePolicy.update
          : policyRoll < 0.6
          ? FluentBarDuplicatePolicy.updateAndResetTimer
          : policyRoll < 0.85
          ? FluentBarDuplicatePolicy.ignore
          : FluentBarDuplicatePolicy.allow,
      forced: rnd.nextDouble() < 0.15,
      tag: rnd.nextDouble() < 0.4 ? _pick(rnd, _tags) : null,
      durationMs: transitions || progress || rnd.nextDouble() < 0.3 ? null : _pick(rnd, _durations),
      progress: progress,
      relocation: _pick(rnd, FluentBarRelocationStrategy.values),
    );
  }
  if (roll < 50) return AdvanceOp(transitions ? 50 * rnd.nextInt(9) : 100 * rnd.nextInt(31));
  if (roll < 56) return MoveOp(_slot(rnd, model), _pick(rnd, _positions));
  if (roll < 60) return UpdateOp(_slot(rnd, model));
  if (roll < 67) return CloseOp(_slot(rnd, model));
  if (roll < 71) return ForceQueuedOp(_slot(rnd, model));
  if (roll < 76) return PriorityOp(_slot(rnd, model), _pick(rnd, FluentBarPriority.values));
  if (roll < 79) return CloseTagOp(_pick(rnd, _tags));
  if (roll < 80) return const ClearQueueOp();
  if (roll < 81) return const CloseAllOp();
  if (roll < 90) return model.gestureDown ? const ReleaseOp() : HoldOp(_slot(rnd, model));
  if (roll < 95) return CompleteOp(_slot(rnd, model));
  return FailOp(_slot(rnd, model));
}

Future<(List<FuzzOp>, FuzzFailure?)> runGenerated(WidgetTester tester, FluentHarness harness, FuzzSettings settings, int seed, int steps) async {
  final FuzzScenario scenario = FuzzScenario(tester, harness, settings);
  await scenario.start();
  final Random rnd = Random(seed);
  FuzzFailure? failure;
  for (int i = 0; i < steps && failure == null; i++) {
    failure = await scenario.step(generateOp(rnd, scenario.model));
  }
  failure ??= await scenario.drain();
  await scenario.finish();
  return (List<FuzzOp>.of(scenario.applied), failure);
}

Future<(List<FuzzOp>, FuzzFailure?)> replay(WidgetTester tester, FluentHarness harness, FuzzSettings settings, List<FuzzOp> ops) async {
  final FuzzScenario scenario = FuzzScenario(tester, harness, settings);
  await scenario.start();
  FuzzFailure? failure;
  for (final FuzzOp op in ops) {
    failure = await scenario.step(op);
    if (failure != null) break;
  }
  failure ??= await scenario.drain();
  await scenario.finish();
  return (List<FuzzOp>.of(scenario.applied), failure);
}

Future<(List<FuzzOp>, FuzzFailure)> shrink(WidgetTester tester, FluentHarness harness, FuzzSettings settings, List<FuzzOp> ops, FuzzFailure failure) async {
  List<FuzzOp> best = ops;
  FuzzFailure bestFailure = failure;
  int runs = 0;
  bool changed = true;
  while (changed && runs < 600) {
    changed = false;
    for (int i = best.length - 1; i >= 0 && runs < 600; i--) {
      if (i >= best.length) continue;
      final List<FuzzOp> candidate = List<FuzzOp>.of(best)..removeAt(i);
      runs++;
      final (List<FuzzOp> applied, FuzzFailure? result) = await replay(tester, harness, settings, candidate);
      if (result != null && result.signature == bestFailure.signature && applied.length < best.length) {
        best = applied;
        bestFailure = result;
        changed = true;
      }
    }
  }
  return (best, bestFailure);
}

String reproduction(FuzzSettings settings, List<FuzzOp> ops) {
  final StringBuffer out = StringBuffer()
    ..writeln('await expectScenario(tester, harness, const ${settings.toDart()}, const <FuzzOp>[')
    ..writeAll(ops.map((FuzzOp op) => '  ${op.toDart()},\n'))
    ..writeln(']);');
  return out.toString();
}

Future<void> expectScenario(WidgetTester tester, FluentHarness harness, FuzzSettings settings, List<FuzzOp> ops) async {
  final (List<FuzzOp> _, FuzzFailure? failure) = await replay(tester, harness, settings, ops);
  expect(failure, isNull, reason: failure == null ? null : 'step ${failure.step}: ${failure.message}');
}

Future<void> fuzzSeed(WidgetTester tester, FluentHarness harness, FuzzSettings settings, int seed, int steps, Set<String> shrunk) async {
  final (List<FuzzOp> ops, FuzzFailure? failure) = await runGenerated(tester, harness, settings, seed, steps);
  if (failure == null) return;
  final StringBuffer out = StringBuffer()
    ..writeln('seed $seed failed at step ${failure.step} of ${ops.length}:')
    ..writeln(failure.message)
    ..writeln()
    ..writeln(reproduction(settings, ops));
  if (shrunk.add(failure.signature)) {
    final (List<FuzzOp> small, FuzzFailure smallFailure) = await shrink(tester, harness, settings, ops, failure);
    out
      ..writeln('shrunk to ${small.length} operations, step ${smallFailure.step}:')
      ..writeln(smallFailure.message)
      ..writeln()
      ..writeln(reproduction(settings, small));
  }
  fail(out.toString());
}
