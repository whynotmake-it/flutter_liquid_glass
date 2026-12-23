import 'dart:ui';

import 'package:apple_liquid_glass/motion/input.dart';

export 'package:apple_liquid_glass/motion/input.dart' show PressReach;

/// The side, in points, of the smallest area that takes a finger: Apple's
/// Human Interface Guidelines ask for a target of at least 44 by 44 points
/// for every control, whatever the size of its look.
const double glassMinimumTargetExtent = 44;

/// Where a control takes a finger: its box grown to [glassMinimumTargetExtent]
/// square.
///
/// A press on it holds the finger in that area alone.
const PressReach glassTargetReach = PressReach(
  minimumHit: Size.square(glassMinimumTargetExtent),
);

/// Where a glass button, a segment and a menu's source take a finger, as
/// [glassTargetReach], and how far beyond their body a finger still counts as
/// inside: 70 points.
///
/// The hold margin grows the body, not the 44 point target: a segment's 70
/// below its edge is out.
///
/// Measured on an iPhone 16 Pro: a 120 x 44 glass button activates on a release
/// 70 points above or 60 beside it, below and left not measured, and a
/// segmented control on iOS 27.0.1 selects on a release 60 points below its
/// bottom edge but not 70 (glass-button passport, "Spec"; segmented-control
/// passport, "Spec").
const PressReach glassButtonReach = PressReach(
  minimumHit: Size.square(glassMinimumTargetExtent),
  holdMargin: 70,
);
