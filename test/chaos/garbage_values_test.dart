import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chaos_support.dart';

const Size _screen = Size(320, 480);

final Map<String, String> _texts = <String, String>{
  'an empty message': '',
  'a space': ' ',
  'a message of 100000 characters': 'x' * 100000,
  'a message of 100000 words': 'word ' * 20000,
  'a message of 1000 line breaks': '\n' * 1000,
  'a message of lines': List<String>.generate(300, (int i) => 'line $i').join('\n'),
  'mixed right to left and left to right text': 'abc שלום مرحبا def ${String.fromCharCode(0x202E)} reversed ${String.fromCharCode(0x202C)} 123',
  'emoji': '\u{1F600}\u{1F468}‍\u{1F469}‍\u{1F467}‍\u{1F466}\u{1F3F4}‍☠️' * 200,
  'zero width characters': '​‌‍⁠﻿' * 500,
  'a NUL character': 'a\u0000b\u0000',
  'unpaired surrogates': '𐀀\uD800x\uDC00',
  'combining marks': 'a${'̀' * 3000}',
  'tabs and carriage returns': '\t\r\n\r\t' * 100,
};

class _DraftCase {
  const _DraftCase(this.name, this.build);

  final String name;
  final FluentBarItem<void> Function() build;
}

class _CallCase {
  const _CallCase(this.name, this.call);

  final String name;
  final void Function(FluentBarEntry<void> entry) call;
}

FluentBarTheme _theme({
  int Function(BuildContext, FluentBarType, FluentBarThemeMode?)? maxMessageLines,
  int Function(BuildContext, FluentBarType, FluentBarThemeMode?)? maxTitleLines,
  double Function(BuildContext, FluentBarType, FluentBarThemeMode?)? iconSize,
  double Function(BuildContext, FluentBarType, FluentBarThemeMode?)? spacing,
  TextOverflow Function(BuildContext, FluentBarType, FluentBarThemeMode?)? messageOverflow,
  BoxConstraints Function(BuildContext, FluentBarType, FluentBarThemeMode?)? constraints,
  EdgeInsets Function(BuildContext, FluentBarType, FluentBarThemeMode?)? margin,
}) => FluentBarTheme.material.copyWith(
  maxMessageLines: maxMessageLines,
  maxTitleLines: maxTitleLines,
  iconSize: iconSize,
  spacing: spacing,
  messageOverflow: messageOverflow,
  constraints: constraints,
  margin: margin,
);

FluentBarItem<void> _base(String id) => FluentBar.info<void>('garbage', title: 'title', id: id).withDuration(const Duration(seconds: 30));

final List<_DraftCase> _draftCases = <_DraftCase>[
  _DraftCase('a negative duration', () => FluentBar.info<void>('x', id: 'g').withDuration(const Duration(seconds: -3))),
  _DraftCase('a zero duration', () => FluentBar.info<void>('x', id: 'g').withDuration(Duration.zero)),
  _DraftCase('a duration of a thousand years', () => FluentBar.info<void>('x', id: 'g').withDuration(const Duration(days: 365000))),
  _DraftCase('NaN and infinite insets', () => _base('g').withInsets(top: double.nan, bottom: double.infinity)),
  _DraftCase('negative insets', () => _base('g').withInsets(top: -500, bottom: -500)),
  _DraftCase('huge insets', () => _base('g').withInsets(top: 1e9, bottom: 1e9)),
  _DraftCase(
    'zero lines for the message and the title',
    () => _base('g').withTheme(_theme(maxMessageLines: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => 0, maxTitleLines: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => 0)),
  ),
  _DraftCase('negative lines', () => _base('g').withTheme(_theme(maxMessageLines: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => -3))),
  _DraftCase('visible text overflow', () => _base('g').withTheme(_theme(messageOverflow: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => TextOverflow.visible))),
  _DraftCase(
    'infinite constraints',
    () => _base('g').withTheme(
      _theme(
        constraints: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => const BoxConstraints(minWidth: double.infinity, maxWidth: double.infinity),
      ),
    ),
  ),
  _DraftCase('constraints of size zero', () => _base('g').withTheme(_theme(constraints: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => BoxConstraints.tight(Size.zero)))),
  _DraftCase(
    'a minimum height above the screen',
    () => _base('g').withTheme(_theme(constraints: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => const BoxConstraints(minHeight: 100000, maxHeight: 100000))),
  ),
  _DraftCase(
    'NaN and negative sizes',
    () => _base('g').withTheme(_theme(iconSize: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => double.nan, spacing: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => -50)),
  ),
  _DraftCase(
    'infinite sizes',
    () => _base(
      'g',
    ).withTheme(_theme(iconSize: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => double.infinity, spacing: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => double.infinity)),
  ),
  _DraftCase('a negative margin', () => _base('g').withTheme(_theme(margin: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => const EdgeInsets.all(-100)))),
  _DraftCase('a huge margin', () => _base('g').withTheme(_theme(margin: (BuildContext c, FluentBarType t, FluentBarThemeMode? m) => const EdgeInsets.all(100000)))),
  _DraftCase('a linear progress of NaN', () => _base('g').withLinearProgress(value: double.nan)),
  _DraftCase('a bytes progress with a negative total', () => _base('g').withProgress(const FluentBarProgressState.bytes(-5, -10))),
  _DraftCase('a bytes progress larger than its total', () => _base('g').withProgress(const FluentBarProgressState.bytes(1 << 40, 5))),
  _DraftCase(
    'a zero transition duration and a negative one from a type',
    () => FluentBar.custom<void>(
      FluentBarType.info.copyWith(transitionDuration: const Duration(milliseconds: -400), reverseTransitionDuration: const Duration(days: -1)),
      'x',
      id: 'g',
    ),
  ),
];

