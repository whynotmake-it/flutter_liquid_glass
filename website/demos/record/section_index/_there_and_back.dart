import 'package:flutter/animation.dart';

class const ThereAndBack() extends Curve {
  @override
  double transform(double t) =>
      Curves.easeInOut.transform(t < 0.5 ? 2 * t : 2 - 2 * t);
}
