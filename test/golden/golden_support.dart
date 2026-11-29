import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const Size themeSize = Size(400, 200);
const Size narrowSize = Size(320, 480);
const Size tallSize = Size(400, 480);

Future<FluentBarEntry<T>> showGolden<T>(
  WidgetTester tester,
  FluentHarness harness,
  FluentBarItem<T> item, {
  Size size = themeSize,
  bool dark = false,
  TextDirection textDirection = TextDirection.ltr,
  double textScale = 1.0,
  FluentBarConfig config = quickConfig,
  Widget? home,
}) async {
  await harness.boot(
    tester,
    config: config,
    size: size,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    darkTheme: ThemeData.dark(useMaterial3: true),
    textDirection: textDirection,
    textScale: textScale,
    home: home,
  );
  final FluentBarEntry<T>? entry = (dark ? item.dark() : item.light()).show();
  expect(entry, isNotNull, reason: 'the bar is shown');
  await harness.settle(tester);
  return entry!;
}

Future<void> expectGolden(WidgetTester tester, String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

FluentBarItem<void> typed(FluentBarType type, String message, {String? title, String? id}) => FluentBar.custom<void>(type, message, title: title, id: id).persistent();
