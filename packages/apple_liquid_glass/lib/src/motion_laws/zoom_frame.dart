import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/painting.dart'
    show Axis, AxisDirection, axisDirectionToAxis;
import 'package:meta/meta.dart';

/// The springs of UIKit's zoom transition (`preferredTransition = .zoom`),
/// one spec for a pushed page and a presentation alike.
///
/// Measured (navigation-pages passport, "Spec - push zoom"; sheets passport,
/// "Spec - zoom from a source").
@internal
abstract final class ZoomTuning() {
  /// The zoom in's spring: critically damped, 0.34 s.
  static const Spring zoomIn = Spring.response(0.34);

  /// The zoom out's spring.
  static const Spring zoomOut = Spring.response(0.34, dampingRatio: 0.92);

  /// The spring the container's center travels on into the source after a
  /// drag let it go.
  static const Spring interactivePosition = Spring.response(
    0.45,
    dampingRatio: 0.82,
  );

  /// The spring the container's size travels on into the source after a drag
  /// let it go.
  static const Spring interactiveTransform = Spring.response(
    0.42,
    dampingRatio: 0.8,
  );

  /// The spring a presentation's content and the source's look crossfade on,
  /// both ways.
  ///
  /// Fitted to device films (sheets passport, "Spec - zoom from a source").
  static const Spring crossfade = Spring.response(0.154);

  /// How long after a zoom in starts its crossfade starts, in seconds.
  ///
  /// Fitted to device films (sheets passport, "Spec - zoom from a source").
  static const double crossfadeDelay = 0.045;

  /// The share of the zoomed frame's height (its width, sideways) a drag
  /// travels to shrink it to [dragMinimumScale]; past it the frame resists
  /// on a rubber band as wide as its shorter side, and so does a drag
  /// backwards or across.
  static const double dragReach = 0.6;

  /// The scale a drag shows at [dragReach]: the frame shrinks uniformly,
  /// 0.4 of its size per reach of travel, about the point where the drag
  /// began.
  static const double dragMinimumScale = 0.6;

  /// The spring the frame follows a drag on: its first move after the drag
  /// begins on a critically damped 0.2 s spring, every later one on a
  /// tracking spring of damping 0.85 and response 0.08 that keeps the
  /// frame's speed, about 22 ms behind a steady finger.
  static const Spring dragSpring = Spring.response(
    0.2,
    tracking: Spring.response(0.08, dampingRatio: 0.85),
  );

  /// The projected translation past which a released frame zooms back into
  /// its source: the translation along the drag's axis, its slop taken out,
  /// projected on the release speed along it ([Projection.fast]), over 150
  /// points.
  static const double dismissThreshold = 150;

  /// The spring a frame released short of a dismissal returns on, center
  /// and size alike: critically damped, response 0.25.
  ///
  /// Measured.
  static const Spring returnSpring = Spring.response(0.25);
}

/// The springs of UIKit's liquid morph out of a glass source, which its
/// zoom runs where both the source and the presentation are glass: the
/// sheet's glass grows out of a droplet at the source as the source's glass
/// travels toward it, the two fused into one body.
///
/// Device layer sampling (sheets passport, "Spec - liquid zoom from a glass
/// source"). NEAR: the fusion radius is the menu's envelope, assumed; the
/// source's glass rests at least [rest] times 2 points inside the sheet
/// where a third of the way to its center falls outside it; a sheet docked
/// at its large detent closes on the medium detent's springs, where UIKit
/// shrinks its height faster.
@internal
abstract final class LiquidZoomTuning() {
  /// The diameter of the circle at the source's center the sheet grows out
  /// of, and shrinks back into; NEAR: from the large detent UIKit closes
  /// into an 11.9 point circle (one sample).
  static const double drop = 20.5;

  /// The sheet's open: its center and its size on springs of their own.
  static const RectAnimation open = RectAnimation(
    center: Spring.response(0.295, dampingRatio: 0.68),
    width: Spring.response(0.36, dampingRatio: 0.74),
    height: Spring.response(0.36, dampingRatio: 0.74),
  );

