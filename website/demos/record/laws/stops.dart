import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/stops.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 7.2,
  still: 2.86,
  steps: [
    Drag(
      0.5,
      2.9,
      find.byKey(ShutterRail.rail),
      at: const Alignment(-0.84, 0),
      by: const Offset(226, 0),
      curve: Curves.linear,
    ),
    Drag(
      4,
      5.8,
      find.byKey(ShutterRail.rail),
      at: const Alignment(0.84, 0),
      by: const Offset(-226, 0),
      curve: Curves.linear,
    ),
  ],
);
