import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/renderer_fake_glass/pair.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 1.6,
  steps: [
    Drag(
      0.4,
      2.6,
      find.byType(LensPair),
      at: const Alignment(-0.75, 0),
      by: const Offset(190, 0),
    ),
    Drag(
      3.2,
      5.4,
      find.byType(LensPair),
      at: const Alignment(-0.25, 0),
      by: const Offset(-190, 0),
    ),
  ],
);
