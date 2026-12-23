import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/loupe_deformation.dart';
import 'package:flutter/painting.dart';

/// The text loupe of iOS 27: the magnifying glass a long press, a caret
/// grab or a handle drag raises over a text field's caret, as UIKit draws
/// it.
///
/// The loupe is a capsule [size] wide and tall, of corner [radius], whose
/// body stands [lift] points above the caret's line. Its owner gives it the
/// point the finger aims at on the caret's line, the model point, and it
/// magnifies [zoom] times about the point it tracks ([zoomCenter]), shown
/// [lift] points above it ([zoomCenterShownAt]). It opens out of the
/// caret's rect, on the caret when the model point is within [caretReach]
/// of it: its shape, its opacity and its magnification (from
/// [zoomOut]) on a critically damped spring of response 0.4, the rise to
/// [lift] on a spring of response 0.5 and damping 0.8. Sixty times a second
/// of motion time, whatever the display's rate, as UIKit's 60 fps display
/// link does, the goal moves three tenths of the way to the model point held
/// inside its bounds, [leftMargin] from their left and [rightMargin] from
/// their right, and the body follows the goal on a spring of response 0.2
/// and damping 0.7, drawn at the display's rate: a steadily moving finger
/// has the body about 0.084 seconds behind it. While open it magnifies
/// about the goal, so the magnified text trails the finger as the goal does
/// and at an edge shows the text at the held point; closing, about the model
/// point. As it moves, rising and sliding included, the body stretches
/// along its motion and narrows across it by UIKit's flex law for a loupe
/// of its size ([FlexSpec.loupeForSize]), on that law's tracking spring;
/// under Reduce Motion it does not flex. The loupe stands on the caret's
/// line, and slides with it to another. Closing, it shrinks back into the
/// caret's rect, its rise and magnification with it, on a critically
/// damped spring of response 0.23, and the finger moves it no more until it
/// opens again.
///
/// The owner tells it where the caret and the model point are ([open],
/// [move]) and that the gesture ended or dropped it ([close]), and draws the
/// body it gives ([bodyAt] scaled [scaleXAt] and [scaleYAt] about its
/// center, [radiusAt], [opacityAt]) over the caret's line magnified
/// [zoomAt] times about [zoomCenter], which shows at [zoomCenterShownAt].
///
/// Fidelity. NEAR: as it opens, UIKit's body shows the magnified text
/// through a clear border that thins from 42.5 to 2 points, where here the
/// magnified text rises with the body; the flex reads the body at its open
/// size while it grows out of the caret; at a screen edge the opening
/// magnifies about the held point, where UIKit's starts at the model point.
///
/// Measured on the iOS 27.2 simulator: the sizes, the lift, the
/// magnifications, the margins, the springs, the 60 Hz goal and its zoom
/// point, and the flex (text-loupe passport, "Spec").
///
/// See also:
///
///  * `GlassTextLoupeBuilder`, which draws the loupe it moves.
///  * `GlassTextLoupe`, the loupe of iOS 27 it moves.
///  * [FlexSpec.loupeForSize], the spec of its flex.
final class TextLoupeMotion({super.clock}) extends Motion {
  /// Creates a closed loupe, stepped by [clock] ([MotionClock.instance]
  /// when null) when it is a root on screen.
  this {
    _loop = own(_TrackLoop(this));
  }

  /// The size of the open loupe: 115 x 85 points.
  static const Size size = Size(115, 85);

  /// The corner radius of the open loupe: half its height, a capsule.
  static const double radius = 42.5;

  /// How far above the caret's line the open loupe's center stands.
  static const double lift = 75;

  /// How many times larger the open loupe shows the text.
  static const double zoom = 1.25;

  /// How many times larger the loupe shows the text as it starts to open
  /// and when it has closed.
  static const double zoomOut = 0.125;

  /// The least space between the loupe and the left side of its bounds.
  static const double leftMargin = 8;

  /// The least space between the loupe and the right side of its bounds.
  static const double rightMargin = 16;

  /// How near the caret, horizontally, a model point opens the loupe on the
  /// caret rather than on itself.
  static const double caretReach = 10;

