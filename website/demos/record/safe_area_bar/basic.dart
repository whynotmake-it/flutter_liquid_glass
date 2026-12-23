import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 1.9,
  fade: 0.4,
  steps: [
    Drag(
      0.5,
      1.6,
      find.byType(GlassContentScroll),
      at: const Alignment(0, 0.5),
      by: const Offset(0, -260),
    ),
    Do(
      3,
      (tester) =>
          Scrollable.of(tester.element(find.text('Lofoten'))).position
              .animateTo(
                0,
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeInOut,
              )
              .ignore(),
    ),
  ],
);
