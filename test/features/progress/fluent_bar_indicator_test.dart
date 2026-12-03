import 'dart:math' as math;

import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {TextDirection textDirection = TextDirection.ltr}) => tester.pumpWidget(
    Directionality(
      textDirection: textDirection,
      child: Center(child: SizedBox(width: 100, height: 40, child: child)),
    ),
  );

  FluentBarIndicator ring(double? value) => FluentBarRingIndicator(value: value, color: const Color(0xFF00FF00), trackColor: const Color(0xFF0000FF), strokeWidth: 4);
  FluentBarIndicator line(double? value) => FluentBarLineIndicator(value: value, color: const Color(0xFF00FF00), trackColor: const Color(0xFF0000FF), minHeight: 4);

  for (final (String name, FluentBarIndicator Function(double? value) make) in <(String, FluentBarIndicator Function(double? value))>[('ring', ring), ('line', line)]) {
    testWidgets('a $name moves only while its value is not known', (WidgetTester tester) async {
      await pump(tester, make(null));
      expect(tester.binding.hasScheduledFrame, isTrue);

      await pump(tester, make(0.5));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);

      await pump(tester, make(null));
      expect(tester.binding.hasScheduledFrame, isTrue);
    });

    testWidgets('a $name tells a screen reader the percent', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      String value() => tester.getSemantics(find.byType(make(0).runtimeType)).value.replaceAll('%', '');

      await pump(tester, make(0.4));
      expect(value(), '40');
      await pump(tester, make(0.75));
      expect(value(), '75');
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('a $name has the role of a progress where Flutter knows its bounds', (WidgetTester tester) async {
      bool hasBounds = true;
      try {
        // ignore: avoid_dynamic_calls
        (SemanticsConfiguration() as dynamic).minValue;
      } on NoSuchMethodError {
        hasBounds = false;
      }
      final SemanticsHandle handle = tester.ensureSemantics();
      SemanticsRole role() => tester.getSemantics(find.byType(make(0).runtimeType)).getSemanticsData().role;

      await pump(tester, make(0.4));
      expect(role(), hasBounds ? SemanticsRole.progressBar : SemanticsRole.none);
      await pump(tester, make(null));
      expect(role(), hasBounds ? SemanticsRole.loadingSpinner : SemanticsRole.none);
      handle.dispose();
    });

    testWidgets('a $name survives values outside the range and no value', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      for (final double? value in <double?>[-1, 2, null]) {
        await pump(tester, make(value));
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull, reason: '$value');
      }
      handle.dispose();
    });
  }

  for (final TextDirection direction in TextDirection.values) {
    testWidgets('a line fills from the start in ${direction.name}', (WidgetTester tester) async {
      await pump(tester, line(0.25), textDirection: direction);
      final double left = direction == TextDirection.ltr ? 0 : 75;
      expect(
        find.descendant(of: find.byType(FluentBarLineIndicator), matching: find.byType(CustomPaint)),
        paints
          ..rect(rect: const Rect.fromLTWH(0, 0, 100, 40), color: const Color(0xFF0000FF))
          ..rect(rect: Rect.fromLTWH(left, 0, 25, 40), color: const Color(0xFF00FF00)),
      );
    });
  }

  CustomPainter painter(WidgetTester tester, Type indicator) => tester.widget<CustomPaint>(find.descendant(of: find.byType(indicator), matching: find.byType(CustomPaint))).painter!;

  testWidgets('a ring needs no text direction around it, as the ring of Material did not', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Center(
        child: SizedBox(width: 24, height: 24, child: FluentBarRingIndicator(value: 0.5, strokeWidth: 4, color: Color(0xFF0000FF))),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('a ring with a value starts at the top, one without a value turns', (WidgetTester tester) async {
    (double, double) arc() {
      final dynamic ring = painter(tester, FluentBarRingIndicator);
      // ignore: avoid_dynamic_calls
      return (ring.start as double, ring.sweep as double);
    }

    await pump(tester, ring(0.25));
    expect(arc().$1, closeTo(-math.pi / 2, 0.001));
    expect(arc().$2, closeTo(math.pi / 2, 0.01));

    await pump(tester, ring(null));
    await tester.pump(const Duration(milliseconds: 300));
    final (double, double) early = arc();
    await tester.pump(const Duration(milliseconds: 300));
    expect(arc().$1, greaterThan(early.$1 + 0.1));
    expect(arc().$2, isNot(closeTo(early.$2, 0.01)));
  });

  group('is painted again only for a change', () {
    const Color green = Color(0xFF00FF00);
    const Color red = Color(0xFFFF0000);

    Future<CustomPainter> paintedBy(WidgetTester tester, FluentBarIndicator indicator, {TextDirection textDirection = TextDirection.ltr}) async {
      await pump(tester, indicator, textDirection: textDirection);
      return painter(tester, indicator.runtimeType);
    }

    testWidgets('a ring', (WidgetTester tester) async {
      FluentBarIndicator make({double value = 0.5, Color color = green, Color? track, double width = 4}) => FluentBarRingIndicator(value: value, color: color, trackColor: track, strokeWidth: width);
      final CustomPainter base = await paintedBy(tester, make());
      expect((await paintedBy(tester, make())).shouldRepaint(base), isFalse);
      for (final FluentBarIndicator changed in <FluentBarIndicator>[make(value: 0.6), make(color: red), make(track: red), make(width: 5)]) {
        expect((await paintedBy(tester, changed)).shouldRepaint(base), isTrue);
      }
    });

    testWidgets('a line', (WidgetTester tester) async {
      FluentBarIndicator make({double value = 0.5, Color color = green, Color track = green, BorderRadius radius = BorderRadius.zero}) =>
          FluentBarLineIndicator(value: value, color: color, trackColor: track, minHeight: 4, borderRadius: radius);
      final CustomPainter base = await paintedBy(tester, make());
      expect((await paintedBy(tester, make())).shouldRepaint(base), isFalse);
      for (final FluentBarIndicator changed in <FluentBarIndicator>[make(value: 0.6), make(color: red), make(track: red), make(radius: BorderRadius.circular(2))]) {
        expect((await paintedBy(tester, changed)).shouldRepaint(base), isTrue);
      }
      expect((await paintedBy(tester, make(), textDirection: TextDirection.rtl)).shouldRepaint(base), isTrue);
    });
  });
}