  static const Spring _openSpring = Spring.response(0.4);
  static const Spring _liftSpring = Spring.response(0.5, dampingRatio: 0.8);
  static const Spring _closeSpring = Spring.response(0.23);
  static const Spring _trackSpring = Spring.response(0.2, dampingRatio: 0.7);

  static final Spring _flexSpring = FlexSpec.loupeForSize(size).trackingSpring;

  /// How many times a second of motion time the goal moves.
  static const double _trackRate = 60;

  /// The share of the way to the model point the goal moves each step.
  static const double _trackShare = 0.3;

  /// The squared distance from the model point under which the goal stops.
  static final double _trackRest = math.pow(2, -23).toDouble();

  late final _morph = own(
    MotionValue<double>(0, converter: MotionConverter.opacity),
  );
  late final _rise = own(
    MotionValue<double>(0, converter: MotionConverter.length),
  );
  late final _center = own(
    MotionValue<Offset>(Offset.zero),
  );
  // The caret's rect the loupe opens out of and closes into: it moves on the
  // open or the close spring when the caret changes mid-morph, so the body
  // never jumps.
  late final _origin = own(MotionRect(Rect.zero));
  // The flex along each axis: what moves across the screen deforms the body
  // by _flexX, what moves up and down by _flexY, whose track runs along y
  // (its scaleX is the body's height, its scaleY the body's width).
  late final _flexX = LoupeDeformation(
    scaleX: own(_flexChannel(1, rest: MotionRest.scale(size.width))),
    scaleY: own(_flexChannel(1, rest: MotionRest.scale(size.height))),
    drift: own(_flexChannel(0, converter: MotionConverter.length)),
  );
  late final _flexY = LoupeDeformation(
    scaleX: own(_flexChannel(1, rest: MotionRest.scale(size.height))),
    scaleY: own(_flexChannel(1, rest: MotionRest.scale(size.width))),
    drift: own(_flexChannel(0, converter: MotionConverter.length)),
  );
  late final _TrackLoop _loop;

  Rect _bounds = Rect.largest;
  Rect _caret = Rect.zero;
  Offset _goal = Offset.zero;
  Offset _model = Offset.zero;
  Offset? _previousVisible;
  bool _open = false;

  static MotionValue<double> _flexChannel(
    double value, {
    MotionConverter<double> converter = MotionConverter.single,
    double? rest,
  }) => MotionValue<double>(
    value,
    spring: _flexSpring,
    converter: converter,
    restDistance: rest == null ? null : () => rest,
  );

  /// Whether the gesture that raised the loupe still holds it.
  bool get isOpen => _open;

  /// Whether the loupe shows at [t]: open, or closing and not yet at rest
  /// in the caret.
  bool isShownAt(double t) => _open || !_morph.settledAt(t);

  /// The point the loupe magnifies about: the goal while it is open, the
  /// model point, the given point's x on the caret's line, while it closes.
  Offset get zoomCenter => _open ? _goal : _model;

  /// Where [zoomCenter] shows at [t]: as far above it as the loupe has
  /// risen.
  Offset zoomCenterShownAt(double t) =>
      zoomCenter - Offset(0, _rise.valueAt(t));

  /// Opens the loupe at [t] out of the [caret]'s rect for the model point
  /// [point]'s x, in [bounds], the box it stands in; a loupe still closing
  /// turns back from where it is.
  void open(
    double t, {
    required Rect caret,
    required Offset point,
    required Rect bounds,
  }) {
    final fresh = !isShownAt(t);
    _bounds = bounds;
    if (fresh) {
      _origin.snap(t, caret);
    } else {
      _origin.retarget(
        t,
        caret,
        animation: const RectAnimation.all(_openSpring),
      );
    }
    _caret = caret;
    final onCaret = (point.dx - caret.center.dx).abs() < caretReach;
    _model = Offset(onCaret ? caret.center.dx : point.dx, caret.center.dy);
    if (fresh) {
      _goal = _aim;
      _center.snap(t, _goal);
      final start = _centerAt(t);
      _flexX.reset(t, start.dx);
      _flexY.reset(t, start.dy);
      _previousVisible = null;
    }
    _open = true;
    _morph.retarget(t, 1, spring: _openSpring);
    _rise.retarget(t, lift, spring: _liftSpring);
    _loop.wake(t);
    changed();
  }

