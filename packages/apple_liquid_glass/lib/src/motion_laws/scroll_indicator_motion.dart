import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/scroll_indicator_shade.dart';
import 'package:flutter/painting.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassScrollIndicatorShade;

/// The motion, geometry and luma-reactive color law of iOS 27's scroll
/// indicator.
///
/// Measured (scroll indicator passport, "Geometry" and "States and Motion"):
/// resting thickness `3` pt, expanded `8` pt while a finger holds it (growing
/// `5` pt inward from the edge), capsule corner radius `size * 0.5`, minimum
/// resting length `36` pt, flash fade-in `0.5 s`, hide `1.0 s` after the flash
/// starts, fade-out `0.5 s`. Measured on the iOS 27.2 simulator (scroll API
/// passport, "Scroll indicators"): the track, the `7` pt overscroll minimum,
/// the grab and its springs.
///
/// Times are seconds on the motion's timeline.
final class ScrollIndicatorMotion({super.clock}) extends Motion {
  /// Creates a hidden, unexpanded scroll indicator motion.
  this;

  /// Resting thickness of the indicator bar, in points.
  static const double restingThickness = 3;

  /// Expanded thickness while a finger holds the indicator, in points.
  static const double expandedThickness = 8;

  /// Minimum resting thumb length along the scroll axis, in points.
  static const double minLength = 36;

  /// Minimum compressed thumb length during overscroll rubber-banding.
  static const double minOverscrollLength = 7;

  /// How far the indicator runs from its edge of the scroll view, and how far
  /// its track starts past the larger of the adjusted inset and the display's
  /// corner radius at each end, in points.
  static const double margin = 3;

  /// How far before the far end of its track each indicator stops while both
  /// show, so the two never meet in the corner: 3.67 points (scroll API
  /// passport, "Horizontal indicator").
  static const double crossStop = 3.67;

  /// Hit-testing expansion around the indicator rect (`top/bottom: 5`,
  /// `left/right: 10`).
  static const double hitHorizontalOutset = 10;

  /// See [hitHorizontalOutset].
  static const double hitVerticalOutset = 5;

  /// How long a press rests on a showing indicator before it grabs it, in
  /// seconds: UIKit's 0.1 s minimum press and one frame; a press that travels
  /// 10 points before it, UIKit's allowable movement, is an ordinary pan
  /// (scroll API passport, "Dragging the indicator (scrubbing)").
  static const double grabDelay = 0.115;

  // The grab widens the indicator on a critical spring of omega 46.5 and
  // narrows it, once the finger moves, on omega 31.75 at damping 1.02
  // (scroll API passport, "Dragging the indicator (scrubbing)").
  static const _expandSpring = Spring.response(0.135);
  static const _collapseSpring = Spring.response(
    2 * math.pi / 31.75,
    dampingRatio: 1.02,
  );

  /// Duration of fade-in and fade-out animations (`0.5 s`).
  static const double fadeDuration = 0.5;

  /// Hold delay after [flash] before scheduling fade-out (`1.0 s`).
  static const double flashHold = 1;

  static const _fadeCurve = TimingCurve(duration: fadeDuration);
  static const _hideSlot = #hide;

  late final _opacity = own(
    MotionValue<double>(0, converter: MotionConverter.opacity),
  );
  late final _expansion = own(
    MotionValue<double>(
      0,
      spring: _expandSpring,
      restDistance: () => MotionRest.scale(expandedThickness),
    ),
  );

  bool _expanded = false;

  /// Current opacity (`0` hidden to `1` visible).
  double get opacity => _opacity.valueAt(now).clamp(0.0, 1.0);

  /// Current expansion progress (`0` resting `3` pt to `1` expanded `8` pt).
  double get expansion => _expansion.valueAt(now);

  /// Current thickness in points (`3` to `8`).
  double get thickness =>
      restingThickness + (expandedThickness - restingThickness) * expansion;

