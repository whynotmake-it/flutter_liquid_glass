import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/live/stretch.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.6,
  still: 1.2,
  steps: [
    Drag(0.4, 1.4, find.byType(PlayerPill), by: const Offset(210, 20)),
    Drag(2.9, 3.9, find.byType(PlayerPill), by: const Offset(-40, 110)),
  ],
);
