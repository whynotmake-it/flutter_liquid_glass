import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

const _word = Alignment(-0.35, -0.4);
const _handle = Alignment(-0.3, 0.16);
final _field = find.byType(GlassTextField);

final script = Script(
  seconds: 5,
  still: 2.6,
  before: asIos,
  steps: onIos([
    Tap(0.5, _field, at: _word),
    Tap(0.72, _field, at: _word),
    Drag(1.6, 3.2, _field, at: _handle, by: const Offset(110, 0)),
    Do(
      4.2,
      (tester) => tester.widget<GlassTextField>(_field).controller!.selection =
          const TextSelection.collapsed(offset: 0),
    ),
  ], leaves: 4),
);
