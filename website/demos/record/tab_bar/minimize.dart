import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _page = find.byType(ListView);

const _circle = Alignment(-0.733, 0.867);

final script = Script(
  seconds: 7,
  still: 2.2,
  steps: [
    Drag(0.5, 1.2, _page, by: const Offset(0, -330), lift: 0.05),
    Tap(2.9, find.byType(GlassTabScaffold), at: _circle),
    Drag(4.2, 4.8, _page, by: const Offset(0, 620), lift: 0.05),
  ],
);
