import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/physics.dart';

/// The snap of a released scroll between a collapsed and an expanded large
/// title.
///
/// UIKit moves the target a release projects to the nearer end, the threshold
/// half the title. The snap is a critically damped spring of response 0.33 s.
/// A stacked search field folds as part of the same extent; its threshold is
/// an approximation (NEAR).
///
/// Measured on a device: the threshold (bars passport, "Spec - inline
/// title, large title, edge effect"). Fitted to its frames: the spring.
///
/// See also:
///
///  * `StackedSearchMotion`, a field that folds with the title.
///  * `GlassNavigationBar`, which snaps its title.
abstract final class LargeTitleSnap() {
  static const _spring = Spring.response(0.33);

  /// How near an end, in points, a release may come to rest without a snap.
  static const double _settled = 0.5;

  /// The spring the snap runs on, for Flutter's scroll simulation.
  static SpringDescription get spring => _spring.description;

  /// Where a release that would come to rest [rest] points into a
  /// collapsing part [collapseExtent] tall snaps to: the nearer end, or
  /// null where it rests at an end already.
  static double? target(double rest, double collapseExtent) {
    if (rest <= _settled || rest >= collapseExtent - _settled) return null;
    return rest < collapseExtent / 2 ? 0 : collapseExtent;
  }

  /// Where [simulation] comes to rest, stepped at 60 Hz for at most 8 s.
  static double restOf(Simulation simulation) {
    var t = 0.0;
    var x = simulation.x(0);
    while (t < 8 && !simulation.isDone(t)) {
      t += 1 / 60;
      x = simulation.x(t);
    }
    return x;
  }
}
