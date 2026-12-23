import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/press.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4,
  still: 1.9,
  steps: [
    Drag(
      0.5,
      1.9,
      find.byType(PulledTile),
      by: const Offset(96, 0),
    ),
  ],
);
