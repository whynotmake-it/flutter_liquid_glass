import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _duration = find.byType(GlassSlider).first;
final _bounce = find.byType(GlassSlider).last;

final script = Script(
  seconds: 6.6,
  still: 2.2,
  fade: 0.3,
  steps: [
    Drag(
      0.4,
      1.9,
      _bounce,
      by: const Offset(76, 0),
      at: const Alignment(-0.23, 0),
    ),
    Drag(
      2.4,
      3.9,
      _duration,
      by: const Offset(80, 0),
      at: const Alignment(-0.17, 0),
    ),
    Drag(
      4.2,
      5.1,
      _duration,
      by: const Offset(-80, 0),
      at: const Alignment(0.34, 0),
    ),
    Drag(
      5.2,
      6,
      _bounce,
      by: const Offset(-76, 0),
      at: const Alignment(0.27, 0),
    ),
  ],
);
