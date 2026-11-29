import 'dart:io';

import 'package:fluent_bar/fluent_bar.dart';

final bool avoidKnownFindings = Platform.environment['FUZZ_STRICT'] != '1';

const List<String> knownFindingSignatures = <String>['G9 onDismiss of a waiting bar', 'G9 show null', 'G9 dropped'];

enum ModelRegion { top, bottom }

ModelRegion regionFor(FluentBarPosition position) => position == FluentBarPosition.bottom ? ModelRegion.bottom : ModelRegion.top;

String _enum(String type, Enum value) => '$type.${value.name}';

sealed class FuzzOp {
  const FuzzOp();

  String toDart();
}

class ShowOp extends FuzzOp {
  const ShowOp({
    this.slot,
    this.position = FluentBarPosition.top,
    this.priority = FluentBarPriority.normal,
    this.policy = FluentBarDuplicatePolicy.update,
    this.forced = false,
    this.tag,
    this.durationMs,
    this.progress = false,
    this.relocation = FluentBarRelocationStrategy.queueNext,
  });

  final int? slot;
  final FluentBarPosition position;
  final FluentBarPriority priority;
  final FluentBarDuplicatePolicy policy;
  final bool forced;
  final String? tag;
  final int? durationMs;
  final bool progress;
  final FluentBarRelocationStrategy relocation;

  @override
  String toDart() {
    final List<String> args = <String>[
      if (slot != null) 'slot: $slot',
      if (position != FluentBarPosition.top) 'position: ${_enum('FluentBarPosition', position)}',
      if (priority != FluentBarPriority.normal) 'priority: ${_enum('FluentBarPriority', priority)}',
      if (policy != FluentBarDuplicatePolicy.update) 'policy: ${_enum('FluentBarDuplicatePolicy', policy)}',
      if (forced) 'forced: true',
      if (tag != null) "tag: '$tag'",
      if (durationMs != null) 'durationMs: $durationMs',
      if (progress) 'progress: true',
      if (relocation != FluentBarRelocationStrategy.queueNext) 'relocation: ${_enum('FluentBarRelocationStrategy', relocation)}',
    ];
    return 'ShowOp(${args.join(', ')})';
  }
}

class MoveOp extends FuzzOp {
  const MoveOp(this.slot, this.position);

  final int slot;
  final FluentBarPosition position;

  @override
  String toDart() => 'MoveOp($slot, ${_enum('FluentBarPosition', position)})';
}

class UpdateOp extends FuzzOp {
  const UpdateOp(this.slot);

  final int slot;

  @override
  String toDart() => 'UpdateOp($slot)';
}

class CloseOp extends FuzzOp {
  const CloseOp(this.slot);

  final int slot;

  @override
  String toDart() => 'CloseOp($slot)';
}

class ForceQueuedOp extends FuzzOp {
  const ForceQueuedOp(this.slot);

  final int slot;

  @override
  String toDart() => 'ForceQueuedOp($slot)';
}

class PriorityOp extends FuzzOp {
  const PriorityOp(this.slot, this.priority);

  final int slot;
  final FluentBarPriority priority;

  @override
  String toDart() => 'PriorityOp($slot, ${_enum('FluentBarPriority', priority)})';
}

class CloseTagOp extends FuzzOp {
  const CloseTagOp(this.tag);

  final String tag;

  @override
  String toDart() => "CloseTagOp('$tag')";
}

class ClearQueueOp extends FuzzOp {
  const ClearQueueOp();

  @override
  String toDart() => 'ClearQueueOp()';
}

class CloseAllOp extends FuzzOp {
  const CloseAllOp();

  @override
  String toDart() => 'CloseAllOp()';
}

class HoldOp extends FuzzOp {
  const HoldOp(this.slot);

  final int slot;

  @override
  String toDart() => 'HoldOp($slot)';
}

class ReleaseOp extends FuzzOp {
  const ReleaseOp();

  @override
  String toDart() => 'ReleaseOp()';
}

class AdvanceOp extends FuzzOp {
  const AdvanceOp(this.ms);

  final int ms;

  @override
  String toDart() => 'AdvanceOp($ms)';
}

