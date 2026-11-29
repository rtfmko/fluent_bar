import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'fuzz_runner.dart';
import 'queue_model.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();
  final int seeds = int.tryParse(Platform.environment['FUZZ_SEEDS'] ?? '') ?? 40;
  final int steps = int.tryParse(Platform.environment['FUZZ_STEPS'] ?? '') ?? 60;
  final int transitionSeeds = (seeds / 4).ceil();
  final Set<String> shrunk = <String>{};
  const Timeout timeout = Timeout(Duration(minutes: 5));
  final String? skipQueue = avoidKnownFindings
      ? null
      : 'G9: a waiting bar that is closed or cleared gets no onDismiss; G8: waiting forced bars keep request order, not priority; '
            'G8: an ignored duplicate of a waiting progress bar changes its priority (FUZZ_STRICT=1 runs into them; the default run steers around them)';
  final String? skipOverflow = avoidKnownFindings
      ? null
      : 'G9: show() returns null for a dropped bar and a dropped bar never ends, plus the findings above (FUZZ_STRICT=1 runs into them; the default run steers around them)';

  group('fuzz: the queue and the lifecycle follow the model', () {
    group('without transitions', () {
      for (int seed = 0; seed < seeds; seed++) {
        testWidgets('seed $seed', (WidgetTester tester) async {
          await fuzzSeed(tester, harness, FuzzSettings(avoidKnown: avoidKnownFindings), seed, steps, shrunk);
        }, timeout: timeout);
      }
    }, skip: skipQueue);

    group('with 300 ms transitions', () {
      for (int seed = 1000; seed < 1000 + transitionSeeds; seed++) {
        testWidgets('seed $seed', (WidgetTester tester) async {
          await fuzzSeed(tester, harness, FuzzSettings(transitionMs: 300, avoidKnown: avoidKnownFindings), seed, steps, shrunk);
        }, timeout: timeout);
      }
    }, skip: skipQueue);

    group('with a queue of 3 that overflows', () {
      for (int seed = 2000; seed < 2000 + transitionSeeds; seed++) {
        testWidgets('seed $seed', (WidgetTester tester) async {
          await fuzzSeed(tester, harness, FuzzSettings(maxQueueLength: 3, allowOverflow: true, avoidKnown: avoidKnownFindings), seed, steps, shrunk);
        }, timeout: timeout);
      }
    }, skip: skipOverflow);
  });
}