  /// The sheet's close: its size at once, its center 0.033 s later.
  static const RectAnimation close = RectAnimation(
    center: Spring.response(0.42, dampingRatio: 0.82),
    width: Spring.response(0.49, dampingRatio: 0.80),
    height: Spring.response(0.49, dampingRatio: 0.80),
    centerDelay: 0.033,
  );

  /// The radius the sheet's corners round from as it opens, held to its
  /// shorter side, so the sheet stays a capsule until it outgrows it.
  static const double virtualRadius = 500;

  /// The spring the corners round on toward the sheet's own as it opens,
  /// after [openCornersDelay].
  static const Spring openCorners = Spring.response(0.4, dampingRatio: 0.8);

  /// How long after the open starts its corners start to round, in seconds.
  static const double openCornersDelay = 0.028;

  /// The spring the corners round up on as the sheet closes, toward 201
  /// points.
  static const Spring closeCorners = Spring.response(0.48, dampingRatio: 0.82);

  /// The share of the way from [virtualRadius] to a 38 point corner a
  /// closing sheet's corners head back to: there they stand at 201 points.
  /// NEAR: a sheet of other corners heads to that share of its own way
  /// (211 points for the 54 point bottom corners of an inset iPhone sheet),
  /// where a sheet this small is a capsule anyway.
  static const double closeRounding =
      (virtualRadius - 201) / (virtualRadius - 38);

  /// How far the source's glass travels toward the sheet's center as the
  /// sheet opens.
  static const double travel = 1 / 3;

  /// The side of the square the source's glass shrinks into inside the
  /// opened sheet.
  static const double rest = 12;

  /// The source's glass on its way into the sheet: its center travels and
  /// its height flattens on one spring, its width narrows on its own.
  static const RectAnimation sourceOut = RectAnimation(
    center: Spring.response(0.355, dampingRatio: 0.74),
    width: Spring.response(0.205, dampingRatio: 0.97),
    height: Spring.response(0.355, dampingRatio: 0.74),
  );

  /// The source's glass on its way back: it travels 0.006 s after the close
  /// starts, widens 0.017 s after, and regains its height at once.
  static const RectAnimation sourceBack = RectAnimation(
    center: Spring.response(0.42, dampingRatio: 0.69),
    width: Spring.response(0.54, dampingRatio: 0.74),
    height: Spring.response(0.49, dampingRatio: 0.80),
    centerDelay: 0.006,
    widthDelay: 0.017,
  );

  /// The spring the source's look and the sheet's content crossfade on,
  /// both ways, within 0.003 of the opacities UIKit's portals show.
  static const Spring crossfade = Spring.response(0.207, dampingRatio: 0.98);
}

/// The frame law of a zoom out of a source: how far the container has come
/// from the source toward what it zooms into, and how its corners and its
/// content follow it there.
@internal
abstract final class ZoomFrame() {
  /// How far [frame] has come from [source] toward [target]: the mean of its
  /// width's and its height's share, 0 at the source and 1 at the target.
  static double reach(Rect frame, Size source, Size target) {
    double share(double v, double a, double b) =>
        (b - a).abs() < 1e-6 ? 1 : ((v - a) / (b - a)).clamp(0.0, 1.0);
    return (share(frame.width, source.width, target.width) +
            share(frame.height, source.height, target.height)) /
        2;
  }

  /// How far a frame closing into a source that has moved from [from] to
  /// [source] since the close began is drawn moved along with it, at
  /// [frame], coming from [far]: the source's move as far as the frame has
  /// shrunk into it, so that from the source's size on the frame rides the
  /// source as one, as a menu closing into a moving source does.
  static Offset carried(Rect frame, Rect from, Rect source, Size far) =>
      (source.center - from.center) * (1 - reach(frame, source.size, far));

