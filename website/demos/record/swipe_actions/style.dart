import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 2.15,
  steps: [
    Drag(0.5, 1.1, find.text('Piranesi'), by: const Offset(-190, 0)),
    Tap(2.3, find.text('Stoner')),
  ],
);
