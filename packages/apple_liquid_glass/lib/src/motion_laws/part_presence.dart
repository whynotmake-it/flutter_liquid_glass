import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/touch_glow.dart';

export 'package:apple_liquid_glass/motion/animation.dart' show Presence;

/// The measured presences of parts that are there or not and ease between
/// the two: the inline title of a navigation bar, the effect at a scroll
/// edge, the response to a pointer.
///
/// Each is a [Presence] the host turns and follows; under Reduce Motion,
/// from its traits, it switches at once.
///
/// See also:
///
///  * `TouchGlowMotion`, whose fall spring a hover eases on.
///  * `GlassNavigationBar`, whose inline title it turns.
abstract final class PartPresence() {
  /// The inline title of a navigation bar with a large title: it rises in
  /// once the large title has scrolled under the bar, and leaves when the
  /// large title comes back.
  ///
  /// Fitted to a device (bars passport, "Spec - inline title, large title,
  /// edge effect").
  static Presence inlineTitle({required bool shown, MotionClock? clock}) =>
      Presence(
        openAnimation: const Spring.response(0.45, reduced: Spring.immediate),
        leaveAnimation: const Spring.response(0.7, reduced: Spring.immediate),
        shown: shown,
        clock: clock,
      );

  /// How far below its place the hidden inline title sits.
  ///
  /// Measured on a device (bars passport, "Spec - inline title, large title,
  /// edge effect").
  static const double inlineTitleDrop = 15;

  /// The blur of the hidden inline title.
  ///
  /// Measured on a device (bars passport, "Spec - inline title, large title,
  /// edge effect").
  static const double inlineTitleBlur = 4;

  /// The look of an inline title [progress] of the way in: it rises by
  /// [inlineTitleDrop] and sharpens from [inlineTitleBlur] as it fades in;
  /// under Reduce Motion, from [traits], it only fades.
  static MotionPose inlineTitlePose(double progress, MotionTraits traits) {
    final shown = progress.clamp(0.0, 1.0);
    return MotionPose(
      offset: Offset(0, inlineTitleDrop * (1 - shown)),
      opacity: shown,
      blur: inlineTitleBlur * (1 - shown),
    ).wornUnder(traits);
  }

  /// The effect at one edge of a scroll view under a bar: it fades in once
  /// content lies beyond the edge and out when none does.
  ///
  /// Fitted to a device (bars passport, "Spec - inline title, large title,
  /// edge effect").
  static Presence scrollEdge({MotionClock? clock}) => Presence(
    openAnimation: const Spring.response(0.35, reduced: Spring.immediate),
    clock: clock,
  );

  /// The response of a part to the pointer over it, on the spring a
  /// press's glow fades on.
  static Presence hover({MotionClock? clock}) => Presence(
    openAnimation: const Spring.response(
      TouchGlowTuning.fallResponse,
      reduced: Spring.immediate,
    ),
    restDistance: () => MotionRest.length,
    clock: clock,
  );
}
