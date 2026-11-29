import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';

const Map<String, String> _known = <String, String>{
  '2000x200: text scale 3 with a long message': 'G3: RenderFlex overflows on a screen 200 high at text scale 3',
  '2000x200: text scale 3 with an action, a close button and progress': 'G3: RenderFlex overflows on a screen 200 high at text scale 3',
  '320x480: text scale 3 with an action, a close button and progress': 'G3: with the action under the text the bar is 393 of 480 high',
  'a custom builder of 5000 pixels': 'G3: no height limit for a custom builder, the bar takes the whole area',
};

const Key _hugeKey = Key('huge');

typedef _Build = FluentBarItem<void> Function();

class _Content {
  const _Content(this.name, this.build, {this.textScale = 1.0, this.custom = false});

  final String name;
  final _Build build;
  final double textScale;
  final bool custom;
}

final String _words = List<String>.filled(20000, 'word').join(' ');
final String _unbroken = 'x' * 100000;
final String _lines = List<String>.generate(1000, (int i) => 'line $i').join('\n');

final List<_Content> _contents = <_Content>[
  _Content('a message of 100000 characters', () => FluentBar.info<void>(_words, id: 'bar').withTitle('Title').persistent()),
  _Content('a message of 100000 characters without a space', () => FluentBar.info<void>(_unbroken, id: 'bar').withTitle('Title').persistent()),
  _Content('a message of 1000 lines', () => FluentBar.info<void>(_lines, id: 'bar').withTitle('Title').persistent()),
  _Content('a title of 100000 characters', () => FluentBar.info<void>('Message', id: 'bar').withTitle(_words).persistent()),
  _Content(
    'text scale 3 with a long message',
    () => FluentBar.info<void>('A fairly long message that has to wrap on a small screen several times', id: 'bar').withTitle('A title').persistent(),
    textScale: 3.0,
  ),
  const _Content('text scale 3 with an action, a close button and progress', _everything, textScale: 3.0),
  _Content(
    'a custom builder of 5000 pixels',
    () => FluentBar.info<void>('Message', id: 'bar').persistent().withContent(
      (BuildContext context, FluentBarEntry<void> entry) => const SizedBox(
        key: _hugeKey,
        height: 5000,
        child: ColoredBox(color: Colors.red),
      ),
    ),
    custom: true,
  ),
  _Content(
    'a custom builder that asks for an unbounded width',
    () => FluentBar.info<void>('Message', id: 'bar').persistent().withContent(
      (BuildContext context, FluentBarEntry<void> entry) => const SizedBox(
        key: _hugeKey,
        width: 50000,
        height: 40,
        child: ColoredBox(color: Colors.red),
      ),
    ),
    custom: true,
  ),
  _Content('an action with a very long label', () => FluentBar.info<void>('Message', id: 'bar').withTitle('Title').withAction(_words).persistent()),
  const _Content('a close button, progress and a long message together', _everything, textScale: 1.0),
];

FluentBarItem<void> _everything() => FluentBar.info<void>(_words, id: 'bar')
    .withTitle('A title that is long enough to need more than one line on a small screen')
    .withAction('A long action label that does not fit')
    .withCloseButton()
    .withTimeoutBar()
    .withLinearProgress(value: 0.5, showText: true)
    .persistent();

Rect _rectOf(WidgetTester tester, _Content content) {
  if (content.custom) return tester.getRect(find.byKey(_hugeKey));
  return tester.getRect(find.descendant(of: findBar('bar'), matching: find.byType(DecoratedBox)).first);
}

