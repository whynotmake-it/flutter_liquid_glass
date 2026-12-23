import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _sentence = find.textContaining(
  'She set the oil can',
  findRichText: true,
);

final script = Script(
  seconds: 8,
  still: 3.9,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      1.2,
      find.byType(CustomScrollView),
      by: const Offset(0, -340),
      at: const Alignment(0, 0.4),
    ),
    Drag(
      1.9,
      2.5,
      find.byType(CustomScrollView),
      by: const Offset(0, 120),
      at: const Alignment(0, -0.2),
    ),
    Tap(2.9, find.byIcon(CupertinoIcons.textformat_size)),
    Drag(
      3.6,
      4.6,
      find.byType(GlassSlider),
      at: const Alignment(-0.4, 0),
      by: const Offset(90, 0),
    ),
    Tap(5.1, _sentence, at: const Alignment(-0.7, -0.9)),
    Tap(5.9, _sentence, at: const Alignment(-0.7, -0.9)),
    Tap(6.8, find.byKey(const ValueKey<Object>('Yellow'))),
  ],
);
