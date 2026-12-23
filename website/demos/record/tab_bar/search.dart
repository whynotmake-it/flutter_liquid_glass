import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _app = find.byType(GlassTabScaffold);

final script = Script(
  seconds: 7,
  still: 2.9,
  steps: [
    Tap(0.6, _app, at: const Alignment(0.733, 0.867)),
    const Type(1.7, 2.4, 'spain'),
    Tap(3.6, _app, at: const Alignment(0.837, 0.259)),
    Tap(4.9, _app, at: const Alignment(-0.733, 0.867)),
  ],
);
