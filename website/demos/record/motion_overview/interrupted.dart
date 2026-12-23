import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

const _taps = [0.6, 0.95, 1.17, 1.52, 1.76, 2.8];

final script = Script(
  seconds: 5,
  still: 2.7,
  fade: 0.4,
  before: (tester) async {
    final taps = find.byType(GestureDetector);
    for (final (i, time) in _taps.indexed) {
      await tester.tap(taps.first);
      final next = i + 1 < _taps.length ? _taps[i + 1] : time + 1.4;
      final frames = ((next - time) * 60).round();
      for (var frame = 0; frame < frames; frame++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
    }
  },
  steps: [
    for (final time in _taps)
      Tap(time, find.byType(GestureDetector), at: const Alignment(0.55, 0)),
  ],
);