final List<_CallCase> _callCases = <_CallCase>[
  _CallCase('addDuration with a negative amount', (FluentBarEntry<void> e) => e.addDuration(const Duration(seconds: -5))),
  _CallCase('subtractDuration with a negative amount', (FluentBarEntry<void> e) => e.subtractDuration(const Duration(seconds: -5))),
  _CallCase('subtractDuration with more than is left', (FluentBarEntry<void> e) => e.subtractDuration(const Duration(days: 1))),
  _CallCase('updateDuration with a negative duration', (FluentBarEntry<void> e) => e.updateDuration(const Duration(seconds: -5), resetTimer: true)),
  _CallCase('addDuration of a thousand years', (FluentBarEntry<void> e) => e.addDuration(const Duration(days: 365000))),
  _CallCase('updateValue with NaN', (FluentBarEntry<void> e) => e.updateValue(double.nan)),
  _CallCase('updateValue with a percent', (FluentBarEntry<void> e) => e.updateValue(42)),
  _CallCase('updateValue below zero', (FluentBarEntry<void> e) => e.updateValue(-0.5)),
  _CallCase('updateValue with infinity', (FluentBarEntry<void> e) => e.updateValue(double.infinity)),
  _CallCase('updateFraction with a zero total', (FluentBarEntry<void> e) => e.updateFraction(3, 0)),
  _CallCase('updateFraction above the total', (FluentBarEntry<void> e) => e.updateFraction(9, 5)),
  _CallCase('updateFraction with negative numbers', (FluentBarEntry<void> e) => e.updateFraction(-3, -5)),
  _CallCase('updateBytes with negative numbers', (FluentBarEntry<void> e) => e.updateBytes(-5, -10)),
  _CallCase('shake with NaN intensity and a negative duration', (FluentBarEntry<void> e) => e.shake(intensity: double.nan, duration: const Duration(seconds: -1))),
  _CallCase('bounce with a NaN scale', (FluentBarEntry<void> e) => e.bounce(scale: double.nan)),
  _CallCase('pulse with an infinite scale', (FluentBarEntry<void> e) => e.pulse(scale: double.infinity, duration: Duration.zero)),
  _CallCase('heartbeat with a negative scale and a zero duration', (FluentBarEntry<void> e) => e.heartbeat(scale: -3, duration: Duration.zero)),
  _CallCase('a repeating effect with a zero duration', (FluentBarEntry<void> e) => e.shake(duration: Duration.zero, repeat: true)),
  _CallCase('failProgress with a retry label and no callback', (FluentBarEntry<void> e) => e.failProgress(message: 'x', retryLabel: 'Retry')),
  _CallCase('failProgress with a callback and no retry label', (FluentBarEntry<void> e) => e.failProgress(message: 'x', onRetry: () {})),
];

