import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/sheet.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.6,
  still: 1.7,
  before: (tester) => tester.pump(const Duration(seconds: 1)),
  steps: [
    Drag(
      0.5,
      1,
      find.byType(BareSheet),
      at: const Alignment(0, 0.7),
      by: const Offset(0, -118),
    ),
    Drag(
      2.3,
      2.8,
      find.byType(BareSheet),
      at: const Alignment(0, 0.1),
      by: const Offset(0, -130),
    ),
    Drag(
      4.3,
      5.1,
      find.byType(BareSheet),
      at: const Alignment(0, -0.8),
      by: const Offset(0, 218),
    ),
  ],
);
