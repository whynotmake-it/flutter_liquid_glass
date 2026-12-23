import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_outlines/body.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 1.6,
  steps: [
    Drag(0.4, 1.7, find.byType(Outlined), by: const Offset(110, 0)),
    Drag(2.2, 3.7, find.byType(Outlined), by: const Offset(-110, 0)),
  ],
);
