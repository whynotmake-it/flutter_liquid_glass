import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _edge = find.byType(GlassColumnDivider);

final script = Script(
  seconds: 6.5,
  still: 2.6,
  steps: [
    Drag(0.6, 1.9, _edge, by: const Offset(-150, 0)),
    Drag(3.6, 4.7, _edge, by: const Offset(52, 0)),
  ],
);
