import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

class _TrackedTimer implements Timer {
  _TrackedTimer(this.inner, this.periodic, this.origin);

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

class _Timers {
  final List<_TrackedTimer> all = <_TrackedTimer>[];

  List<_TrackedTimer> get active => all.where((_TrackedTimer t) => t.isActive).toList();

  List<_TrackedTimer> get activePeriodic => active.where((_TrackedTimer t) => t.periodic).toList();

  String describe(List<_TrackedTimer> timers) => timers.map((_TrackedTimer t) => '${t.periodic ? 'periodic' : 'once'} from ${t.origin}').join('; ');

  String _origin() {
    final Iterable<String> frames = StackTrace.current.toString().split('\n').where((String l) => l.contains('fluent_bar/src') || l.contains('fluent_bar\\src'));
    return frames.isEmpty ? 'unknown' : frames.first.trim();
  }

  Future<void> run(Future<void> Function() body) => runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      createTimer: (Zone self, ZoneDelegate parent, Zone zone, Duration duration, void Function() f) {
        final Timer inner = parent.createTimer(zone, duration, f);
        final _TrackedTimer tracked = _TrackedTimer(inner, false, _origin());
        all.add(tracked);
        return tracked;
      },
      createPeriodicTimer: (Zone self, ZoneDelegate parent, Zone zone, Duration period, void Function(Timer) f) {
        final Timer inner = parent.createPeriodicTimer(zone, period, f);
        final _TrackedTimer tracked = _TrackedTimer(inner, true, _origin());
        all.add(tracked);
        return tracked;
      },
    ),
  );
}

class _Rebuilds {
  int total = 0;
  final Map<String, int> texts = <String, int>{};

