import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  still: 2.6,
  fade: 0.4,
  steps: [
    Drag(
      0.4,
      1.1,
      find.byType(GlassScrollIndicator),
      by: const Offset(-120, 0),
    ),
    Drag(
      1.7,
      4,
      find.byType(GlassScrollIndicator),
      at: const Alignment(-0.6, 0.94),
      by: const Offset(190, 0),
      lift: 0.4,
      curve: const _AlongAndHome(),
    ),
    Do(
      4.1,
      (tester) =>
          Scrollable.of(tester.element(find.byType(Image).first)).position
              .animateTo(
                0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              )
              .ignore(),
    ),
  ],
);

class const _AlongAndHome() extends Curve {
  @override
  double transform(double t) => t < 0.5
      ? Curves.easeInOut.transform(2 * t)
      : 1 - 1.12 * Curves.easeInOut.transform(2 * t - 1);
}
