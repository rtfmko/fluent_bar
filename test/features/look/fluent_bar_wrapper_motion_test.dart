import 'package:fluent_bar/src/internal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fluent_harness.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();
  const Duration entrance = Duration(milliseconds: 400);
  const Duration exit = Duration(milliseconds: 200);

  Future<FluentBarEntry<void>> showAt(WidgetTester tester, {FluentBarPosition position = FluentBarPosition.top, FluentBarEntranceAnimation animation = FluentBarEntranceAnimation.slide}) async {
    await harness.boot(
      tester,
      config: const FluentBarConfig(defaultTransitionDuration: entrance, defaultReverseTransitionDuration: exit, defaultTheme: FluentBarTheme.material),
    );
    final FluentBarEntry<void> entry = FluentBar.info<void>('Bar', id: 'bar').at(position).persistent().withEntrance(animation).show()!;
    await tester.pump();
    await tester.pump();
    return entry;
  }

  Rect text(WidgetTester tester) => tester.getRect(find.text('Bar'));

  double opacity(WidgetTester tester) => tester
      .widgetList<FadeTransition>(find.ancestor(of: find.text('Bar'), matching: find.byType(FadeTransition)))
      .map((FadeTransition fade) => fade.opacity.value)
      .fold(1.0, (double a, double b) => a * b);

  group('a slide comes from the side of its position', () {
    const Map<FluentBarPosition, Offset> sides = <FluentBarPosition, Offset>{
      FluentBarPosition.top: Offset(0, -1),
      FluentBarPosition.bottom: Offset(0, 1),
      FluentBarPosition.centerLeft: Offset(-1, 0),
      FluentBarPosition.centerRight: Offset(1, 0),
      FluentBarPosition.center: Offset.zero,
    };
    for (final FluentBarPosition position in FluentBarPosition.values) {
      testWidgets(position.name, (WidgetTester tester) async {
        final FluentBarEntry<void> entry = await showAt(tester, position: position);
        await tester.pump(const Duration(milliseconds: 60));
        final Offset early = text(tester).center;
        await tester.pump(const Duration(milliseconds: 60));
        final Offset later = text(tester).center;
        await tester.pump(entrance);
        final Offset rest = text(tester).center;

        final Offset side = sides[position]!;
        expect((early - rest).dx.sign, side.dx, reason: '$early -> $rest');
        expect((early - rest).dy.sign, side.dy, reason: '$early -> $rest');
        if (side != Offset.zero) expect((later - rest).distance, lessThan((early - rest).distance));

        entry.close();
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        final Offset leaving = text(tester).center;
        expect((leaving - rest).dx.sign, side.dx);
        expect((leaving - rest).dy.sign, side.dy);
        await tester.pump(exit);
        await tester.pump();
        expect(find.text('Bar'), findsNothing);
        await harness.cleanup(tester);
      });
    }
  });

  group('an entrance animation', () {
    Future<(Rect, double, Rect)> halfway(WidgetTester tester, FluentBarEntranceAnimation animation, {Duration at = const Duration(milliseconds: 60)}) async {
      await showAt(tester, animation: animation);
      await tester.pump(at);
      final Rect early = text(tester);
      final double fade = opacity(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(opacity(tester), 1, reason: 'at rest');
      return (early, fade, text(tester));
    }

    testWidgets('slide moves and fades', (WidgetTester tester) async {
      final (Rect early, double fade, Rect rest) = await halfway(tester, FluentBarEntranceAnimation.slide);
      expect(early.top, lessThan(rest.top));
      expect(early.size, rest.size);
      expect(fade, inExclusiveRange(0, 1));
      await harness.cleanup(tester);
    });

    testWidgets('fadeSlide moves a shorter way and fades', (WidgetTester tester) async {
      final (Rect slide, _, Rect slideRest) = await halfway(tester, FluentBarEntranceAnimation.slide, at: const Duration(milliseconds: 1));
      await harness.cleanup(tester);
      final (Rect early, double fade, Rect rest) = await halfway(tester, FluentBarEntranceAnimation.fadeSlide, at: const Duration(milliseconds: 1));
      expect(rest.top - early.top, closeTo((slideRest.top - slide.top) / 3, 1));
      expect(fade, lessThan(0.1));
      await harness.cleanup(tester);
    });

    testWidgets('fade stays in place', (WidgetTester tester) async {
      final (Rect early, double fade, Rect rest) = await halfway(tester, FluentBarEntranceAnimation.fade);
      expect(early, rest);
      expect(fade, inExclusiveRange(0, 0.5));
      await harness.cleanup(tester);
    });

    testWidgets('scale grows in place from half the size and fades', (WidgetTester tester) async {
      final (Rect early, double fade, Rect rest) = await halfway(tester, FluentBarEntranceAnimation.scale, at: const Duration(milliseconds: 1));
      expect(early.width / rest.width, closeTo(0.5, 0.02));
      expect(fade, lessThan(0.1));
      await harness.cleanup(tester);
    });

    for (final FluentBarEntranceAnimation animation in <FluentBarEntranceAnimation>[FluentBarEntranceAnimation.bouncingSlide, FluentBarEntranceAnimation.elastic]) {
      testWidgets('${animation.name} goes past its place and comes back', (WidgetTester tester) async {
        await showAt(tester, animation: animation);
        double lowest = double.negativeInfinity;
        final double start = text(tester).top;
        for (int i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (text(tester).top > lowest) lowest = text(tester).top;
        }
        await tester.pump(const Duration(seconds: 1));
        final double rest = text(tester).top;
        expect(start, lessThan(rest));
        expect(lowest, greaterThan(rest + 1));
        await harness.cleanup(tester);
      });
    }

    testWidgets('slide does not go past its place', (WidgetTester tester) async {
      await showAt(tester);
      double lowest = double.negativeInfinity;
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (text(tester).top > lowest) lowest = text(tester).top;
      }
      expect(lowest, text(tester).top);
      await harness.cleanup(tester);
    });

    testWidgets('flip3d turns the bar around its edge', (WidgetTester tester) async {
      final (Rect early, double fade, Rect rest) = await halfway(tester, FluentBarEntranceAnimation.flip3d, at: const Duration(milliseconds: 30));
      expect(early.height, lessThan(rest.height * 0.9));
      expect(fade, lessThan(1));
      await harness.cleanup(tester);
    });
  });

  group('the exit', () {
    testWidgets('takes the reverse duration, and a new one applies to a shown bar', (WidgetTester tester) async {
      Future<int> exitTime(FluentBarEntry<void> entry) async {
        entry.close();
        await tester.pump();
        await tester.pump();
        int ms = 0;
        while (find.text('Bar').evaluate().isNotEmpty && ms < 3000) {
          await tester.pump(const Duration(milliseconds: 10));
          ms += 10;
        }
        return ms;
      }

      final FluentBarEntry<void> plain = await showAt(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(await exitTime(plain), closeTo(200, 40));

      final FluentBarEntry<void> slow = await showAt(tester);
      await tester.pump(const Duration(seconds: 1));
      slow.patchAppearance((FluentBarAppearance<void> a) => a.copyWith(reverseTransitionDuration: const Duration(milliseconds: 900)));
      await tester.pump();
      expect(await exitTime(slow), closeTo(900, 40));
      await harness.cleanup(tester);
    });
  });

  group('the safe area', () {
    Future<double> topOf(WidgetTester tester, {required bool useSafeArea}) async {
      tester.view.padding = const FakeViewPadding(top: 120);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await harness.boot(tester);
      final FluentBarItem<void> item = FluentBar.info<void>('Bar', id: 'bar').persistent();
      (useSafeArea ? item : item.withoutSafeArea()).show();
      await harness.settle(tester);
      final double top = text(tester).top;
      await harness.cleanup(tester);
      return top;
    }

    testWidgets('keeps the bar below the notch by its height', (WidgetTester tester) async {
      final double safe = await topOf(tester, useSafeArea: true);
      final double edge = await topOf(tester, useSafeArea: false);
      expect(safe - edge, 120);
      expect(edge, lessThan(120));
    });
  });

  testWidgets('a removed bar does not listen to the accessibility settings any more', (WidgetTester tester) async {
    final FluentBarEntry<void> entry = await showAt(tester);
    await tester.pump(const Duration(seconds: 1));
    entry.close();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Bar'), findsNothing);

    tester.binding.handleAccessibilityFeaturesChanged();
    await tester.pump();
    expect(tester.takeException(), isNull);
    await harness.cleanup(tester);
  });
}
