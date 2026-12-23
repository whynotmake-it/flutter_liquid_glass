import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/backdrop_filters/soft_edge.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 1.4,
  steps: [
    Drag(
      0.4,
      2,
      find.byType(NotesPage),
      at: const Alignment(0.3, 0.8),
      by: const Offset(0, -260),
    ),
    Drag(
      2.5,
      4.1,
      find.byType(NotesPage),
      at: const Alignment(0.3, -0.4),
      by: const Offset(0, 270),
    ),
  ],
);
