import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_gestures/photo.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.8,
  still: 1.2,
  steps: [
    Tap(0.5, find.byType(PhotoCard), at: const Alignment(0.3, 0.1)),
    Tap(0.72, find.byType(PhotoCard), at: const Alignment(0.32, 0.08)),
    Tap(2.6, find.byType(PhotoCard), at: const Alignment(-0.4, 0.3)),
    Tap(4.3, find.byType(PhotoCard), at: const Alignment(-0.4, 0.3)),
  ],
);
