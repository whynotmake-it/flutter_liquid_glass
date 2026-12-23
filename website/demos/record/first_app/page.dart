import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 3,
  still: 1.4,
  steps: [
    Drag(0.5, 2, find.byType(GlassButton), by: const Offset(18, 24), lift: 0.6),
  ],
);
