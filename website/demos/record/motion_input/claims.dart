import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_input/claims.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.4,
  steps: [
    Drag(
      0.5,
      1.6,
      find.byType(TripCard).at(1),
      by: const Offset(90, 14),
      at: const Alignment(-0.3, 0),
    ),
    Drag(
      2.4,
      3.2,
      find.byType(TripCard).at(3),
      by: const Offset(12, -130),
      curve: Curves.easeInOutCubic,
    ),
    Drag(
      4.1,
      4.8,
      find.byType(TripCard).at(3),
      by: const Offset(-8, 200),
    ),
  ],
);