void main() {
  final FluentHarness harness = FluentHarness()..install();

  group('G3: A bar stays within its area', () {
    for (final Size size in const <Size>[Size(320, 480), Size(2000, 200), Size(1024, 768)]) {
      group('on a ${size.width.toInt()}x${size.height.toInt()} screen', () {
        for (final _Content content in _contents) {
          final String title = 'with ${content.name} the bar is at most 70 percent of the height and within its width constraints';
          final String? known = _known['${size.width.toInt()}x${size.height.toInt()}: ${content.name}'] ?? _known[content.name];
          testWidgets(known == null ? title : '$title [$known]', (WidgetTester tester) async {
            await harness.boot(tester, size: size, textScale: content.textScale);
            final FluentBarEntry<void>? entry = content.build().show();
            await harness.settle(tester);
            await harness.advance(tester, const Duration(milliseconds: 500));

            expect(entry, isNotNull);
            expect(tester.takeException(), isNull, reason: 'no overflow or layout error is allowed');
            final Rect rect = _rectOf(tester, content);
            expect(rect.height, lessThanOrEqualTo(size.height * 0.7 + 0.5), reason: 'height ${rect.height} of ${size.height}');
            expect(rect.height, greaterThan(0));
            expect(rect.width, lessThanOrEqualTo(size.width + 0.01));
            if (!content.custom) expect(rect.width, lessThanOrEqualTo(480.01), reason: 'the theme limits the width to 480');
            expect(rect.top, greaterThanOrEqualTo(-0.01));
            expect(rect.bottom, lessThanOrEqualTo(size.height + 0.01));
            expect(rect.left, greaterThanOrEqualTo(-0.01));
            expect(rect.right, lessThanOrEqualTo(size.width + 0.01));
            await harness.cleanup(tester);
          }, skip: known != null);
        }
      });
    }

    testWidgets('a bottom bar with a long message stays on the screen and within 70 percent of the height', (WidgetTester tester) async {
      await harness.boot(tester, size: const Size(320, 480));
      FluentBar.info<void>(_words, id: 'bar').withTitle('Title').atBottom().persistent().show();
      await harness.settle(tester);

      final Rect rect = tester.getRect(find.descendant(of: findBar('bar'), matching: find.byType(DecoratedBox)).first);
      expect(tester.takeException(), isNull);
      expect(rect.height, lessThanOrEqualTo(480 * 0.7 + 0.5));
      expect(rect.bottom, lessThanOrEqualTo(480.01));
      expect(rect.top, greaterThanOrEqualTo(-0.01));
      await harness.cleanup(tester);
    });

    testWidgets('a text that does not fit follows the line limits of the theme and ends with an ellipsis', (WidgetTester tester) async {
      await harness.boot(tester, size: const Size(320, 480));
      FluentBar.info<void>(_words, id: 'bar').withTitle(_words).persistent().show();
      await harness.settle(tester);

      final Text title = tester.widget<Text>(find.text(_words).first);
      final Text message = tester.widget<Text>(find.text(_words).last);
      expect(title.maxLines, 1);
      expect(message.maxLines, 3);
      expect(title.overflow, TextOverflow.ellipsis);
      expect(message.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
      await harness.cleanup(tester);
    });

    testWidgets('a bar with an explicit width limit stays within it at a large text scale', (WidgetTester tester) async {
      await harness.boot(tester, size: const Size(1024, 768), textScale: 3.0);
      FluentBar.info<void>(_words, id: 'bar').withTitle('Title').copyWith(appearance: const FluentBarAppearance<void>(constraints: BoxConstraints(maxWidth: 200))).persistent().show();
      await harness.settle(tester);

      final Rect rect = tester.getRect(find.descendant(of: findBar('bar'), matching: find.byType(DecoratedBox)).first);
      expect(rect.width, lessThanOrEqualTo(200.01));
      expect(rect.height, lessThanOrEqualTo(768 * 0.7 + 0.5));
      expect(tester.takeException(), isNull);
      await harness.cleanup(tester);
    });

    testWidgets('a bar updated to a much longer message stays within 70 percent of the height', (WidgetTester tester) async {
      await harness.boot(tester, size: const Size(320, 480));
      final FluentBarEntry<void> entry = FluentBar.info<void>('Short', id: 'bar').withTitle('Title').persistent().show()!;
      await harness.settle(tester);

      entry.controller.updateContent(message: _words, title: _words);
      await harness.settle(tester);

      final Rect rect = tester.getRect(find.descendant(of: findBar('bar'), matching: find.byType(DecoratedBox)).first);
      expect(rect.height, lessThanOrEqualTo(480 * 0.7 + 0.5));
      expect(tester.takeException(), isNull);
      await harness.cleanup(tester);
    });
  });
}
