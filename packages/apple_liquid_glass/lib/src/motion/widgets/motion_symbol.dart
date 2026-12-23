import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion/widgets/scope.dart';
import 'package:apple_liquid_glass/src/motion/widgets/transition.dart';
import 'package:apple_liquid_glass/src/motion/widgets/visible_ticker_mode.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/animation.dart'
    show SymbolEffectMotion;

/// Hosts a [SymbolEffectMotion] and puts its composed [MotionPose] on
/// [child] through one `MotionTransition` layer, with no rebuild, layout or
/// repaint per frame.
///
/// The motion runs on the clock in a `MotionScope`, which gives it the
/// motion preferences of its place. Off the screen it stands still, so an
/// endless effect in a list draws no frames for a row no one sees, and what
/// ends there completes once it is back ([VisibleTickerMode]).
///
/// Trigger effects via `motion.add(t, const BounceSymbolEffect())`,
/// `motion.remove<ScaleSymbolEffect>(t)`, or `motion.removeAll(t)`.
///
/// See also:
///
///  * `SymbolEffectMotion`, which plays the effects.
///  * `SymbolEffect`, what plays.
///  * `MotionTransition`, the layer it uses.
class const MotionSymbol({
  /// The [SymbolEffectMotion] scheduling effects for [child].
  required final SymbolEffectMotion motion,

  /// The symbol or icon widget to animate.
  required final Widget child,

  /// The pivot point for scale and rotation effects.
  final AlignmentGeometry alignment = Alignment.center,
  super.key,
}) extends StatelessWidget {
  /// Creates a symbol effect host for [child] driven by [motion].
  this;

  @override
  Widget build(BuildContext context) => VisibleTickerMode(
    child: MotionScope(
      motion: motion,
      child: MotionTransition(
        alignment: alignment,
        pose: motion.poseListenable,
        child: child,
      ),
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<SymbolEffectMotion>('motion', motion))
      ..add(DiagnosticsProperty<AlignmentGeometry>('alignment', alignment));
  }
}
