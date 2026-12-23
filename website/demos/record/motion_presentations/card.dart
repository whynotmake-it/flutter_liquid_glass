import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_presentations/card.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 2,
  steps: [
    Tap(0.5, find.byType(ParkButton)),
    Drag(
      2.4,
      3.9,
      find.byType(ParkCard),
      by: const Offset(0, 170),
    ),
  ],
);
