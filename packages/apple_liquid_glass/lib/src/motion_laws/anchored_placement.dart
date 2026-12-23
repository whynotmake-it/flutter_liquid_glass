import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

/// The safe area, vertical flip and horizontal clamp of an overlay that
/// stands above or below its anchor: the compact date picker's, and the rule
/// a tooltip follows.
///
/// A popover and a menu place themselves by their own measured laws
/// (`placePopover`, the menu's motion), not by these.
@internal
abstract final class AnchoredPlacement() {
  /// The safe rectangle inside `bounds` less `padding`, `horizontalMargin`
  /// and `verticalMargin`.
  static Rect safeArea(
    Size bounds,
    EdgeInsets padding, {
    double horizontalMargin = 0,
    double verticalMargin = 0,
  }) => Rect.fromLTRB(
    padding.left + horizontalMargin,
    padding.top + verticalMargin,
    math.max(
      padding.left + horizontalMargin,
      bounds.width - padding.right - horizontalMargin,
    ),
    math.max(
      padding.top + verticalMargin,
      bounds.height - padding.bottom - verticalMargin,
    ),
  );

  /// Clamps a horizontal span of [width] starting at [idealLeft] into [safe].
  static double clampHorizontal({
    required double idealLeft,
    required double width,
    required Rect safe,
  }) {
    final high = math.max(safe.left, safe.right - width);
    return idealLeft.clamp(safe.left, high);
  }

  /// Places an overlay of [height] either below ([belowTop]) or above
  /// ([aboveBottom]) its anchor inside [safe], preferring below when it fits
  /// or when [forceBelow] holds.
  static ({double top, bool below}) placeVertically({
    required double belowTop,
    required double aboveBottom,
    required double height,
    required Rect safe,
    bool forceBelow = false,
  }) {
    final roomBelow = safe.bottom - belowTop;
    final below = roomBelow >= height || forceBelow;
    final top = below ? belowTop : math.max(safe.top, aboveBottom - height);
    return (top: top, below: below);
  }
}
