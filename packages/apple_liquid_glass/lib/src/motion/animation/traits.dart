import 'dart:ui' show AccessibilityFeatures;

import 'package:apple_liquid_glass/src/motion/animation/animation.dart';
import 'package:flutter/foundation.dart';

/// The motion preferences a motion honors.
///
/// UIKit: `UIAccessibility.isReduceMotionEnabled` and
/// `prefersCrossFadeTransitions`. A motion reads the traits of the
/// `MotionScope` that holds it (`MotionTraitsOverride.of`); a value outside a
/// scope reads [MotionTraits.platform].
///
/// See also:
///
///  * [Spring.reduced], what a spring moves as under Reduce Motion.
///  * `MotionTraitsOverride`, which gives a subtree its preferences.
///  * `MotionScope`, which hands them to a motion.
@immutable
final class const MotionTraits({
  /// Whether motion values move on their animations' Reduce Motion
  /// alternatives ([MotionAnimation.reduced]): a change inside a transaction
  /// and a `MotionValue.retarget` alike.
  final bool reduceMotion = false,
  bool? prefersCrossFade,
}) {
  /// Creates motion preferences; [prefersCrossFade] unset is on under
  /// [reduceMotion], as iOS's setting is by default.
  this : prefersCrossFade = reduceMotion && (prefersCrossFade ?? true);

  /// The platform's preferences: Reduce Motion, which animations the platform
  /// disables count as, and so do [disableAnimations] (a `MediaQuery`'s).
  ///
  /// They are read from [features], else from
  /// `PlatformDispatcher.instance`. Flutter does not report Prefer Cross-Fade
  /// Transitions, so it is on under Reduce Motion.
  factory MotionTraits.platform({
    bool disableAnimations = false,
    AccessibilityFeatures? features,
  }) {
    final read = features ?? PlatformDispatcher.instance.accessibilityFeatures;
    final platform =
        (kDebugMode ? debugPlatformOverride : null) ??
        MotionTraits(
          reduceMotion: read.reduceMotion || read.disableAnimations,
        );
    if (!disableAnimations || platform.reduceMotion) return platform;
    return platform.copyWith(reduceMotion: true);
  }

  /// Prefer Cross-Fade Transitions: a transition that would move a view
  /// from one place to another, such as a page's push or a matched
  /// identity's flight, cross-fades the two instead.
  ///
  /// iOS counts it only under Reduce Motion: it is false without
  /// [reduceMotion].
  final bool prefersCrossFade;

  /// A copy with the given fields replaced.
  ///
  /// Without Reduce Motion the traits hold no Prefer Cross-Fade setting, so a
  /// copy that turns Reduce Motion on and names none has it on.
  MotionTraits copyWith({bool? reduceMotion, bool? prefersCrossFade}) =>
      MotionTraits(
        reduceMotion: reduceMotion ?? this.reduceMotion,
        prefersCrossFade: prefersCrossFade ?? _crossFadeSetting,
      );

  bool? get _crossFadeSetting => reduceMotion ? prefersCrossFade : null;

  /// Replaces [MotionTraits.platform] for the whole app in debug builds,
  /// for tests.
  static MotionTraits? debugPlatformOverride;

  @override
  bool operator ==(Object other) =>
      other is MotionTraits &&
      other.reduceMotion == reduceMotion &&
      other.prefersCrossFade == prefersCrossFade;

  @override
  int get hashCode => Object.hash(reduceMotion, prefersCrossFade);

  @override
  String toString() =>
      'MotionTraits(reduceMotion: $reduceMotion, '
      'prefersCrossFade: $prefersCrossFade)';
}