final Map<String, String> _draftGaps = <String, String>{
  'zero lines for the message and the title': 'G2: maxLines 0 reaches Text as it is and fails its assert',
  'negative lines': 'G2: a negative maxLines reaches Text as it is and fails its assert',
  'NaN and negative sizes': 'G2: a NaN icon size and a negative spacing reach the layout as they are (RenderFlex overflow, layout assertions)',
  'infinite sizes': 'G2: an infinite icon size and spacing reach the layout as they are (hasSize assertions)',
  'a negative margin': 'G2: a negative margin reaches the layout as it is (layout and paint assertions)',
};

final Map<String, String> _warningGaps = <String, String>{
  'NaN and infinite insets': 'G6: an invalid value is replaced or passed on without a warning',
  'a bytes progress larger than its total': 'G6: an invalid value is replaced or passed on without a warning',
  'a bytes progress with a negative total': 'G6: an invalid value is replaced or passed on without a warning',
  'a linear progress of NaN': 'G6: an invalid value is replaced or passed on without a warning',
  'a negative duration': 'G6: an invalid value is replaced or passed on without a warning',
  'a negative margin': 'G6: an invalid value is replaced or passed on without a warning',
  'negative insets': 'G6: an invalid value is replaced or passed on without a warning',
  'negative lines': 'G6: an invalid value is replaced or passed on without a warning',
  'visible text overflow': 'G6: an invalid value is replaced or passed on without a warning',
  'NaN and negative sizes': 'G6: an invalid value is replaced or passed on without a warning',
  'a zero transition duration and a negative one from a type': 'G6: an invalid value is replaced or passed on without a warning',
  'bounce with a NaN scale': 'G6: an invalid value is replaced or passed on without a warning',
  'heartbeat with a negative scale and a zero duration': 'G6: an invalid value is replaced or passed on without a warning',
  'infinite constraints': 'G6: an invalid value is replaced or passed on without a warning',
  'infinite sizes': 'G6: an invalid value is replaced or passed on without a warning',
  'subtractDuration with more than is left': 'G6: an invalid value is replaced or passed on without a warning',
  'updateBytes with negative numbers': 'G6: an invalid value is replaced or passed on without a warning',
  'updateDuration with a negative duration': 'G6: an invalid value is replaced or passed on without a warning',
  'zero lines for the message and the title': 'G6: an invalid value is replaced or passed on without a warning',
};

const Set<String> _validValues = <String>{
  'a zero duration',
  'a duration of a thousand years',
  'addDuration of a thousand years',
  'constraints of size zero',
  'a repeating effect with a zero duration',
  'a huge margin',
  'huge insets',
  'a minimum height above the screen',
};

