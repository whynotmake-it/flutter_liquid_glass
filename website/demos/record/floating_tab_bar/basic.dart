import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final _page = find.byType(PageView);

final script = Script(
  seconds: 6,
  still: 2,
  steps: [
    Drag(0.6, 1, _page, by: const Offset(-250, 0), lift: 0.05),
    Drag(2.2, 2.6, _page, by: const Offset(-250, 0), lift: 0.05),
    Tap(
      4.2,
      find.descendant(
        of: find.byType(GlassTabBar),
        matching: find.text('Menorca'),
      ),
    ),
  ],
);