class CompleteOp extends FuzzOp {
  const CompleteOp(this.slot);

  final int slot;

  @override
  String toDart() => 'CompleteOp($slot)';
}

class FailOp extends FuzzOp {
  const FailOp(this.slot);

  final int slot;

  @override
  String toDart() => 'FailOp($slot)';
}

class FuzzSettings {
  const FuzzSettings({this.transitionMs = 0, this.maxQueueLength = 8, this.allowOverflow = false, this.avoidKnown = false});

  final int transitionMs;
  final int maxQueueLength;
  final bool allowOverflow;
  final bool avoidKnown;

  bool get reuseIds => transitionMs == 0;

  int get chunkMs => transitionMs == 0 ? 100 : 50;

  String toDart() => 'FuzzSettings(transitionMs: $transitionMs, maxQueueLength: $maxQueueLength, allowOverflow: $allowOverflow)';
}

class ModelBar {
  ModelBar({
    required this.serial,
    required this.id,
    required this.position,
    required this.priority,
    required this.forced,
    required this.tags,
    required this.durationMs,
    required this.progress,
    required this.relocation,
  });

  final int serial;
  final String? id;
  FluentBarPosition position;
  FluentBarPriority priority;
  bool forced;
  bool forcedUnknown = false;
  final Set<String> tags;
  final int? durationMs;
  final bool progress;
  bool progressDone = false;
  final FluentBarRelocationStrategy relocation;
  bool front = false;
  bool tainted = false;
  int? deadlineLo;
  int? deadlineHi;
  int? remainingLo;
  int? remainingHi;
  bool ended = false;
  bool anyReason = false;
  bool endedWaiting = false;
  FluentBarDismissReason? reason;

  ModelRegion get region => regionFor(position);

  bool get isForcedOrUnknown => forced || forcedUnknown;

  String get label => '${id ?? 'anon'}#$serial';
}

class RegionModel {
  ModelBar? active;
  final List<ModelBar> queue = <ModelBar>[];

  bool get hasFront => queue.any((ModelBar b) => b.front);
}

class ShowOutcome {
  const ShowOutcome({this.created, this.dropped});

  final ModelBar? created;
  final ModelBar? dropped;
}

class QueueModel {
  QueueModel(this.settings);

  static const int slack = 20;

  final FuzzSettings settings;
  final Map<ModelRegion, RegionModel> regions = <ModelRegion, RegionModel>{ModelRegion.top: RegionModel(), ModelRegion.bottom: RegionModel()};
  final List<ModelBar> bars = <ModelBar>[];
  final Map<int, int> _generation = <int, int>{};
  final Map<ModelRegion, int> _busyUntil = <ModelRegion, int>{ModelRegion.top: 0, ModelRegion.bottom: 0};
  int now = 0;
  int _serial = 0;
  ModelBar? held;
  bool gestureDown = false;

  String idFor(int slot) => settings.reuseIds ? 'b$slot' : 'b$slot.${_generation[slot] ?? 0}';

  int? slotOf(String? id) {
    if (id == null) return null;
    final String body = id.substring(1).split('.').first;
    return int.tryParse(body);
  }

  ModelBar? alive(String? id) {
    if (id == null) return null;
    for (final RegionModel region in regions.values) {
      if (region.active?.id == id) return region.active;
      for (final ModelBar bar in region.queue) {
        if (bar.id == id) return bar;
      }
    }
    return null;
  }

  ModelBar? aliveSlot(int slot) => alive(idFor(slot));

  bool isActive(ModelBar bar) => regions[bar.region]!.active == bar;

  bool isBusy(ModelRegion region) => now < _busyUntil[region]!;

  bool get anyBusy => ModelRegion.values.any(isBusy);

  bool get uncertain => regions.values.any((RegionModel r) {
    final ModelBar? a = r.active;
    return a != null && a.deadlineLo != null && a.deadlineLo! <= now && now < a.deadlineHi!;
  });

  bool get comparable => !uncertain && !anyBusy;

  List<ModelBar> get aliveBars => <ModelBar>[
    for (final RegionModel r in regions.values) ...<ModelBar>[?r.active, ...r.queue],
  ];