void main() {
  final FluentHarness harness = FluentHarness()..install();

  for (final MapEntry<String, String> text in _texts.entries) {
    testWidgets('${text.key} as a message and as a title is shown without an exception', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: _screen);

      FluentBar.info<void>(text.value, title: text.value, id: 'text').show();
      FluentBar.success<void>(text.value, id: 'bottom').atBottom().show();
      await harness.settle(tester);

      expect(findBar('text'), findsOneWidget);
      await finish(tester, harness);
    });

    testWidgets('${text.key} at text scale 3 right to left stays within 70 percent of the screen height', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: _screen, textScale: 3.0, textDirection: TextDirection.rtl);

      FluentBar.info<void>(text.value, title: text.value, id: 'text').show();
      FluentBar.error<void>(text.value, title: text.value, id: 'bottom').atBottom().show();
      await harness.settle(tester);

      expect(tester.takeException(), isNull);
      expect(visibleBarRect(tester, 'text').height, lessThanOrEqualTo(_screen.height * 0.7 + 0.5));
      expect(visibleBarRect(tester, 'bottom').height, lessThanOrEqualTo(_screen.height * 0.7 + 0.5));
      await finish(tester, harness);
    });
  }

  testWidgets('a payload and an id made of garbage text are shown and closed', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: _screen);

    final String id = '\u0000${'i' * 50000}\n';
    final FluentBarEntry<String> entry = entryOf(FluentBar.info<String>('x', id: id, payload: 'p' * 100000).show());
    await harness.settle(tester);
    expect(FluentBar.find(id), isNotNull);
    entry.update(message: '\u0000', title: '');
    FluentBar.info<String>('y', id: id, payload: '').show();
    await harness.settle(tester);
    expect(FluentBar.close(id), isTrue);
    await finish(tester, harness);
  });

  testWidgets('tags made of garbage text are found and closed', (WidgetTester tester) async {
    await harness.boot(tester, config: quickConfig, size: _screen);

    final String tag = '\n\u0000${'t' * 10000}';
    FluentBar.info<void>('a', id: 'a').withTag(tag).withTag('').show();
    FluentBar.info<void>('b', id: 'b').withTag(tag).show();
    await harness.settle(tester);
    expect(FluentBar.findByTag(tag), hasLength(2));
    expect(FluentBar.closeTag(tag), 2);
    await finish(tester, harness);
  });

  for (final _DraftCase c in _draftCases) {
    testWidgets('${c.name} does not break the bar', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: _screen);

      c.build().show();
      FluentBar.warning<void>('next', id: 'next').withDuration(const Duration(seconds: 1)).show();
      await harness.settle(tester);
      await ensureHealthy(tester, harness);
      await harness.advance(tester, const Duration(seconds: 2));
      await finish(tester, harness);
    }, skip: _draftGaps.containsKey(c.name) ? gap(_draftGaps[c.name]!) : false);

    if (!_validValues.contains(c.name)) {
      testWidgets('${c.name} is reported as a warning', (WidgetTester tester) async {
        await harness.boot(tester, config: quickConfig, size: _screen);

        c.build().show();
        await harness.settle(tester);

        harness.expectReported(severity: FluentBarErrorSeverity.warning);
        await finish(tester, harness);
      }, skip: _warningGaps.containsKey(c.name) ? gap(_warningGaps[c.name]!) : false);
    }
  }

  for (final _CallCase c in _callCases) {
    testWidgets('${c.name} does not break the bar', (WidgetTester tester) async {
      await harness.boot(tester, config: quickConfig, size: _screen);

      final FluentBarEntry<void> entry = entryOf(FluentBar.info<void>('call', id: 'call').withLinearProgress(value: 0.2).withDuration(const Duration(seconds: 30)).show());
      await harness.settle(tester);
      expect(() => c.call(entry), returnsNormally);
      await harness.advance(tester, const Duration(milliseconds: 500));
      await ensureHealthy(tester, harness);
      await finish(tester, harness);
    });

    if (!_validValues.contains(c.name)) {
      testWidgets('${c.name} is reported as a warning', (WidgetTester tester) async {
        await harness.boot(tester, config: quickConfig, size: _screen);

        final FluentBarEntry<void> entry = entryOf(FluentBar.info<void>('call', id: 'call').withLinearProgress(value: 0.2).withDuration(const Duration(seconds: 30)).show());
        await harness.settle(tester);
        harness.clear();
        c.call(entry);
        await harness.advance(tester, const Duration(milliseconds: 500));

        harness.expectReported(severity: FluentBarErrorSeverity.warning);
        await finish(tester, harness);
      }, skip: _warningGaps.containsKey(c.name) ? gap(_warningGaps[c.name]!) : false);
    }
  }

  for (final int length in <int>[-5, 0, 1, 1000]) {
    testWidgets('a queue length of $length is clamped and the queue holds', (WidgetTester tester) async {
      await harness.boot(
        tester,
        config: FluentBarConfig(defaultTransitionDuration: Duration.zero, defaultReverseTransitionDuration: Duration.zero, maxQueueLength: length),
      );

      for (int i = 0; i < 250; i++) {
        FluentBar.info<void>('q $i', id: 'q-$i').show();
      }
      await harness.settle(tester);
      await ensureHealthy(tester, harness);
      expect(FluentBar.topQueue.length, lessThanOrEqualTo(200));
      await finish(tester, harness);
    });
  }

  testWidgets('a queue length outside 1 to 200 is reported as a warning', (WidgetTester tester) async {
    await harness.boot(tester, config: const FluentBarConfig(defaultTransitionDuration: Duration.zero, maxQueueLength: 0));

    FluentBar.info<void>('a', id: 'a').show();
    await harness.settle(tester);

    harness.expectReported(severity: FluentBarErrorSeverity.warning);
    await finish(tester, harness);
  }, skip: gap('G6: maxQueueLength is clamped silently'));
}
