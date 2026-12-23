import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_motions/scrub.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 3,
  steps: [
    Drag(
      0.5,
      2.1,
      find.byType(PlayerCard),
      by: const Offset(0, -110),
      at: const Alignment(0.3, 0.7),
    ),
    Drag(
      3.4,
      3.75,
      find.byType(PlayerCard),
      by: const Offset(0, 120),
      curve: Curves.easeIn,
      at: const Alignment(0.3, -0.3),
    ),
  ],
);