  ShowOp effectiveShow(ShowOp op) {
    final ModelBar? existing = op.slot == null ? null : aliveSlot(op.slot!);
    if (existing == null) {
      if (op.progress) {
        return ShowOp(slot: op.slot, position: op.position, priority: op.priority, policy: op.policy, forced: op.forced, tag: op.tag, progress: true, relocation: op.relocation);
      }
      return op;
    }
    return ShowOp(
      slot: op.slot,
      position: existing.position,
      priority: op.priority,
      policy: op.policy,
      forced: op.forced,
      tag: existing.tags.isEmpty ? null : existing.tags.first,
      durationMs: existing.durationMs,
      progress: existing.progress,
      relocation: existing.relocation,
    );
  }

  String? check(FuzzOp op) {
    if (op is AdvanceOp) return null;
    if (uncertain) return 'a timeout may or may not have happened';
    switch (op) {
      case ShowOp():
        return _checkShow(op);
      case MoveOp():
        return _checkMove(op);
      case UpdateOp():
        return null;
      case CloseOp():
        return null;
      case ForceQueuedOp():
        final ModelBar? bar = aliveSlot(op.slot);
        if (bar == null || isActive(bar)) return 'not waiting';
        final RegionModel region = regions[bar.region]!;
        if (isBusy(bar.region)) return 'region between two bars';
        if (region.active != null && region.active!.isForcedOrUnknown) return 'forceItemFromQueue while a forced bar is shown';
        return null;
      case PriorityOp():
        final ModelBar? bar = aliveSlot(op.slot);
        if (bar == null) return null;
        if (isBusy(bar.region)) return 'region between two bars';
        if (isActive(bar)) return null;
        if (regions[bar.region]!.hasFront) return 'a relocated bar waits first';
        if (settings.avoidKnown && bar.forced && regions[bar.region]!.queue.any((ModelBar b) => b != bar && b.forced)) return 'known finding: forced bars are not ordered by priority';
        return null;
      case CloseTagOp():
        return null;
      case ClearQueueOp():
        return anyBusy ? 'region between two bars' : null;
      case CloseAllOp():
        return null;
      case HoldOp():
        if (settings.transitionMs > 0) return 'no holds with transitions';
        if (gestureDown) return 'already holding';
        final ModelBar? bar = aliveSlot(op.slot);
        if (bar == null || !isActive(bar) || bar.durationMs == null) return 'nothing to hold';
        return null;
      case ReleaseOp():
        return gestureDown ? null : 'nothing held';
      case CompleteOp(:final int slot):
      case FailOp(:final int slot):
        final ModelBar? bar = aliveSlot(slot);
        if (bar == null || !bar.progress || bar.progressDone) return 'no unfinished progress';
        return null;
      case AdvanceOp():
        return null;
    }
  }

