import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 8,
  still: 2.8,
  steps: [
    Tap(0.5, find.text('Calanques')),
    Tap(1.7, find.byIcon(CupertinoIcons.slider_horizontal_3).hitTestable()),
    Tap(2.9, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    Tap(3.6, find.byType(GlassStepper), at: const Alignment(0.5, 0)),
    Tap(4.6, find.byIcon(CupertinoIcons.slider_horizontal_3).hitTestable()),
    Drag(
      5.5,
      6.6,
      find.byType(GlassPageScaffold).last,
      by: const Offset(-60, 300),
      at: const Alignment(-0.1, -0.4),
      curve: Curves.easeInOutSine,
    ),
  ],
);