  /// Tells the open loupe at [t] that the model point moved to [point]'s x
  /// and the caret to [caret]; a closed or closing loupe ignores it.
  void move(double t, {required Rect caret, required Offset point}) {
    if (!_open) return;
    _caret = caret;
    _model = Offset(point.dx, caret.center.dy);
    _loop.wake(t);
    changed();
  }

  /// Closes the loupe at [t] into the caret's rect.
  void close(double t) {
    if (!_open) return;
    _open = false;
    _origin.retarget(
      t,
      _caret,
      animation: const RectAnimation.all(_closeSpring),
    );
    _morph.retarget(t, 0, spring: _closeSpring);
    _rise.retarget(t, 0, spring: _closeSpring);
    _loop.wake(t);
    changed();
  }

  /// Where the loupe's body is at [t], in the coordinates of its bounds,
  /// before [scaleXAt] and [scaleYAt] scale it about its center.
  Rect bodyAt(double t) {
    final body = Size.lerp(_origin.valueAt(t).size, size, _morph.valueAt(t))!;
    final shift = Offset(
      _flexX.drift.valueAt(t) * scaleXAt(t),
      _flexY.drift.valueAt(t) * scaleYAt(t),
    );
    return Rect.fromCenter(
      center: _centerAt(t) + shift,
      width: body.width,
      height: body.height,
    );
  }

  /// How much the flex stretches the body across the screen at [t].
  double scaleXAt(double t) =>
      _flexX.scaleX.valueAt(t) + _flexY.scaleY.valueAt(t) - 1;

  /// How much the flex stretches the body up and down at [t].
  double scaleYAt(double t) =>
      _flexX.scaleY.valueAt(t) + _flexY.scaleX.valueAt(t) - 1;

  /// The corner radius of the body at [t].
  double radiusAt(double t) => lerpDouble(
    _origin.valueAt(t).shortestSide / 2,
    radius,
    _morph.valueAt(t),
  )!;

  /// How present the loupe is at [t], 0 gone to 1 fully there.
  double opacityAt(double t) => _morph.valueAt(t);

  /// How many times larger the loupe shows the text at [t].
  double zoomAt(double t) => lerpDouble(zoomOut, zoom, _morph.valueAt(t))!;

  // The model point held inside the bounds with the body around it.
  Offset get _aim {
    final low = _bounds.left + leftMargin + size.width / 2;
    final high = _bounds.right - rightMargin - size.width / 2;
    return Offset(
      low > high ? _bounds.center.dx : _model.dx.clamp(low, high),
      _model.dy,
    );
  }

  // Where the body's center stands at [t] before the flex shifts it.
  Offset _centerAt(double t) =>
      Offset.lerp(
        _origin.valueAt(t).center,
        _center.valueAt(t),
        _morph.valueAt(t),
      )! -
      Offset(0, _rise.valueAt(t));

  bool _step(double t) {
    final aim = _aim;
    _goal = Offset.lerp(_goal, aim, _trackShare)!;
    _center.retarget(t, _goal, spring: _trackSpring);
    final visible = _centerAt(t);
    final previous = _previousVisible ?? visible;
    _previousVisible = visible;
    _flexX.step(previous.dx, _loop.framePeriod);
    _flexY.step(previous.dy, _loop.framePeriod);
    final reduced = traits.reduceMotion;
    _flexX.retarget(t, size: size, reduced: reduced);
    _flexY.retarget(t, size: size.flipped, reduced: reduced);
    if ((_goal - aim).distanceSquared >= _trackRest || !_stillAt(t)) {
      return true;
    }
    _flexX.reset(t, visible.dx);
    _flexY.reset(t, visible.dy);
    return false;
  }

  bool _stillAt(double t) =>
      _center.restsAt(t) &&
      _rise.restsAt(t) &&
      _morph.restsAt(t) &&
      _origin.restsAt(t) &&
      _flexX.restsUndeformedAt(t) &&
      _flexY.restsUndeformedAt(t);
}

/// Moves the loupe's goal toward the point it heads for and steps its flex
/// sixty times a second of motion time, until the loupe is still.
final class _TrackLoop(final TextLoupeMotion _loupe) extends MotionLoop {
  this : super(frameRate: TextLoupeMotion._trackRate);

  @override
  bool step(double t) => _loupe._step(t);
}