  String? _checkShow(ShowOp raw) {
    if (settings.transitionMs > 0 && raw.durationMs != null) return 'no countdowns with transitions';
    final ShowOp op = effectiveShow(raw);
    final ModelBar? existing = op.slot == null ? null : aliveSlot(op.slot!);
    if (existing != null) {
      if (existing.tainted) return 'position of the bar is unclear after an ignored relocation';
      if (existing.progress && existing.progressDone) return 're-show of a finished progress';
      if (op.policy == FluentBarDuplicatePolicy.allow && !(existing.progress && !existing.progressDone)) return 'allow on a live id';
      if (settings.avoidKnown && op.policy == FluentBarDuplicatePolicy.ignore && existing.progress && !isActive(existing)) return 'known finding: an ignored progress duplicate changes the priority';
      if (op.policy == FluentBarDuplicatePolicy.ignore) return null;
      if (isBusy(existing.region)) return 'region between two bars';
      if (!isActive(existing)) {
        final RegionModel region = regions[existing.region]!;
        if (region.hasFront) return 'a relocated bar waits first';
        if (existing.progress && (op.priority.weight > existing.priority.weight || (op.forced && !existing.forced))) return 'merge of the priority of a progress bar';
        if ((op.forced || existing.forced) && (!(region.active?.forced ?? false) || region.active!.forcedUnknown)) return 'forced merge of a waiting bar';
        if (settings.avoidKnown && (op.forced || existing.forced) && region.queue.any((ModelBar b) => b != existing && b.forced)) return 'known finding: forced bars are not ordered by priority';
      }
      return null;
    }
    final ModelRegion target = regionFor(op.position);
    if (isBusy(target)) return 'region between two bars';
    final RegionModel region = regions[target]!;
    final ModelBar? active = region.active;
    if (active == null) return null;
    if (op.forced && active.forcedUnknown) return 'forced bar over a bar shown by forceItemFromQueue';
    if (op.forced && !active.forced) return null;
    if (region.hasFront) return 'a relocated bar waits first';
    if (settings.avoidKnown && op.forced && region.queue.any((ModelBar b) => b.forced && b.priority != op.priority)) return 'known finding: forced bars are not ordered by priority';
    if (region.queue.length >= settings.maxQueueLength) {
      if (!settings.allowOverflow) return 'queue full';
      if (op.forced) {
        if (region.queue.every((ModelBar b) => b.forced)) return 'queue full of forced bars';
        return null;
      }
      final bool someAfter = region.queue.any((ModelBar b) => _compareKey(b.front, b.forced, b.priority, b.serial, false, op.forced, op.priority, _serial) > 0);
      if (someAfter) return 'overflow would drop a bar other than the incoming one';
    }
    return null;
  }

  String? _checkMove(MoveOp op) {
    final ModelBar? bar = aliveSlot(op.slot);
    if (bar == null) return 'not alive';
    if (bar.tainted) return 'position of the bar is unclear after an ignored relocation';
    if (bar.progress && bar.progressDone) return 're-show of a finished progress';
    final ModelRegion target = regionFor(op.position);
    if (isBusy(bar.region) || isBusy(target)) return 'region between two bars';
    if (bar.progress) return null;
    if (!isActive(bar)) {
      if (target != bar.region) return 'moving a waiting bar to another region';
      if (regions[bar.region]!.hasFront) return 'a relocated bar waits first';
      return null;
    }
    if (target == bar.region) return null;
    if (bar.durationMs != null) return 'moving a bar with a countdown';
    final RegionModel to = regions[target]!;
    if (to.active == null) return null;
    switch (bar.relocation) {
      case FluentBarRelocationStrategy.queueNext:
        if (to.queue.length >= settings.maxQueueLength) return 'relocation into a full queue';
        if (to.queue.any((ModelBar b) => b.forced) || to.hasFront) return 'relocation before forced or relocated bars';
        if (to.active!.isForcedOrUnknown) return 'relocation next to a forced bar';
        return null;
      case FluentBarRelocationStrategy.forceReplace:
        if (to.active!.isForcedOrUnknown) return 'forceReplace over a forced bar';
        return null;
      case FluentBarRelocationStrategy.ignore:
        return null;
    }
  }

  static int _compareKey(bool aFront, bool aForced, FluentBarPriority aPriority, int aSerial, bool bFront, bool bForced, FluentBarPriority bPriority, int bSerial) {
    if (aFront != bFront) return aFront ? -1 : 1;
    if (aForced != bForced) return aForced ? -1 : 1;
    if (aPriority.weight != bPriority.weight) return bPriority.weight.compareTo(aPriority.weight);
    return aSerial.compareTo(bSerial);
  }

  static int _compare(ModelBar a, ModelBar b) => _compareKey(a.front, a.forced, a.priority, a.serial, b.front, b.forced, b.priority, b.serial);

  void _sort(RegionModel region) => region.queue.sort(_compare);

  void _busy(ModelRegion region) {
    if (settings.transitionMs > 0) _busyUntil[region] = now + settings.transitionMs + 100;
  }

  void _end(ModelBar bar, FluentBarDismissReason? reason) {
    bar.endedWaiting = regions[bar.region]!.active != bar || isBusy(bar.region);
    bar.ended = true;
    bar.reason = reason;
    bar.anyReason = reason == null;
    bar.deadlineLo = null;
    bar.deadlineHi = null;
    if (held == bar) held = null;
    final int? slot = slotOf(bar.id);
    if (slot != null && bar.id == idFor(slot)) _generation[slot] = (_generation[slot] ?? 0) + 1;
  }

