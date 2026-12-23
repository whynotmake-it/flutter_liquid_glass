import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_settings/basic.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 0.2,
  steps: [
    Drag(
      0.4,
      2.6,
      find.byType(ThreeKinds),
      at: const Alignment(0.98, 0.8),
      by: const Offset(0, -330),
      curve: Curves.easeInOutCubic,
    ),
    Drag(
      3,
      5.2,
      find.byType(ThreeKinds),
      at: const Alignment(0.98, -0.8),
      by: const Offset(0, 340),
      curve: Curves.easeInOutCubic,
    ),
  ],
);
