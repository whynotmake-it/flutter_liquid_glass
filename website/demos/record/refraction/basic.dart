import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/refraction/basic.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.4,
  still: 2.5,
  steps: [
    Drag(0.4, 2.2, find.byType(Slab), by: const Offset(190, -60)),
    Drag(2.6, 4.2, find.byType(Slab), by: const Offset(-330, 90)),
    Drag(4.5, 5.8, find.byType(Slab), by: const Offset(140, -30)),
  ],
);
