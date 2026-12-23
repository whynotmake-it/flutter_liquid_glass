import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/apps/now_playing.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 8,
  still: 5,
  fade: 0.4,
  steps: [
    Tap(0.5, find.byType(MiniPlayer)),
    Drag(
      2.3,
      3.3,
      find.byType(GlassSlider).first,
      by: const Offset(120, 0),
      at: const Alignment(-0.4, 0),
    ),
    Tap(4, find.byIcon(CupertinoIcons.forward_fill)),
    Drag(
      5.5,
      6.1,
      find.byType(PlayerPage),
      by: const Offset(30, 330),
      at: const Alignment(0, -0.5),
      curve: Curves.easeIn,
      lift: 0.02,
    ),
    Tap(7.1, find.byIcon(CupertinoIcons.pause_fill)),
  ],
);
