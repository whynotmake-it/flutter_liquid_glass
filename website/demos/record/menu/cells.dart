import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _flags = find.byIcon(CupertinoIcons.flag_fill);

final script = Script(
  seconds: 4.8,
  still: 1.2,
  steps: [
    Tap(0.4, find.byType(GlassButton)),
    Tap(1.5, _flags.at(3)),
    Tap(2.4, _flags.at(1)),
    Tap(3.4, find.byType(Navigator), at: const Alignment(-0.85, 0.7)),
  ],
);
