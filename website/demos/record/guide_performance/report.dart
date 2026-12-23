import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.6,
  fade: 0.4,
  before: (tester) => tester.runAsync(
    () => (FontLoader(
      'monospace',
    )..addFont(rootBundle.load('assets/fonts/Inter.ttf'))).load(),
  ),
  steps: [
    Drag(
      0.5,
      1.9,
      find.byType(ListView),
      by: const Offset(0, -360),
      lift: 0.1,
      curve: Curves.easeInOutSine,
    ),
    Drag(
      2.6,
      4,
      find.byType(ListView),
      by: const Offset(0, 420),
      at: const Alignment(0, -0.4),
      lift: 0.1,
      curve: Curves.easeInOutSine,
    ),
  ],
);