  /// Current continuous capsule corner radius (`thickness * 0.5`).
  double get cornerRadius => thickness * 0.5;

  /// Whether direct thumb manipulation is currently expanded.
  bool get isExpanded => _expanded;

  /// Whether a press at time [t] can grab the indicator: it shows whole and
  /// no fade runs. A press on an indicator that is hidden or fading is an
  /// ordinary pan (scroll API passport, "Dragging the indicator
  /// (scrubbing)").
  bool grabbableAt(double t) => _opacity.valueAt(t) >= 1 && _opacity.restsAt(t);

  /// Shows the indicator at time [t], cancelling any pending hide; one that
  /// shows or fades in already goes on as it was.
  void show(double t, {bool animated = true}) {
    advance(t);
    unschedule(_hideSlot);
    if (!animated) {
      _opacity.snap(t, 1);
      return;
    }
    if (_opacity.target >= 1) return;
    _opacity.animate(t, 1, animation: _fadeCurve);
  }

  /// Flashes the indicator at time [t]: fades in over [fadeDuration], holds
  /// for [flashHold], then fades out over [fadeDuration].
  void flash(double t) {
    show(t);
    at(t + flashHold, hide, slot: _hideSlot);
  }

  /// Hides the indicator at time [t].
  void hide(double t, {bool animated = true}) {
    advance(t);
    unschedule(_hideSlot);
    if (!animated) {
      _opacity.snap(t, 0);
      return;
    }
    _opacity.animate(t, 0, animation: _fadeCurve);
  }

  /// Expands or collapses the indicator for direct manipulation at time [t].
  void setExpanded(double t, {required bool expanded, bool animated = true}) {
    advance(t);
    if (expanded == _expanded) return;
    _expanded = expanded;
    final target = expanded ? 1.0 : 0.0;
    if (!animated) {
      _expansion.snap(t, target);
      return;
    }
    _expansion.retarget(
      t,
      target,
      spring: expanded ? _expandSpring : _collapseSpring,
    );
  }

  /// The thumb inside [box] along [axis], or null when the content fits or
  /// the track has no room.
  ///
  /// [offset] is the scroll offset past the start of the scroll range and
  /// [range] the range's length, so the content with its insets is [range]
  /// plus the box's extent long (UIKit's `offset + a` and `C + a + b - H`).
  /// The track runs from the larger of the adjusted inset and the display's
  /// corner radius at each end, [margin] in from it: the scroll view's
  /// [insets] and the [corners] at the indicator's edge, the trailing one for
  /// a vertical indicator, by [textDirection], and the bottom for a horizontal
  /// one. On it the thumb is `L = T * H / (C + a + b)` long, no shorter than
  /// [minLength], and lies `(T - L) * offset / range` along it, from its far
  /// end when [reversed]; past either end it shrinks by the overscroll,
  /// pinned to that end, down to [minOverscrollLength]. With [crossShown], the
  /// other indicator showing too, it stops [crossStop] before the corner they
  /// share.
  ///
  /// The vertical indicator lies [margin] from its edge and widens inward;
  /// the horizontal one [margin] above the bottom, which no inset lifts.
  ///
  /// Measured on the iOS 27.2 simulator to 0.01 points (scroll API passport,
  /// "Vertical track" and "Horizontal indicator").
  static Rect? thumbRect({
    required Size box,
    required Axis axis,
    required double offset,
    required double range,
    required double thickness,
    EdgeInsets insets = EdgeInsets.zero,
    BorderRadius corners = BorderRadius.zero,
    bool reversed = false,
    TextDirection textDirection = TextDirection.ltr,
    bool crossShown = false,
  }) {
    final rtl = textDirection == TextDirection.rtl;
    final track = _trackOf(box, axis, insets, corners, rtl: rtl);
    if (track == null || range <= 0) return null;
    final (start, end) = track;
    final room = end - start;
    final resting = _lengthOf(room, box, axis, range);
    final over = offset < 0 ? -offset : math.max<double>(0, offset - range);
    final length = over > 0
        ? math.max(minOverscrollLength, resting - over)
        : resting;
    final lead = (room - length) * (offset / range).clamp(0.0, 1.0);
    var from = reversed ? end - lead - length : start + lead;
    if (crossShown) {
      from = axis == Axis.horizontal && rtl
          ? math.max(from, start + crossStop)
          : math.min(from, end - crossStop - length);
    }
    return switch (axis) {
      Axis.vertical => Rect.fromLTWH(
        rtl ? margin : box.width - margin - thickness,
        from,
        thickness,
        length,
      ),
      Axis.horizontal => Rect.fromLTWH(
        from,
        box.height - margin - thickness,
        length,
        thickness,
      ),
    };
  }

