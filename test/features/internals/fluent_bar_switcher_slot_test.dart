import 'package:fluent_bar/src/internal/fluent_bar_switcher_slot.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const Key slotKey = ValueKey<String>('slot');
  const Key childKey = ValueKey<String>('child');

  Future<void> pump(WidgetTester tester, {required bool isLeaving, TextDirection textDirection = TextDirection.ltr}) => tester.pumpWidget(
    Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(100),
        child: Row(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            FluentBarSwitcherSlot(
              key: slotKey,
              isLeaving: isLeaving,
              textDirection: textDirection,
              child: const SizedBox(key: childKey, width: 60, height: 20),
            ),
          ],
        ),
      ),
    ),
  );

  for (final (TextDirection direction, double left) in <(TextDirection, double)>[(TextDirection.ltr, 100), (TextDirection.rtl, 40)]) {
    testWidgets('a leaving child gives its room away and stays at the start edge in ${direction.name}', (WidgetTester tester) async {
      await pump(tester, isLeaving: false, textDirection: direction);
      expect(tester.getRect(find.byKey(slotKey)), const Rect.fromLTWH(100, 100, 60, 20));

      await pump(tester, isLeaving: true, textDirection: direction);
      expect(tester.getSize(find.byKey(slotKey)), Size.zero);
      expect(tester.getRect(find.byKey(childKey)), Rect.fromLTWH(left, 90, 60, 20));
    });
  }

  testWidgets('a leaving child moves to the other edge when the text direction changes', (WidgetTester tester) async {
    await pump(tester, isLeaving: false);
    await pump(tester, isLeaving: true);
    await pump(tester, isLeaving: true, textDirection: TextDirection.rtl);
    expect(tester.getTopLeft(find.byKey(childKey)).dx, 40);
  });

  testWidgets('a leaving child asks for no room', (WidgetTester tester) async {
    await pump(tester, isLeaving: false);
    final RenderBox box = tester.renderObject<RenderBox>(find.byKey(slotKey));
    List<double> intrinsics() => <double>[
      box.getMinIntrinsicWidth(double.infinity),
      box.getMaxIntrinsicWidth(double.infinity),
      box.getMinIntrinsicHeight(double.infinity),
      box.getMaxIntrinsicHeight(double.infinity),
    ];
    expect(intrinsics(), <double>[60, 60, 20, 20]);
    await pump(tester, isLeaving: true);
    expect(intrinsics(), <double>[0, 0, 0, 0]);
  });
}