  void _activate(RegionModel region, ModelBar bar, int lo, int hi) {
    region.active = bar;
    bar.front = false;
    final int? duration = bar.durationMs;
    if (duration != null) {
      bar.deadlineLo = lo + duration - slack;
      bar.deadlineHi = hi + duration + slack;
    }
  }

  void _dequeue(RegionModel region, int lo, int hi) {
    region.active = null;
    if (region.queue.isEmpty) return;
    _activate(region, region.queue.removeAt(0), lo, hi);
  }

  void _closeActive(ModelRegion key, FluentBarDismissReason? reason) {
    final RegionModel region = regions[key]!;
    final ModelBar? active = region.active;
    if (active == null) return;
    _end(active, reason);
    _busy(key);
    _dequeue(region, now, now);
  }

  ShowOutcome show(ShowOp raw) {
    final ShowOp op = effectiveShow(raw);
    final ModelBar? existing = op.slot == null ? null : aliveSlot(op.slot!);
    if (existing != null) {
      if (op.policy == FluentBarDuplicatePolicy.ignore) return const ShowOutcome();
      if (!isActive(existing)) {
        if (op.priority.weight > existing.priority.weight) existing.priority = op.priority;
        existing.forced = existing.forced || op.forced;
        _sort(regions[existing.region]!);
      } else {
        if (existing.forced != op.forced) existing.forcedUnknown = true;
        if (op.policy != FluentBarDuplicatePolicy.updateAndResetTimer || existing.durationMs == null) return const ShowOutcome();
        if (held == existing) {
          existing.remainingLo = existing.durationMs! - slack;
          existing.remainingHi = existing.durationMs! + slack;
        } else {
          existing.deadlineLo = now + existing.durationMs! - slack;
          existing.deadlineHi = now + existing.durationMs! + slack;
        }
      }
      return const ShowOutcome();
    }
    final ModelBar bar = ModelBar(
      serial: _serial++,
      id: op.slot == null ? null : idFor(op.slot!),
      position: op.position,
      priority: op.priority,
      forced: op.forced,
      tags: <String>{?op.tag},
      durationMs: op.durationMs,
      progress: op.progress,
      relocation: op.relocation,
    );
    bars.add(bar);
    final RegionModel region = regions[bar.region]!;
    final ModelBar? active = region.active;
    if (active == null) {
      _activate(region, bar, now, now);
    } else if (bar.forced && !active.forced) {
      _end(active, FluentBarDismissReason.force);
      _busy(bar.region);
      _activate(region, bar, now, now);
    } else {
      region.queue.add(bar);
      _sort(region);
      if (region.queue.length > settings.maxQueueLength) {
        final ModelBar victim = region.queue.lastWhere((ModelBar b) => !b.forced);
        region.queue.remove(victim);
        _end(victim, FluentBarDismissReason.dropped);
        return ShowOutcome(created: bar, dropped: victim);
      }
    }
    return ShowOutcome(created: bar);
  }

  void move(MoveOp op) {
    final ModelBar bar = aliveSlot(op.slot)!;
    final ModelRegion target = regionFor(op.position);
    if (bar.progress) return;
    if (isActive(bar) && bar.forced) bar.forcedUnknown = true;
    if (!isActive(bar) || target == bar.region) {
      bar.position = op.position;
      return;
    }
    final ModelRegion sourceKey = bar.region;
    final RegionModel source = regions[sourceKey]!;
    final RegionModel to = regions[target]!;
    final ModelBar? occupant = to.active;
    if (occupant != null && bar.relocation == FluentBarRelocationStrategy.ignore) {
      bar.tainted = true;
      return;
    }
    bar.position = op.position;
    _busy(sourceKey);
    _busy(target);
    if (occupant == null) {
      to.active = bar;
    } else if (bar.relocation == FluentBarRelocationStrategy.queueNext) {
      bar.front = true;
      to.queue.insert(0, bar);
    } else {
      _end(occupant, FluentBarDismissReason.force);
      to.active = bar;
    }
    source.active = null;
    _dequeue(source, now, now);
  }