  /// The container's corner radius at [reach], from the source's [from] to
  /// [to].
  static double radius(double from, double to, double reach) =>
      lerpDouble(from, to, reach)!;

  /// The frame held by a drag toward [direction] (down, or sideways right or
  /// left) that began at [anchor] and has moved by [translation], its slop
  /// taken out, from [page], where it stands at rest: UIKit's interactive
  /// zoom dismiss, for a page and a sheet alike.
  ///
  /// Along the drag the translation runs freely up to
  /// [ZoomTuning.dragReach] of the frame's height (its width, sideways)
  /// and on a rubber band past it, as wide as the frame's shorter side; it
  /// runs on that band at once backwards and across. The frame shrinks
  /// uniformly by 0.4 per reach of travel about [anchor] and moves with the
  /// translation. Dragged down, a frame taller than wide whose bottom would
  /// pass its resting bottom is cut from below instead, by a band that keeps
  /// at least half its height, and its bottom stays near its resting bottom
  /// while its top follows the finger; its content stays at the top.
  ///
  /// Measured (navigation-pages passport, "Zoom interactive dismiss:
  /// recognition, progress, scale, release").
  static Rect dragFrame(
    Rect page,
    Offset anchor,
    Offset translation, {
    AxisDirection direction = AxisDirection.down,
  }) {
    assert(
      direction != AxisDirection.up,
      'A zoomed frame is dragged down or sideways, never up.',
    );
    final dimension = page.shortestSide;
    double band(double v, double low, double high) =>
        RubberBand(low, high, dimension: dimension).apply(v);
    final vertical = axisDirectionToAxis(direction) == Axis.vertical;
    final reach = ZoomTuning.dragReach * (vertical ? page.height : page.width);
    final on = vertical ? translation.dy : translation.dx;
    final leftward = direction == AxisDirection.left;
    final shown = leftward ? band(on, -reach, 0) : band(on, 0, reach);
    final across = band(vertical ? translation.dx : translation.dy, 0, 0);
    final progress = leftward ? (shown / reach).abs() : shown / reach;
    final scale = 1 - (1 - ZoomTuning.dragMinimumScale) * progress;
    var center =
        page.center +
        (vertical ? Offset(across, shown) : Offset(shown, across)) +
        (anchor - page.center) * (1 - scale);
    var height = page.height;
    if (vertical && page.height > page.width) {
      final overflow = math.max(
        0,
        (center.dy + scale * page.height / 2 - page.bottom) / scale,
      );
      height = RubberBand(
        page.height / 2,
        page.height,
        dimension: page.height / 2,
      ).apply(page.height - overflow);
      center = center.translate(0, -(page.height - height) / 2);
    }
    return Rect.fromCenter(
      center: center,
      width: page.width * scale,
      height: height * scale,
    );
  }

  /// Where content of [size] is drawn in [frame], as a uniform scale and the
  /// shift of its top left: laid out at its own size and scaled by the
  /// frame's width over its own, from the frame's top.
  static ZoomPlacement placement(Rect frame, Size size) =>
      size.width <= 0 || size.height <= 0
      ? const ZoomPlacement(scale: 1, shift: Offset.zero)
      : ZoomPlacement(scale: frame.width / size.width, shift: Offset.zero);
}

/// Where content is drawn in a zoom's container: laid out at its own size,
/// scaled uniformly about its top left, and shifted.
///
/// See also:
///
///  * `ZoomPageMotion.contentPlacement` and `ZoomPageMotion.lookPlacement`,
///    which answer it.
@immutable
final class const ZoomPlacement({
  /// The uniform scale of the content.
  required final double scale,

  /// Where the content's top left is drawn, from the container's top left.
  required final Offset shift,
}) {
  /// Creates a placement.
  this;

  @override
  bool operator ==(Object other) =>
      other is ZoomPlacement && other.scale == scale && other.shift == shift;

  @override
  int get hashCode => Object.hash(scale, shift);

  @override
  String toString() => 'ZoomPlacement($scale, $shift)';
}
