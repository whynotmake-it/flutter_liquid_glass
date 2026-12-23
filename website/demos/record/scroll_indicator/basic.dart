import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 6,
  still: 2.1,
  fade: 0.4,
  steps: [
    Drag(
      0.4,
      1.1,
      find.byType(GlassContentScroll),
      by: const Offset(0, -110),
      at: const Alignment(0, 0.3),
    ),
    Drag(
      1.7,
      4.6,
      find.byType(GlassContentScroll),
      at: const Alignment(0.965, -0.5),
      by: const Offset(0, 170),
      lift: 0.5,
      curve: const _DownAndHome(),
    ),
    Do(
      4.7,
      (tester) =>
          Scrollable.of(tester.element(find.byType(GlassListRow).first))
              .position
              .animateTo(
                0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              )
              .ignore(),
    ),
  ],
);

class const _DownAndHome() extends Curve {
  @override
  double transform(double t) => t < 0.5
      ? Curves.easeInOut.transform(2 * t)
      : 1 - 1.07 * Curves.easeInOut.transform(2 * t - 1);
}
