import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6.5,
  still: 2.2,
  steps: [
    Tap(0.7, find.text('Idir, Erg Chebbi'), at: Alignment.topCenter),
    Tap(3.6, find.byType(GlassNavigationBar), at: const Alignment(-0.82, 0.2)),
  ],
);
