import 'package:apple_liquid_glass/motion/animation.dart';

/// How a floating tab bar fades away for a page that hides it and comes back:
/// in place, on a critically damped 0.3 s spring, as UIKit's
/// `setTabBarHidden(_:animated:)` fades its floating bar, the page's safe area
/// following the same curve.
///
/// Fitted to the iOS 27.2 simulator's live values, where it is the layout
/// spring of the bar's other changes (tab-bar passport, "Hiding, tabs,
/// prominence and badges").
///
/// See also:
///
///  * `TabCircleMotion`, a tab bar's circle coming and going.
///  * `GlassTabBar`, the bar that hides.
abstract final class TabBarHidingMotion() {
  /// Moves [shown], how far the bar shows from 0 to 1, to its end for
  /// [hidden]. Nothing else in the frame moves on its spring: the islands of
  /// a page that takes the bar's place move on their container's own.
  static void hide(MotionValue<double> shown, {required bool hidden}) {
    final target = hidden ? 0.0 : 1.0;
    if (shown.target == target) return;
    shown.retarget(shown.clock.now, target, spring: _spring);
  }
}

const Spring _spring = Spring.response(0.3);
