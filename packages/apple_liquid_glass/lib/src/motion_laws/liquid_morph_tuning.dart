import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:meta/meta.dart';

/// iOS 27's liquid morph: the one engine UIKit runs between glass shapes it
/// owns, the tab bar minimizing into its circle, its sidebar and floating bar,
/// a search tab turning into its field and a control's menu.
///
/// Callers choose their own fallbacks; a component that measured more than
/// these keeps its own values on top of them.
///
/// Measured (liquid-morph-transitions passport, "Spec").
@internal
abstract final class LiquidMorphTuning() {
  /// Every channel of a morph, size, position, transform and content,
  /// both ways: damping 0.8, response 0.3; under Reduce Motion [reduced].
  static const morph = Spring.response(
    0.3,
    dampingRatio: 0.8,
    reduced: reduced,
  );

  /// A morph under Reduce Motion: the same geometry, critically damped at a
  /// response of 0.15.
  static const reduced = Spring.response(0.15);

  /// The main shape opening out of its control: damping 0.75, response 0.5.
  static const eject = Spring.response(0.5, dampingRatio: 0.75);

  /// The main shape closing back into its control: damping 0.8, response
  /// 0.7.
  static const absorb = Spring.response(0.7, dampingRatio: 0.8);

  /// What iOS divides a menu morph's time by: every spring's effective
  /// response is its response times this.
  static const double speed = 0.7;
}