  void close(int slot) {
    final ModelBar? bar = aliveSlot(slot);
    if (bar == null) return;
    if (isActive(bar)) {
      _closeActive(bar.region, FluentBarDismissReason.manual);
    } else {
      regions[bar.region]!.queue.remove(bar);
      _end(bar, FluentBarDismissReason.manual);
    }
  }

  void forceQueued(int slot) {
    final ModelBar bar = aliveSlot(slot)!;
    final RegionModel region = regions[bar.region]!;
    region.queue.remove(bar);
    final ModelBar? active = region.active;
    if (active != null) {
      _end(active, FluentBarDismissReason.force);
      _busy(bar.region);
    }
    bar.forcedUnknown = true;
    _activate(region, bar, now, now);
  }

  void changePriority(int slot, FluentBarPriority priority) {
    final ModelBar? bar = aliveSlot(slot);
    if (bar == null) return;
    bar.priority = priority;
    if (!isActive(bar)) _sort(regions[bar.region]!);
  }

  void closeTag(String tag) {
    for (final ModelRegion key in ModelRegion.values) {
      final RegionModel region = regions[key]!;
      final List<ModelBar> tagged = region.queue.where((ModelBar b) => b.tags.contains(tag)).toList();
      for (final ModelBar bar in tagged) {
        region.queue.remove(bar);
        _end(bar, FluentBarDismissReason.manual);
      }
      if (region.active?.tags.contains(tag) ?? false) _closeActive(key, FluentBarDismissReason.manual);
    }
  }

  void clearQueue() {
    for (final RegionModel region in regions.values) {
      for (final ModelBar bar in region.queue) {
        _end(bar, null);
      }
      region.queue.clear();
    }
  }

  void closeAll() {
    for (final ModelRegion key in ModelRegion.values) {
      final RegionModel region = regions[key]!;
      for (final ModelBar bar in region.queue) {
        _end(bar, null);
      }
      region.queue.clear();
      _closeActive(key, FluentBarDismissReason.manual);
    }
  }

  void hold(int slot) {
    final ModelBar bar = aliveSlot(slot)!;
    gestureDown = true;
    held = bar;
    bar.remainingLo = bar.deadlineLo! - now;
    bar.remainingHi = bar.deadlineHi! - now;
    bar.deadlineLo = null;
    bar.deadlineHi = null;
  }

  void release() {
    gestureDown = false;
    final ModelBar? bar = held;
    held = null;
    if (bar == null || bar.ended) return;
    bar.deadlineLo = now + bar.remainingLo!;
    bar.deadlineHi = now + bar.remainingHi!;
    bar.remainingLo = null;
    bar.remainingHi = null;
  }

  void finishProgress(int slot) => aliveSlot(slot)!.progressDone = true;

  void advance(int ms) {
    final int target = now + ms;
    for (final ModelRegion key in ModelRegion.values) {
      final RegionModel region = regions[key]!;
      while (true) {
        final ModelBar? active = region.active;
        if (active == null || active.deadlineLo == null) break;
        final int lo = active.deadlineLo!;
        final int hi = active.deadlineHi!;
        if (hi > target) break;
        _end(active, FluentBarDismissReason.timeout);
        _dequeue(region, lo, hi + settings.chunkMs);
      }
    }
    now = target;
  }

  void apply(FuzzOp op) {
    switch (op) {
      case ShowOp():
        show(op);
      case MoveOp():
        move(op);
      case UpdateOp():
        break;
      case CloseOp():
        close(op.slot);
      case ForceQueuedOp():
        forceQueued(op.slot);
      case PriorityOp():
        changePriority(op.slot, op.priority);
      case CloseTagOp():
        closeTag(op.tag);
      case ClearQueueOp():
        clearQueue();
      case CloseAllOp():
        closeAll();
      case HoldOp():
        hold(op.slot);
      case ReleaseOp():
        release();
      case AdvanceOp():
        advance(op.ms);
      case CompleteOp():
        finishProgress(op.slot);
      case FailOp():
        finishProgress(op.slot);
    }
  }
}