  void start() {
    debugOnRebuildDirtyWidget = (Element element, bool builtOnce) {
      if (!builtOnce) return;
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
  }

  void stop() => debugOnRebuildDirtyWidget = null;

  void reset() {
    total = 0;
    texts.clear();
  }
}

FluentBarItem<void> _bar(String id, {String? message}) => FluentBar.info<void>(message ?? id, id: id).persistent();

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G12: nothing runs when nobody needs it', () {
    group('timers', () {
      testWidgets('a persistent bar without listeners runs no timer and schedules no frame', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          _bar('x').show();
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 30));

          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          expect(tester.binding.hasScheduledFrame, isFalse);
          expect(tester.hasRunningAnimations, isFalse);
          checkInvariants(tester, harness);
          await harness.cleanup(tester);
        });
      });

      testWidgets('a bar with a duration, without a timeout bar and without listeners, has no periodic timer', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 20)).withoutTimeoutBar().show();
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 5));

          expect(timers.activePeriodic, isEmpty, reason: timers.describe(timers.activePeriodic));
          expect(tester.hasRunningAnimations, isFalse);
          checkInvariants(tester, harness);
          await harness.cleanup(tester);
        });
      });

      testWidgets('a bar with a duration and without a timeout bar still ends on time', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 3)).withoutTimeoutBar().show();
          await harness.settle(tester);

          expect(timers.active, isNotEmpty, reason: 'a running countdown must be seen as a timer');
          await tester.pump(const Duration(seconds: 4));
          await tester.pump(const Duration(seconds: 1));
          checkInvariants(tester, harness);

          expect(findBar('x'), findsNothing);
          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          await harness.cleanup(tester);
        });
      });

      testWidgets('a listener on the countdown starts the ticking and its removal stops it', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          final FluentBarEntry<void> entry = FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 60)).withoutTimeoutBar().show()!;
          await harness.settle(tester);
          final int before = timers.activePeriodic.length;

          void listener() {}
          entry.controller.remainingProgressNotifier.addListener(listener);
          await tester.pump(const Duration(seconds: 1));
          expect(timers.activePeriodic.length, greaterThan(before), reason: 'a listener needs ticks');

          entry.controller.remainingProgressNotifier.removeListener(listener);
          await tester.pump(const Duration(seconds: 1));
          expect(timers.activePeriodic.length, before, reason: timers.describe(timers.activePeriodic));
          checkInvariants(tester, harness);
          await harness.cleanup(tester);
        });
      });

      testWidgets('a visible timeout bar needs ticks and a closed bar needs none', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          final FluentBarEntry<void> entry = FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 60)).withTimeoutBar().show()!;
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(tester.hasRunningAnimations || timers.active.isNotEmpty, isTrue);

          entry.close();
          await tester.pump(const Duration(seconds: 2));
          await tester.pump(const Duration(seconds: 2));
          checkInvariants(tester, harness);

          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          expect(tester.binding.hasScheduledFrame, isFalse);
          await harness.cleanup(tester);
        });
      });

      testWidgets('a paused bar has no running timer', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          final FluentBarEntry<void> entry = FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 60)).withTimeoutBar().show()!;
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 1));

          entry.pause();
          await tester.pump(const Duration(seconds: 1));

          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          expect(tester.hasRunningAnimations, isFalse);

          entry.resume();
          await tester.pump(const Duration(seconds: 1));
          expect(timers.active.isNotEmpty || tester.hasRunningAnimations, isTrue);
          checkInvariants(tester, harness);
          await harness.cleanup(tester);
        });
      });

      testWidgets('waiting bars hold no timers of their own', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          FluentBar.info<void>('front', id: 'front').withDuration(const Duration(seconds: 60)).show();
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 1));
          final int alone = timers.active.length;
          expect(alone, greaterThan(0), reason: 'a running countdown must be seen as a timer');

          for (int i = 0; i < 15; i++) {
            FluentBar.info<void>('w$i', id: 'w$i').withDuration(const Duration(seconds: 60)).withTimeoutBar().show();
          }
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 1));
          checkInvariants(tester, harness);

          expect(timers.active.length, alone, reason: timers.describe(timers.active));
          expect(tester.hasRunningAnimations, isFalse);
          await harness.cleanup(tester);
        });
      });

      testWidgets('an idle app with no bars has no timers and no scheduled frame', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          await tester.pump(const Duration(seconds: 30));

          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          expect(tester.binding.hasScheduledFrame, isFalse);
          await harness.cleanup(tester);
        });
      });

      testWidgets('after bars were shown and closed nothing keeps running', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          for (int i = 0; i < 10; i++) {
            FluentBar.info<void>('t$i', id: 't$i').withDuration(const Duration(seconds: 2)).withTimeoutBar().show();
            FluentBar.info<void>('b$i', id: 'b$i').withDuration(const Duration(seconds: 2)).atBottom().show();
          }
          await harness.settle(tester);
          unawaited(FluentBar.closeAll());
          for (int i = 0; i < 6; i++) {
            await tester.pump(const Duration(seconds: 1));
            checkInvariants(tester, harness);
          }

          expect(FluentBar.activeItems, isEmpty);
          expect(FluentBar.allQueueLength, 0);
          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          expect(tester.binding.hasScheduledFrame, isFalse);
          expect(tester.hasRunningAnimations, isFalse);
          await harness.cleanup(tester);
        });
      });

      testWidgets('a bar that timed out leaves no timer behind', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          FluentBar.info<void>('x', id: 'x').withDuration(const Duration(seconds: 1)).show();
          await harness.settle(tester);

          for (int i = 0; i < 5; i++) {
            await tester.pump(const Duration(seconds: 1));
          }
          checkInvariants(tester, harness);

          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          expect(tester.binding.hasScheduledFrame, isFalse);
          await harness.cleanup(tester);
        });
      });

      testWidgets('after cleanup nothing is scheduled', (WidgetTester tester) async {
        final _Timers timers = _Timers();
        await timers.run(() async {
          await harness.boot(tester);
          for (int i = 0; i < 5; i++) {
            FluentBar.info<void>('x$i', id: 'x$i').withDuration(const Duration(seconds: 30)).withTimeoutBar().show();
          }
          await harness.settle(tester);
          await harness.cleanup(tester);

          expect(timers.active, isEmpty, reason: timers.describe(timers.active));
          expect(tester.binding.hasScheduledFrame, isFalse);
        });
      });
    });

    group('released controllers', () {
      testWidgets('the controller of a closed bar is released', (WidgetTester tester) async {
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('x').show()!;
        await harness.settle(tester);

        entry.close();
        await harness.advance(tester, const Duration(seconds: 1));
        await harness.advance(tester, const Duration(seconds: 1));

        int calls = 0;
        expect(() => entry.controller.stateNotifier.addListener(() => calls++), returnsNormally);
        entry.controller.updateContent(message: 'late');
        await harness.advance(tester, const Duration(milliseconds: 100));
        expect(calls, 0);
        await harness.cleanup(tester);
      });

      testWidgets('the controller of a bar that left the queue is released', (WidgetTester tester) async {
        await harness.boot(tester);
        _bar('front').show();
        final FluentBarEntry<void> waiting = _bar('waiting').show()!;
        await harness.settle(tester);

        FluentBar.clearQueue();
        await harness.advance(tester, const Duration(seconds: 1));

        int calls = 0;
        expect(() => waiting.controller.stateNotifier.addListener(() => calls++), returnsNormally);
        waiting.controller.updateContent(message: 'late');
        await harness.advance(tester, const Duration(milliseconds: 100));
        expect(calls, 0);
        await harness.cleanup(tester);
      });

      testWidgets('a long run of shown and closed bars leaves nothing to dispose', (WidgetTester tester) async {
        await harness.boot(tester);

        for (int i = 0; i < 25; i++) {
          final FluentBarEntry<void> entry = FluentBar.info<void>('m$i', id: 'm$i').withDuration(const Duration(seconds: 1)).show()!;
          await harness.settle(tester);
          if (i.isEven) {
            entry.close();
          } else {
            await tester.pump(const Duration(seconds: 2));
          }
          await harness.advance(tester, const Duration(seconds: 1));
          await harness.advance(tester, const Duration(seconds: 1));
          checkInvariants(tester, harness);
        }

        expect(FluentBar.activeItems, isEmpty);
        await harness.cleanup(tester);
      });
    });

    group('rebuilds', () {
      testWidgets('an update with equal content does not rebuild the content builder', (WidgetTester tester) async {
        await harness.boot(tester);
        int builds = 0;
        final FluentBarEntry<void> entry = FluentBar.info<void>('same', id: 'x', title: 'Title').persistent().withContent((BuildContext context, FluentBarEntry<void> e) {
          builds++;
          return Text(e.item.message);
        }).show()!;
        await harness.settle(tester);
        final int before = builds;

        entry.update(message: 'same', title: 'Title');
        entry.update(message: 'same');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        checkInvariants(tester, harness);

        expect(builds, before);
        await harness.cleanup(tester);
      });

      testWidgets('a repeated show with equal content does not rebuild the content builder', (WidgetTester tester) async {
        await harness.boot(tester);
        int builds = 0;
        Widget content(BuildContext context, FluentBarEntry<void> e) {
          builds++;
          return Text(e.item.message);
        }

        FluentBarItem<void> item() => FluentBar.info<void>('same', id: 'x').persistent().withContent(content);
        item().show();
        await harness.settle(tester);
        final int before = builds;

        item().show();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        checkInvariants(tester, harness);

        expect(builds, before);
        await harness.cleanup(tester);
      });

      testWidgets('a changed message rebuilds the content builder', (WidgetTester tester) async {
        await harness.boot(tester);
        int builds = 0;
        final FluentBarEntry<void> entry = FluentBar.info<void>('one', id: 'x').persistent().withContent((BuildContext context, FluentBarEntry<void> e) {
          builds++;
          return Text(e.item.message);
        }).show()!;
        await harness.settle(tester);
        final int before = builds;

        entry.update(message: 'two');
        await tester.pump();

        expect(builds, greaterThan(before));
        expect(find.text('two'), findsOneWidget);
        await harness.cleanup(tester);
      });

      testWidgets('an update with equal content rebuilds nothing in the default widget', (WidgetTester tester) async {
        final _Rebuilds rebuilds = _Rebuilds();
        await harness.boot(tester);
        final FluentBarEntry<void> entry = FluentBar.info<void>('same', id: 'x', title: 'Title').persistent().show()!;
        await harness.settle(tester);
        await tester.pump(const Duration(seconds: 1));

        rebuilds.start();
        addTearDown(rebuilds.stop);
        entry.update(message: 'same', title: 'Title');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        rebuilds.stop();

        expect(rebuilds.total, 0, reason: 'rebuilt: ${rebuilds.texts}');
        await harness.cleanup(tester);
      });

      testWidgets('a repeated show with equal content rebuilds nothing in the default widget', (WidgetTester tester) async {
        final _Rebuilds rebuilds = _Rebuilds();
        await harness.boot(tester);
        _bar('x', message: 'same').show();
        await harness.settle(tester);
        await tester.pump(const Duration(seconds: 1));

        rebuilds.start();
        addTearDown(rebuilds.stop);
        _bar('x', message: 'same').show();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        rebuilds.stop();

        expect(rebuilds.total, 0, reason: 'rebuilt: ${rebuilds.texts}');
        await harness.cleanup(tester);
      });

      testWidgets('a progress tick does not rebuild the texts of the bar', (WidgetTester tester) async {
        final _Rebuilds rebuilds = _Rebuilds();
        await harness.boot(tester);
        final FluentBarEntry<void> entry = _bar('x', message: 'Uploading').withLinearProgress(value: 0.1, showText: true, textEffect: FluentBarProgressTextEffect.none).show()!;
        await harness.settle(tester);
        await tester.pump(const Duration(seconds: 1));

        rebuilds.start();
        addTearDown(rebuilds.stop);
        for (int i = 2; i <= 6; i++) {
          entry.updateValue(i / 10);
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pump(const Duration(seconds: 1));
        rebuilds.stop();

        expect(rebuilds.texts['Uploading'] ?? 0, 0, reason: 'rebuilt: ${rebuilds.texts}');
        expect(find.text('60%'), findsOneWidget);
        await harness.cleanup(tester);
      });

      testWidgets('a progress tick does not rebuild the content builder', (WidgetTester tester) async {
        await harness.boot(tester);
        int builds = 0;
        final FluentBarEntry<void> entry = _bar('x', message: 'Uploading').withLinearProgress(value: 0.1).withContent((BuildContext context, FluentBarEntry<void> e) {
          builds++;
          return Text(e.item.message);
        }).show()!;
        await harness.settle(tester);
        final int before = builds;

        for (int i = 2; i <= 6; i++) {
          entry.updateValue(i / 10);
          await tester.pump(const Duration(milliseconds: 50));
        }

        expect(builds, before);
        await harness.cleanup(tester);
      });

      group('equal config', () {
        testWidgets('updateConfig with an equal config rebuilds nothing', (WidgetTester tester) async {
          final _Rebuilds rebuilds = _Rebuilds();
          await harness.boot(tester);
          int builds = 0;
          FluentBar.info<void>('same', id: 'x').persistent().withContent((BuildContext context, FluentBarEntry<void> e) {
            builds++;
            return Text(e.item.message);
          }).show();
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 1));
          final int before = builds;

          rebuilds.start();
          addTearDown(rebuilds.stop);
          FluentBar.updateConfig(FluentBar.currentConfig.copyWith());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          rebuilds.stop();

          expect(builds, before);
          expect(rebuilds.total, 0, reason: 'rebuilt: ${rebuilds.texts}');
          await harness.cleanup(tester);
        });

        testWidgets('patchConfig returning an equal config rebuilds nothing', (WidgetTester tester) async {
          final _Rebuilds rebuilds = _Rebuilds();
          await harness.boot(tester);
          int builds = 0;
          FluentBar.info<void>('same', id: 'x').persistent().withContent((BuildContext context, FluentBarEntry<void> e) {
            builds++;
            return Text(e.item.message);
          }).show();
          await harness.settle(tester);
          await tester.pump(const Duration(seconds: 1));
          final int before = builds;

          rebuilds.start();
          addTearDown(rebuilds.stop);
          FluentBar.patchConfig((FluentBarConfig c) => c.copyWith());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          rebuilds.stop();

          expect(builds, before);
          expect(rebuilds.total, 0, reason: 'rebuilt: ${rebuilds.texts}');
          await harness.cleanup(tester);
        });
      });

      testWidgets('a changed config is applied to the bar on screen', (WidgetTester tester) async {
        await harness.boot(tester);
        FluentBar.info<void>('same', id: 'x').persistent().show();
        await harness.settle(tester);
        expect(find.byType(Icon), findsWidgets);

        FluentBar.patchConfig((FluentBarConfig c) => c.copyWith(defaultShowIcons: false));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));

        expect(find.byType(Icon), findsNothing);
        await harness.cleanup(tester);
      });

      testWidgets('a bar updated every frame does not rebuild the bar of the other region', (WidgetTester tester) async {
        final _Rebuilds rebuilds = _Rebuilds();
        await harness.boot(tester);
        _bar('top', message: 'Top bar').show();
        final FluentBarEntry<void> bottom = _bar('bottom', message: 'Bottom bar').atBottom().show()!;
        await harness.settle(tester);
        await tester.pump(const Duration(seconds: 1));

        rebuilds.start();
        addTearDown(rebuilds.stop);
        for (int i = 0; i < 10; i++) {
          bottom.update(message: 'Bottom $i');
          await tester.pump(const Duration(milliseconds: 16));
        }
        rebuilds.stop();

        expect(rebuilds.texts['Top bar'] ?? 0, 0, reason: 'rebuilt: ${rebuilds.texts}');
        await harness.cleanup(tester);
      });
    });
  });
}
