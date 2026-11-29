@Tags(<String>['golden'])
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/fluent_harness.dart';
import 'golden_support.dart';

void main() {
  final FluentHarness harness = FluentHarness()..install();

  FluentBarItem<void> draft(String style, FluentBarProgressPosition position, FluentBarProgressState state) {
    final FluentBarItem<void> base = typed(FluentBarType.info, 'Uploading the quarterly report', title: 'Upload');
    return style == 'circular' ? base.withCircularProgress(state: state, position: position, showText: true) : base.withLinearProgress(state: state, position: position, showText: true);
  }

  final Map<String, FluentBarProgressState> running = <String, FluentBarProgressState>{
    'value': const FluentBarProgressState.value(0.4),
    'fraction': const FluentBarProgressState.fraction(3, 8),
    'indeterminate': const FluentBarProgressState.indeterminate(),
  };

  group('Progress', () {
    for (final String style in <String>['circular', 'linear']) {
      for (final FluentBarProgressPosition position in FluentBarProgressPosition.values) {
        for (final MapEntry<String, FluentBarProgressState> state in running.entries) {
          testWidgets('a $style indicator at ${position.name} shows ${state.key} progress', (WidgetTester tester) async {
            await showGolden<void>(tester, harness, draft(style, position, state.value));
            await harness.advance(tester, const Duration(seconds: 1));
            await expectGolden(tester, 'progress/${style}_${position.name}_${state.key}');
            harness.expectNoReports();
            await harness.cleanup(tester);
          });
        }

        testWidgets('a $style indicator at ${position.name} shows a completed bar', (WidgetTester tester) async {
          final FluentBarEntry<void> entry = await showGolden<void>(tester, harness, draft(style, position, const FluentBarProgressState.value(0.5)));
          entry.completeProgress(message: 'Report uploaded');
          await harness.frames(tester, count: 120);
          await expectGolden(tester, style == 'circular' || position == FluentBarProgressPosition.replaceIcon ? 'progress/completed' : 'progress/linear_${position.name}_completed');
          harness.expectNoReports();
          await harness.cleanup(tester);
        });

        testWidgets('a $style indicator at ${position.name} shows a failed bar', (WidgetTester tester) async {
          final FluentBarEntry<void> entry = await showGolden<void>(tester, harness, draft(style, position, const FluentBarProgressState.value(0.5)));
          entry.failProgress(message: 'Upload failed');
          await harness.frames(tester, count: 120);
          await expectGolden(tester, 'progress/failed');
          harness.expectNoReports();
          await harness.cleanup(tester);
        });
      }
    }
  });
}
