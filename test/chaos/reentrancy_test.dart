import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

Future<void> _drain(WidgetTester tester, FluentHarness harness, {int rounds = 8}) async {
  for (int i = 0; i < rounds; i++) {
    await harness.advance(tester, const Duration(seconds: 2));
    await harness.settle(tester);
    await ensureHealthy(tester, harness);
  }
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  testWidgets('a bar shown from onDismiss is shown after the one that ended, in a chain', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBarItem<void> link(int index) =>
        FluentBar.info<void>('link $index', id: 'link-$index').withDuration(const Duration(seconds: 1)).onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) {
          if (index < 5) link(index + 1).show();
        });

    link(0).show();
    await harness.settle(tester);
    await _drain(tester, harness);

    for (int i = 0; i <= 5; i++) {
      expect(harness.events.where((FluentBarAnalyticsEvent e) => e == FluentBarAnalyticsEvent.dismissed).length, 6);
    }
    await finish(tester, harness);
  });

  testWidgets('a bar shown from its own onDismiss with the same id ends once each time', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    int shown = 0;
    FluentBarItem<void> again() => FluentBar.info<void>('again', id: 'again').withDuration(const Duration(seconds: 1)).onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) {
      if (++shown < 4) again().show();
    });

    again().show();
    await harness.settle(tester);
    await _drain(tester, harness);

    expect(shown, 4);
    await finish(tester, harness);
  });

  testWidgets('closeAll from onDismiss, from onShow and from onTap leaves nothing behind', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('closer', id: 'closer').onShow((FluentBarItem<void> item) => FluentBar.closeAll()).show();
    FluentBar.info<void>('queued 1', id: 'q1').show();
    FluentBar.info<void>('queued 2', id: 'q2').atBottom().onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => FluentBar.closeAll()).show();
    await harness.settle(tester);
    await _drain(tester, harness, rounds: 3);

    await finish(tester, harness);
  });

  testWidgets('closeAll and closeAll without animation from an action are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>(
      'one',
      id: 'one',
    ).withDuration(const Duration(seconds: 30)).withAction('All', closeOnAction: false, onPressed: (FluentBarController<void> controller, void payload) => FluentBar.closeAll()).show();
    FluentBar.info<void>('two', id: 'two')
        .atBottom()
        .withDuration(const Duration(seconds: 30))
        .withAction('Clear', closeOnAction: false, onPressed: (FluentBarController<void> c, void p) => unawaited(FluentBar.closeAll(skipAnimation: true)))
        .show();
    FluentBar.info<void>('three', id: 'three').show();
    await harness.settle(tester);
    await tester.tap(find.text('All'));
    await harness.advance(tester, const Duration(seconds: 1));
    await ensureHealthy(tester, harness);
    FluentBar.info<void>('four', id: 'four')
        .atBottom()
        .withDuration(const Duration(seconds: 30))
        .withAction('Clear', closeOnAction: false, onPressed: (FluentBarController<void> c, void p) => unawaited(FluentBar.closeAll(skipAnimation: true)))
        .show();
    await harness.settle(tester);
    await tester.tap(find.text('Clear'));
    await harness.advance(tester, const Duration(seconds: 1));

    await finish(tester, harness);
  });

  testWidgets('updateConfig and patchConfig from onShow and from onDismiss are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    int toggles = 0;
    void toggle() {
      toggles++;
      FluentBar.updateConfig(quickConfig.copyWith(defaultDuration: Duration(seconds: 1 + toggles % 3)));
      FluentBar.patchConfig((FluentBarConfig c) => c.copyWith(defaultShowTimeoutBar: toggles.isEven));
    }

    for (int i = 0; i < 4; i++) {
      FluentBar.info<void>(
        'cfg $i',
        id: 'cfg-$i',
      ).withDuration(const Duration(seconds: 1)).onShow((FluentBarItem<void> item) => toggle()).onDismiss((FluentBarItem<void> item, FluentBarMetrics metrics) => toggle()).show();
    }
    await harness.settle(tester);
    await _drain(tester, harness);

    expect(toggles, greaterThanOrEqualTo(8));
    FluentBar.updateConfig(quickConfig);
    await finish(tester, harness);
  });

  testWidgets('patchConfig inside patchConfig and updateConfig inside patchConfig are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    FluentBar.info<void>('shown', id: 'shown').withDuration(const Duration(seconds: 30)).show();
    await harness.settle(tester);
    FluentBar.patchConfig((FluentBarConfig outer) {
      FluentBar.patchConfig((FluentBarConfig inner) => inner.copyWith(defaultShowIcon: false));
      FluentBar.updateConfig(outer.copyWith(defaultDuration: const Duration(seconds: 9)));
      return outer.copyWith(defaultShowCloseButton: true);
    });
    await harness.advance(tester, const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    FluentBar.updateConfig(quickConfig);
    await finish(tester, harness);
  });

  testWidgets('a bar shown from an error handler while the library reports is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    int depth = 0;
    void handler(FluentBarException error, StackTrace stackTrace) {
      if (++depth > 4) return;
      FluentBar.info<void>('from handler $depth', id: 'handler-$depth').onShow((FluentBarItem<void> item) => boom('onShow')).withDuration(const Duration(seconds: 1)).show();
    }

    FluentBar.addErrorHandler(handler);
    addTearDown(() => FluentBar.removeErrorHandler(handler));

    FluentBar.info<void>('start', id: 'start').onShow((FluentBarItem<void> item) => boom('onShow')).withDuration(const Duration(seconds: 1)).show();
    await harness.settle(tester);
    await _drain(tester, harness);

    expect(depth, greaterThanOrEqualTo(2));
    FluentBar.removeErrorHandler(handler);
    await finish(tester, harness);
  });

  testWidgets('closing bars from an analytics listener is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    void listener(FluentBarAnalyticsPayload payload) {
      if (payload.event == FluentBarAnalyticsEvent.shown || payload.event == FluentBarAnalyticsEvent.dismissed) {
        FluentBar.close('listen-${(payload.item.id ?? '').length}');
        FluentBar.closeTag('t');
      }
    }

    FluentBar.addAnalyticsListener(listener);
    addTearDown(() => FluentBar.removeAnalyticsListener(listener));

    for (int i = 0; i < 4; i++) {
      FluentBar.info<void>('l$i', id: 'listen-$i').withTag('t').withDuration(const Duration(seconds: 1)).show();
    }
    await harness.settle(tester);
    await _drain(tester, harness);

    FluentBar.removeAnalyticsListener(listener);
    await finish(tester, harness);
  });

  testWidgets('showing and forcing bars from an analytics listener is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    int depth = 0;
    void listener(FluentBarAnalyticsPayload payload) {
      if (payload.event != FluentBarAnalyticsEvent.dismissed || ++depth > 5) return;
      FluentBar.info<void>('echo $depth', id: 'echo-$depth').withDuration(const Duration(seconds: 1)).show();
      FluentBar.warning<void>('forced $depth', id: 'forced-$depth').withDuration(const Duration(seconds: 1)).atBottom().force();
    }

    FluentBar.addAnalyticsListener(listener);
    addTearDown(() => FluentBar.removeAnalyticsListener(listener));

    FluentBar.info<void>('start', id: 'start').withDuration(const Duration(seconds: 1)).show();
    await harness.settle(tester);
    await _drain(tester, harness);

    FluentBar.removeAnalyticsListener(listener);
    await finish(tester, harness);
  });

  testWidgets('a bar that closes itself, its neighbours and updates itself from onShow is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    final FluentBarEntry<void> self = entryOf(
      FluentBar.info<void>('self', id: 'self').withDuration(const Duration(seconds: 30)).onShow((FluentBarItem<void> item) {
        FluentBar.find('self')?.controller.updateContent(message: 'updated from onShow');
        FluentBar.close('self');
        FluentBar.close('self');
        FluentBar.close('neighbour');
        FluentBar.find('neighbour')?.update(message: 'no');
      }).show(),
    );
    FluentBar.info<void>('neighbour', id: 'neighbour').withDuration(const Duration(seconds: 30)).show();
    await harness.settle(tester);
    await _drain(tester, harness, rounds: 2);

    expect(harness.dismissalsOf(self), hasLength(1));
    await finish(tester, harness);
  });

  testWidgets('a bar closed from its own builder is survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    int builds = 0;
    FluentBar.info<void>('builder', id: 'builder').withDuration(const Duration(seconds: 30)).withContent((BuildContext context, FluentBarEntry<void> entry) {
      if (++builds == 2) entry.close();
      return Text(entry.item.message);
    }).show();
    await harness.settle(tester);
    FluentBar.find('builder')?.controller.updateContent(message: 'again');
    await harness.advance(tester, const Duration(seconds: 1));
    await _drain(tester, harness, rounds: 2);

    await finish(tester, harness);
  });

  testWidgets('bars shown and closed from a builder while it builds are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    bool fired = false;
    FluentBar.info<void>('builder', id: 'builder').withDuration(const Duration(seconds: 30)).withContent((BuildContext context, FluentBarEntry<void> entry) {
      if (!fired) {
        fired = true;
        FluentBar.info<void>('from builder', id: 'from-builder').atBottom().show();
        FluentBar.closeAll();
      }
      return Text(entry.item.message);
    }).show();
    await harness.settle(tester);
    await _drain(tester, harness, rounds: 3);

    await finish(tester, harness);
  });

  testWidgets('a theme and a type that show and close bars from their getters are survived', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig);

    int calls = 0;
    final FluentBarTheme theme = FluentBarTheme.material.copyWith(
      padding: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) {
        if (++calls == 3) {
          FluentBar.info<void>('from theme', id: 'from-theme').show();
          FluentBar.closeAll();
        }
        return const EdgeInsets.all(12);
      },
    );
    FluentBar.info<void>('themed', id: 'themed').withTheme(theme).withDuration(const Duration(seconds: 30)).show();
    await harness.settle(tester);
    await _drain(tester, harness, rounds: 3);

    await finish(tester, harness);
  });

  testWidgets('a queue strategy that shows and closes bars while it sorts is survived', (WidgetTester tester) async {
    await harness.boot(
      tester,
      config: FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, queueStrategy: _ReentrantStrategy()),
    );

    for (int i = 0; i < 6; i++) {
      FluentBar.info<void>('q $i', id: 'q-$i').withDuration(const Duration(seconds: 1)).show();
    }
    await harness.settle(tester);
    await _drain(tester, harness);

    await finish(tester, harness);
  });
}

class _ReentrantStrategy extends FluentBarQueueStrategy {
  _ReentrantStrategy();

  final FluentBarQueueStrategy _inner = const FluentBarSmartQueueStrategy();
  int _calls = 0;

  @override
  FluentBarQueueOperationResult onEnqueue({required List<FluentBarEntry<dynamic>> queue, required FluentBarEntry<dynamic> incoming, required FluentBarConfig config}) {
    if (++_calls == 3) {
      FluentBar.clearQueue();
      FluentBar.info<void>('reentrant', id: 'reentrant').show();
    }
    return _inner.onEnqueue(queue: queue, incoming: incoming, config: config);
  }

  @override
  (FluentBarEntry<dynamic>?, List<FluentBarEntry<dynamic>>) onDequeue({required List<FluentBarEntry<dynamic>> queue, required FluentBarConfig config}) {
    if (++_calls == 6) FluentBar.closeAll();
    return _inner.onDequeue(queue: queue, config: config);
  }
}
