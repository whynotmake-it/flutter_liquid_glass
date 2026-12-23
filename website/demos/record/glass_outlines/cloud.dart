import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/glass_outlines/cloud.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.5,
  still: 2,
  steps: [
    Drag(
      0.5,
      3,
      find.byType(Cloud),
      at: const Alignment(-0.2, 0.5),
      by: const Offset(126, -48),
    ),
  ],
);