  /// How far the content moves for each point a grabbed indicator moves
  /// along its track, as [thumbRect] lays it out: `(C + a + b - H) / (T - L)`,
  /// so the indicator follows the finger 1:1; 0 where the thumb has no room
  /// to travel.
  ///
  /// Measured on the iOS 27.2 simulator: 8.1937 points against 8.1935 from
  /// the track (scroll API passport, "Dragging the indicator (scrubbing)").
  static double scrubRatio({
    required Size box,
    required Axis axis,
    required double range,
    EdgeInsets insets = EdgeInsets.zero,
    BorderRadius corners = BorderRadius.zero,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final track = _trackOf(
      box,
      axis,
      insets,
      corners,
      rtl: textDirection == TextDirection.rtl,
    );
    if (track == null || range <= 0) return 0;
    final room = track.$2 - track.$1;
    final travel = room - _lengthOf(room, box, axis, range);
    return travel <= 0 ? 0 : range / travel;
  }

  static (double, double)? _trackOf(
    Size box,
    Axis axis,
    EdgeInsets insets,
    BorderRadius corners, {
    required bool rtl,
  }) {
    final (start, end) = switch (axis) {
      Axis.vertical => (
        math.max(insets.top, (rtl ? corners.topLeft : corners.topRight).y) +
            margin,
        box.height -
            math.max(
              insets.bottom,
              (rtl ? corners.bottomLeft : corners.bottomRight).y,
            ) -
            margin,
      ),
      Axis.horizontal => (
        math.max(insets.left, corners.bottomLeft.x) + margin,
        box.width - math.max(insets.right, corners.bottomRight.x) - margin,
      ),
    };
    return end > start ? (start, end) : null;
  }

  static double _lengthOf(double room, Size box, Axis axis, double range) {
    final extent = axis == Axis.vertical ? box.height : box.width;
    return (room * extent / (range + extent)).clamp(
      math.min(minLength, room),
      room,
    );
  }

  /// Resolves UIKit's standard indicator color for [shade] and [brightness].
  static Color colorForShade(
    GlassScrollIndicatorShade shade,
    Brightness brightness,
  ) => switch (shade) {
    GlassScrollIndicatorShade.automatic =>
      brightness == Brightness.dark
          ? const Color.fromRGBO(255, 255, 255, 0.5)
          : const Color.fromRGBO(0, 0, 0, 0.35),
    GlassScrollIndicatorShade.dark => const Color.fromRGBO(0, 0, 0, 0.5),
    GlassScrollIndicatorShade.light => const Color.fromRGBO(255, 255, 255, 0.5),
  };

  /// Computes UIKit's continuous luma-reactive indicator color for backdrop
  /// [luma] in `0.0...1.0`.
  static Color lumaColor(double luma) {
    final clamped = luma.clamp(0.0, 1.0);
    final white = (0.4 + 0.4 * math.cos(0.8 * math.pi * clamped)).clamp(
      0.0,
      1.0,
    );
    final alpha = (0.4 - 0.1 * math.sin(2.0 * math.pi * clamped)).clamp(
      0.0,
      1.0,
    );
    return Color.from(alpha: alpha, red: white, green: white, blue: white);
  }
}
