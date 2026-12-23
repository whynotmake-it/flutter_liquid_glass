import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/frame_report/overlay.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2,
  fade: 0.4,
  steps: [
    Drag(
      0.4,
      2.4,
      find.byType(Seedlings),
      at: const Alignment(-0.4, 0.8),
      by: const Offset(0, -280),
    ),
    Drag(
      2.8,
      4.8,
      find.byType(Seedlings),
      at: const Alignment(-0.4, 0),
      by: const Offset(0, 290),
    ),
  ],
);
