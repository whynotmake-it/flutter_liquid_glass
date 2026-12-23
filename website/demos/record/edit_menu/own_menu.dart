import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/edit_menu/own_menu.dart';
import 'package:glass_docs_demos/script.dart';

import '_ios.dart';

const _word = Alignment(0.42, -0.65);
final _field = find.byType(GlassTextField);

final script = Script(
  seconds: 5.5,
  still: 1.9,
  before: asIos,
  steps: onIos([
    Tap(0.5, _field, at: _word),
    Tap(0.72, _field, at: _word),
    Tap(2.6, find.byType(GlassButton)),
    Do(
      4.6,
      (tester) =>
          (tester.widget<GlassTextField>(_field).controller! as MarkedText)
            ..mark(null)
            ..selection = const TextSelection.collapsed(offset: 0),
    ),
  ], leaves: 3.6),
);
