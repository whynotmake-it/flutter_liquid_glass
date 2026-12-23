import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/sky_switch.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 4.4,
  still: 0.86,
  steps: [
    Tap(0.5, find.byType(SkySwitch)),
    Drag(
      2.2,
      3,
      find.byType(SkySwitch),
      at: const Alignment(0, -0.5),
      by: const Offset(0, 66),
    ),
  ],
);
