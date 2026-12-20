import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart' show PanVelocityTracker;
import 'package:apple_liquid_glass/src/motion_laws/navigation_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/zoom_frame.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show AxisDirection;
import 'package:meta/meta.dart';

/// The motion of UIKit's zoom transition into a pushed page
/// (`preferredTransition = .zoom` on a view controller pushed onto a
/// navigation controller).
///
/// The zooming container's center and width ride one spring and its height
/// another on the way in; a back-button pop returns all of them on UIKit's
/// zoom-out spring, a drag's dismissal on [ZoomPageTuning.dismissSpring]
/// and [ZoomPageTuning.dismissHeightSpring]. A finger holds the page where
/// [ZoomPageMotion.dragFrame] says and the page follows it on
/// [ZoomTuning.dragSpring]. The page's content is drawn
/// at its own size scaled by the container's width, from the container's
/// top; the source's look crossfades into it; the page underneath dims
/// and the container casts a shadow on it.
///
/// Fidelity: a value from another source says so on itself.
///
/// Fitted to an iPhone 16 Pro: the push's springs and crossfades
/// (navigation-pages passport, "Spec - push zoom"). Measured: the interactive
/// dismiss's recognition, progress, scale and release (navigation-pages
/// passport, "Zoom interactive dismiss: recognition, progress, scale,
/// release").
@internal
abstract final class ZoomPageTuning() {
  /// The spring the container's center and width travel on toward the
  /// page.
  static const Spring openSpring = Spring.response(0.317);

  /// The spring the container's height grows on toward the page.
  static const Spring openHeightSpring = Spring.response(
    0.406,
    dampingRatio: 0.925,
  );

  /// The spring the whole container travels on back into the source when the
  /// page is popped without a finger: iOS's zoom-out spring.
  ///
  /// Measured (sheets passport, "Spec - zoom from a source").
  static const Spring closeSpring = ZoomTuning.zoomOut;

  /// The spring the container's center and width travel on back into the
  /// source after a drag dismissed the page.
  ///
  /// Fitted to device drags (navigation-pages passport, "Spec - push zoom").
  static const Spring dismissSpring = Spring.response(
    0.45,
    dampingRatio: 0.81,
  );

  /// The spring the container's height shrinks on after a drag dismissed
  /// the page.
  ///
  /// Fitted to device drags (navigation-pages passport, "Spec - push zoom").
  static const Spring dismissHeightSpring = Spring.response(
    0.33,
    dampingRatio: 0.98,
  );

  /// The spring the source's look crossfades into the page's content on,
  /// critically damped, after [openFadeDelay].
  static const Spring openFadeSpring = Spring.response(0.156);

  /// Seconds the crossfade waits after the container starts to grow.
  static const double openFadeDelay = 0.01;

  /// The spring the page's content crossfades back into the source's look
  /// on, critically damped.
  static const Spring closeFadeSpring = Spring.response(0.191);

  /// The spring the dimming rises on: UIKit's zoom-in spring.
  ///
  /// Measured (sheets passport, "Spec - zoom from a source").
  static const Spring openDimmingSpring = ZoomTuning.zoomIn;

  /// The spring the dimming falls on: UIKit's zoom-out spring.
  ///
  /// Measured (sheets passport, "Spec - zoom from a source").
  static const Spring closeDimmingSpring = ZoomTuning.zoomOut;

  /// The spring the dimming falls on, and the page underneath comes back
  /// on, after a drag dismissed the page: critically damped, response 0.4.
  ///
  /// Measured.
  static const Spring dismissDimmingSpring = Spring.response(0.4);

  /// The springs the page fades in and out on in place under Reduce Motion,
  /// with no container, dimming or receding page underneath: UIKit's zoom-in
  /// and zoom-out springs.
  ///
  /// Measured (sheets passport, "Spec - zoom from a source").
  static const Spring reducedOpenSpring = ZoomTuning.zoomIn;
  static const Spring reducedCloseSpring = ZoomTuning.zoomOut;

  /// How far, in radians, a drag may lean off straight down, or off level
  /// toward the trailing edge and down, and still move the page: 22.5 degrees,
  /// as on iOS.
  ///
  /// Drags up, up and toward the trailing edge, or toward the leading edge
  /// never do.
  static const double dragAngle = math.pi / 8;

  /// How much farther than [panSlop], in points, a drag outside the
  /// [dragAngle] cones may still turn into them before it gives up: UIKit's
  /// hysteresis padding, 15.
  static const double dragAnglePadding = 15;

  /// The finger travel, in points, past which a drag takes the page, and which
  /// comes out of each axis of its translation when it does: the pan slop of
  /// iOS, 10.
  ///
  /// The drag then counts along the axis it leaned on most, its other component
  /// starting from 0.
  static const double panSlop = 10;

  /// The projected translation past which a pan from the leading edge dismisses
  /// the page: 200 points, measured from where the pan began.
  static const double edgeDismissThreshold = 200;

  /// The pinch scale under which a released pinch dismisses the page.
  static const double pinchDismissScale = 0.5;

  /// How far down, in points, the point between the pinching fingers may move
  /// before a released pinch dismisses the page whatever its scale (a pinch's
  /// threshold, at no speed).
  static const double pinchDismissDrop = 200;

  /// The scale a pinch shows at least before it resists: the minimum pinch
  /// scale of iOS 27.
  static const double pinchMinimumScale = 0.25;

  /// How far below [pinchMinimumScale] a pinch can ever show the page.
  static const double pinchStretchBelow = 0.1;

  /// How far above full size a pinch can ever show the page.
  static const double pinchStretchAbove = 0.75;
}

/// The zoom of a pushed page out of its source and back, in the page's
/// coordinates.
///
/// The container is four quantities in points - its center, width and
/// height - each a spring of its own. [open] puts it on the source and
/// [start] sends it to the page; [leave] sends it back into the source,
/// carrying each one's velocity, so a reversal is continuous. While a
/// finger drags the page ([dragStart] or [edgePanStart], [dragUpdate]) or
/// two fingers pinch it ([pinchStart], [pinchUpdate]), the container heads
/// for the frame the fingers hold ([dragFrame], [pinchFrame]) on
/// [ZoomTuning.dragSpring] at every move; [dragEnd] either returns the
/// page or reports a dismissal, after which the shell pops the page and
/// [leave] starts from where the page is shown, at rest.
///
/// It rests within [MotionRest.length] for the frame and
/// [MotionRest.opacity] for the crossfade and the dimming (NEAR).
///
/// Fidelity: a drag holds the frame iOS 27.2 draws, to 0.01 points on the
/// simulator and 0.3 points of where it rests on the device. NEAR:
/// - the springs move the drawn width and height, where iOS springs the
///   scale and the cut height apart: a slow simulator drag replays within
///   half a point;
/// - where the finger stops, the simulator lands the scale within a frame
///   and the position on the spring; here both settle on the spring, 0.5
///   points off for two frames;
/// - the tracking spring's retarget impulse is unknown and 0 here, with
///   which that drag replays within half a point;
/// - a pan from the edge begins 15 points in and counts from the touch
///   before, as the navigation's edge pan does; its own rule is unknown;
/// - a drag that began only after another gesture let the touch go counts
///   from where it began ([dragUpdate]'s `begin`); which gestures hold the
///   zoom's drag back on iOS is unknown, so the page's own drag never waits;
/// - on slow device drags the page trails the device by up to 5.3 points
///   (rms);
/// - a release turns the page back from the frame shown, at rest, which a
///   device flick strays from by about 41 points (rms).
///
/// See also:
///
///  * [ZoomPageTuning], the springs and thresholds it runs.
///  * [PageSlideMotion], the sliding transition.
final class ZoomPageMotion({
  Rect page = Rect.zero,

  /// Whether the page grows out of a context menu's preview, as iOS commits a
  /// tapped preview into the page it opens: the container's size and corners
  /// move on a spring of 0.5 s and damping 0.7, as UIKit solves it (mass 1,
  /// stiffness 387.2746, damping 27.551), that starts at 15 times its
  /// distance a second, its center and the page's fade on a critically damped
  /// 0.35 s spring; the preview fades out over the first 0.14 s, and the screen
  /// behind gives way to the page's background from 0.105 s to 0.245 s.
  ///
  /// Both the preview and the page fill the container, centered. Once the page
  /// is in, it leaves as a zooming page does.
  ///
  /// Measured (context-menu passport, "Preview commit animation").
  final bool commits = false,
  super.clock,
}) extends PageMotion with Sourced {
  /// Creates a motion for a page filling [page], in global coordinates.
  this : _origin = page.topLeft, _size = page.size;

  static const _commitSize = Spring.mass(stiffness: 387.2746, damping: 27.551);
  static final _commitMove = Spring.settling(duration: 0.35, dampingRatio: 1);
  static const double _commitKick = 15;
  static const _commitLook = TimingCurve(duration: 0.14, curve: Curves.linear);
  static const _commitBackdrop = TimingCurve(
    duration: 0.14,
    curve: Curves.linear,
  );
  static const double _commitBackdropDelay = 0.105;

  // Whether the page is in its commit: from the start until it leaves.
  bool get _committing => commits && !_left;
  bool _left = false;

  /// The radius of the display's corners, which the container's corners
  /// turn into.
  double displayRadius = SheetTuning.fallbackDisplayRadius;

  late final _cx = own(
    MotionValue<double>(
      0,
      spring: ZoomPageTuning.openSpring,
      converter: MotionConverter.length,
    ),
  );
  late final _cy = own(
    MotionValue<double>(
      0,
      spring: ZoomPageTuning.openSpring,
      converter: MotionConverter.length,
    ),
  );
  late final _w = own(
    MotionValue<double>(
      0,
      spring: ZoomPageTuning.openSpring,
      converter: MotionConverter.length,
    ),
  );
  late final _h = own(
    MotionValue<double>(
      0,
      spring: ZoomPageTuning.openHeightSpring,
      converter: MotionConverter.length,
    ),
  );
  late final _fade = own(
    MotionValue<double>(
      1,
      spring: ZoomPageTuning.openFadeSpring,
      converter: MotionConverter.opacity,
    ),
  );
  late final _dim = own(
    MotionValue<double>(
      1,
      spring: ZoomPageTuning.openDimmingSpring,
      converter: MotionConverter.opacity,
    ),
  );
  late final _look = own(
    MotionValue<double>(1, converter: MotionConverter.opacity),
  );
  final Offset _origin;
  Size _size;
  bool _shown = false;
  bool _started = false;
  bool _leavesAfterPush = false;
  // Under Reduce Motion the page fades in place, without a finger.
  bool _inPlace = false;
  // Whether the push runs under Reduce Motion: read as it commits, where the
  // source's lease reads [hidesSource].
  bool _reduced = false;
  Rect _source = Rect.zero;
  double _sourceRadius = 0;
  // Where the fingers touched the page, null while none drags it.
  Offset? _dragFrom;
  Offset _finger = Offset.zero;
  // Whether the drag has begun: past the slop or the edge's hysteresis, or
  // at a pinch's first move.
  bool _began = false;
  // Where the drag began, the point the page shrinks about.
  Offset _anchor = Offset.zero;
  // The translation the drag had when it began.
  Offset _held = Offset.zero;
  // Whether a move has sent the page toward the fingers since the drag
  // began: the later ones track.
  bool _followed = false;
  // The direction of the drag toward the dismissal.
  AxisDirection _direction = AxisDirection.down;
  // Where a pan from the leading edge measures its translation from.
  Offset? _edgeFrom;
  // The scale of a pinch, null while a finger drags.
  double? _pinch;
  // The velocity UIKit's pan releases at, from each move that changes the
  // finger's place.
  PanVelocityTracker _pan = PanVelocityTracker();

  Rect get _page => Offset.zero & _size;

  /// Whether a finger drags the page.
  bool get isDragging => _dragFrom != null;

  /// The source frame the motion zooms out of and back into.
  Rect get source => _source;

  @override
  bool get isShown => _shown;

  /// Whether a finger may take the page now.
  bool get takesDrag => _shown && presence == PresenceStatus.shown;

  @override
  bool get holds =>
      _dragFrom != null || (_shown && !_started) || _leavesAfterPush;

  @override
  bool get awaitsStart => !_started && (_shown || _leavesAfterPush);

  @override
  PresenceStatus get presence =>
      PresenceStatus.of(shown: _shown, settled: isSettled);

  @override
  double get progress => _inPlace ? fade : reach;

  @override
  bool get hidesSource => !traits.reduceMotion;

  /// The source is at [geometry] at [t]: a page zooming back into it is
  /// drawn moved along with it as far as it has shrunk into it
  /// ([ZoomFrame.carried]), and heads to a size it takes.
  @override
  void sourceMoved(double t, SourceGeometry? geometry) {
    if (geometry == null) return;
    advance(t);
    _source = geometry.rect.shift(-_origin);
    final radius = geometry.borderRadius.topLeft.x;
    if (radius != _sourceRadius) {
      _sourceRadius = radius;
      changed();
    }
    if (_dragFrom != null || _inPlace) return;
    if (!_started) {
      _set(t, _source);
    } else if (!_shown && !_leavesAfterPush) {
      _retarget(
        t,
        Rect.fromCenter(
          center: (_closeSource ?? _source).center,
          width: _source.width,
          height: _source.height,
        ),
      );
    }
  }

  // Where the source stood as the zoom back into it began: what the page
  // heads to, drawn moved along with the source since.
  Rect? _closeSource;

  /// The page takes [size] from time [t]: a page at rest takes it at once,
  /// as a laid-out page does, and one on its way heads to it.
  void resize(double t, Size size) {
    if (size == _size) return;
    advance(t);
    _size = size;
    if (_dragFrom != null) return;
    if (_inPlace || (_started && presence == PresenceStatus.shown)) {
      _set(t, _page);
    } else if ((_shown || _leavesAfterPush) && _started) {
      _retarget(t, _page);
    }
  }

  /// Puts the container on the source at time [t], to zoom out of it once
  /// [start] runs.
  @override
  void open(double t) {
    advance(t);
    _reduced = traits.reduceMotion;
    _shown = true;
    _started = false;
    _closeSource = null;
    changed();
    _set(t, _source);
    _fade.snap(t, 0);
    _dim.snap(t, 0);
    _look.snap(t, 1);
  }

  /// Zooms out of the source into the page from time [t].
  @override
  void start(double t) {
    advance(t);
    if (!awaitsStart) return;
    _started = true;
    _open(t);
    _queueLeave();
  }

  void _open(double t) {
    if (commits) return _commit(t);
    if (_reduced) {
      _inPlace = true;
      _set(t, _page);
      _fade.retarget(t, 1, spring: ZoomPageTuning.reducedOpenSpring);
      return;
    }
    _zoomTo(
      t,
      _page,
      ZoomPageTuning.openSpring,
      height: ZoomPageTuning.openHeightSpring,
    );
    _dim.retarget(t, 1, spring: ZoomPageTuning.openDimmingSpring);
    _fade.retarget(
      t,
      1,
      spring: ZoomPageTuning.openFadeSpring,
      delay: ZoomPageTuning.openFadeDelay,
    );
  }

  void _commit(double t) {
    final page = _page;
    _cx.retarget(t, page.center.dx, spring: _commitMove);
    _cy.retarget(t, page.center.dy, spring: _commitMove);
    for (final (value, to) in [(_w, page.width), (_h, page.height)]) {
      value.setVelocity(t, _commitKick * (to - value.valueAt(t)));
      value.retarget(t, to, spring: _commitSize);
    }
    _fade.retarget(t, 1, spring: _commitMove);
    _look.animate(t, 0, animation: _commitLook);
    _dim.animate(
      t,
      1,
      animation: _commitBackdrop,
      delay: _commitBackdropDelay,
    );
  }

  @override
  void showInPlace(double t) {
    advance(t);
    _started = true;
    _set(t, _page);
    _fade.snap(t, 1);
    _dim.snap(t, 1);
    _leaveIfQueued(t);
  }

  // A leave that waited for the push begins at [t].
  void _leaveIfQueued(double t) {
    if (!_leavesAfterPush) return;
    _leavesAfterPush = false;
    leaveAfterPush(t);
  }

  // The leave a pop before the push's first frame asked for, at the end of
  // the push, once that end is known: a delayed part's is not until it
  // starts.
  void _queueLeave() {
    if (!_leavesAfterPush || !_started || isScheduled(#leaveAfterPush)) {
      return;
    }
    var end = double.negativeInfinity;
    for (final part in [_cx, _cy, _w, _h, _fade, _dim, _look]) {
      // Read, a part takes the delayed change that came due.
      part.valueAt(now);
      final rest = part.restTime();
      if (rest == null) return;
      end = math.max(end, rest);
    }
    at(end, _leaveIfQueued, slot: #leaveAfterPush);
  }

  @override
  void didAdvance(double t) => _queueLeave();

  /// Zooms back into the source from time [t].
  ///
  /// After a drag the container starts from where the page is shown, at rest,
  /// without the finger's speed, and rides [ZoomPageTuning.dismissSpring] and
  /// [ZoomPageTuning.dismissHeightSpring]; otherwise
  /// [ZoomPageTuning.closeSpring].
  ///
  /// Measured on a device: the start at rest after a drag (navigation-pages
  /// passport, "Spec - push zoom").
  @override
  bool leave(double t) {
    advance(t);
    if (awaitsStart || _leavesAfterPush) {
      _shown = false;
      _leavesAfterPush = true;
      changed();
      return true;
    }
    final from = _dragFrom;
    if (from != null) {
      _set(t, rect);
      _dragFrom = null;
    }
    _shown = false;
    _started = true;
    _left = true;
    if (_inPlace && from == null) {
      _fade.retarget(t, 0, spring: ZoomPageTuning.reducedCloseSpring);
      return true;
    }
    _inPlace = false;
    _closeSource = _source;
    if (from == null) {
      _zoomTo(t, _source, ZoomPageTuning.closeSpring);
    } else {
      _zoomTo(
        t,
        _source,
        ZoomPageTuning.dismissSpring,
        height: ZoomPageTuning.dismissHeightSpring,
      );
    }
    _fade.retarget(t, 0, spring: ZoomPageTuning.closeFadeSpring);
    _dim.retarget(
      t,
      0,
      spring: from == null
          ? ZoomPageTuning.closeDimmingSpring
          : ZoomPageTuning.dismissDimmingSpring,
    );
    return true;
  }

  void _retarget(double t, Rect to) {
    if (_cx.target != to.center.dx) _cx.retarget(t, to.center.dx);
    if (_cy.target != to.center.dy) _cy.retarget(t, to.center.dy);
    if (_w.target != to.width) _w.retarget(t, to.width);
    if (_h.target != to.height) _h.retarget(t, to.height);
  }

  /// A finger touched the page at [position] at time [t]; it takes the page
  /// once [dragUpdate] carries it past [ZoomPageTuning.panSlop].
  void dragStart(double t, Offset position) {
    advance(t);
    _dragFrom = position;
    _finger = position;
    _began = false;
    _followed = false;
    _held = Offset.zero;
    _anchor = position;
    _direction = AxisDirection.down;
    _pan = PanVelocityTracker()..addPosition(t, position);
    _edgeFrom = null;
    _pinch = null;
    changed();
  }

  /// A finger that touched the page's leading edge at [position] at time
  /// [t] drags it toward the trailing side of [textDirection] once
  /// [dragUpdate] carries it [NavigationPopMotion.edgeHysteresis] inward,
  /// counting the translation from [from], the touch before the one that
  /// begins the pan, as the navigation's edge pan does; [dragEnd] weighs it
  /// against [ZoomPageTuning.edgeDismissThreshold].
  void edgePanStart(
    double t,
    Offset position, {
    required Offset from,
    required TextDirection textDirection,
  }) {
    dragStart(t, position);
    _edgeFrom = from;
    _direction = textDirection == TextDirection.rtl
        ? AxisDirection.left
        : AxisDirection.right;
  }

  /// Two fingers began to pinch the page in about [focal], the point
  /// between them, at time [t].
  void pinchStart(double t, Offset focal) {
    dragStart(t, focal);
    _pinch = 1;
  }

  /// The pinching fingers stand [scale] times as far apart as when they began,
  /// about [focal], at time [t].
  ///
  /// The first move begins the pinch and leaves the page where it is; each
  /// later one sends the page toward [pinchFrame] on
  /// [ZoomTuning.dragSpring].
  void pinchUpdate(double t, double scale, Offset focal) {
    advance(t);
    final from = _dragFrom;
    if (from == null || _pinch == null) return;
    _pinch = scale;
    _finger = focal;
    if (!_began) {
      _began = true;
      return;
    }
    _follow(t, pinchFrame(_page, from, scale, focal - from));
  }

  /// The dragging finger is at [position] at time [t].
  ///
  /// The move that carries a finger past [ZoomPageTuning.panSlop] (or a
  /// pan from the edge past [NavigationPopMotion.edgeHysteresis]) begins
  /// the drag and leaves the page where it is; each later one sends the
  /// page toward [dragFrame] on [ZoomTuning.dragSpring]. With [begin], a
  /// drag that has not begun yet begins here whatever its travel and counts
  /// its translation from [position], as UIKit's pan does when its start
  /// waited on another gesture.
  void dragUpdate(double t, Offset position, {bool begin = false}) {
    advance(t);
    final from = _dragFrom;
    if (from == null || _pinch != null) return;
    if (position != _finger) _pan.addPosition(t, position);
    _finger = position;
    if (!_began) {
      _begin(position - from, begin: begin);
      return;
    }
    _follow(t, dragFrame(_page, _anchor, _translation, direction: _direction));
  }

  void _begin(Offset travel, {required bool begin}) {
    final edge = _edgeFrom;
    if (edge != null) {
      if (!begin && _along(travel) <= NavigationPopMotion.edgeHysteresis) {
        return;
      }
      _held = _finger - edge;
    } else {
      if (!begin && travel.distance <= ZoomPageTuning.panSlop) return;
      final vertical = travel.dy.abs() >= travel.dx.abs();
      _direction = vertical
          ? AxisDirection.down
          : travel.dx < 0
          ? AxisDirection.left
          : AxisDirection.right;
      double slopped(double c) => c > 0
          ? math.max(0, c - ZoomPageTuning.panSlop)
          : math.min(0, c + ZoomPageTuning.panSlop);
      _held = begin
          ? Offset.zero
          : vertical
          ? Offset(0, slopped(travel.dy))
          : Offset(slopped(travel.dx), 0);
    }
    _began = true;
    _anchor = _finger;
  }

  Offset get _translation => _finger - _anchor + _held;

  double _along(Offset v) => switch (_direction) {
    AxisDirection.left => -v.dx,
    AxisDirection.right => v.dx,
    _ => v.dy,
  };

  void _follow(double t, Rect to) {
    final tracking = _followed;
    _followed = true;
    for (final (value, target) in [
      (_cx, to.center.dx),
      (_cy, to.center.dy),
      (_w, to.width),
      (_h, to.height),
    ]) {
      value.retarget(
        t,
        target,
        spring: ZoomTuning.dragSpring,
        tracking: tracking,
      );
    }
  }

  /// The fingers left the page at time [t]; returns whether the page zooms back
  /// into its source (the shell then pops the page and [leave] runs) or returns
  /// to full screen.
  ///
  /// A drag dismisses as [ZoomTuning.dismissThreshold] says, a pan from the
  /// edge as [ZoomPageTuning.edgeDismissThreshold], and a pinch as
  /// [ZoomPageTuning.pinchDismissScale] and [ZoomPageTuning.pinchDismissDrop]
  /// say.
  bool dragEnd(double t) {
    advance(t);
    final from = _dragFrom;
    if (from == null) return false;
    final velocity = _along(_pan.velocity);
    final dismisses = switch (_pinch) {
      final scale? =>
        scale < ZoomPageTuning.pinchDismissScale ||
            (_finger - from).dy > ZoomPageTuning.pinchDismissDrop,
      null =>
        _began &&
            Projection.fast.exitFor(
                  _along(_translation),
                  velocity,
                  _edgeFrom == null ? _dismissals : _edgeDismissals,
                ) !=
                null,
    };
    if (dismisses) return true;
    stay(t);
    return false;
  }

  static const _dismissals = [
    ProjectionExit(threshold: ZoomTuning.dismissThreshold),
  ];
  static const _edgeDismissals = [
    ProjectionExit(threshold: ZoomPageTuning.edgeDismissThreshold),
  ];

  /// Returns the page to full screen from time [t]: the finger let go
  /// short of a dismissal, or the dismissal it asked for was refused.
  void stay(double t) {
    advance(t);
    _dragFrom = null;
    _pinch = null;
    _edgeFrom = null;
    _zoomTo(t, _page, ZoomTuning.returnSpring);
  }

  void _zoomTo(double t, Rect to, Spring spring, {Spring? height}) {
    _cx.retarget(t, to.center.dx, spring: spring);
    _cy.retarget(t, to.center.dy, spring: spring);
    _w.retarget(t, to.width, spring: spring);
    _h.retarget(t, to.height, spring: height ?? spring);
  }

  bool _pastSlop(Offset delta) => delta.distance > ZoomPageTuning.panSlop;

  /// Whether the page follows a finger that has travelled [delta] since
  /// the touch: null while the travel is within [ZoomPageTuning.panSlop],
  /// then true once it heads down or toward the trailing edge of
  /// [textDirection] within [ZoomPageTuning.dragAngle], and false once it has
  /// gone [ZoomPageTuning.dragAnglePadding] farther outside those cones.
  bool? allowsDrag(
    Offset delta, {
    TextDirection textDirection = TextDirection.ltr,
  }) {
    if (!_pastSlop(delta)) return null;
    final along = textDirection == TextDirection.rtl ? -delta.dx : delta.dx;
    final limit = math.cos(ZoomPageTuning.dragAngle) * delta.distance;
    if (delta.dy >= limit || (along >= limit && delta.dy >= 0)) return true;
    final waits =
        delta.distance <=
        ZoomPageTuning.panSlop + ZoomPageTuning.dragAnglePadding;
    return waits ? null : false;
  }

  /// The page held by a drag toward [direction] (down, or sideways right or
  /// left) that began at [anchor] and has moved by [translation], its slop
  /// taken out.
  ///
  /// Along the drag the translation runs freely up to
  /// [ZoomTuning.dragReach] of the page's height (its width, sideways)
  /// and on a rubber band past it, as wide as the page's shorter side; it
  /// runs on that band at once backwards and across. The page shrinks
  /// uniformly by 0.4 per reach of travel about [anchor] and moves with the
  /// translation. Dragged down, a page taller than wide whose bottom would
  /// pass the page's bottom is cut from below instead, by a band that keeps
  /// at least half its height, and its bottom stays near the page's bottom
  /// while its top follows the finger; its content stays at the top.
  Rect dragFrame(
    Rect page,
    Offset anchor,
    Offset translation, {
    AxisDirection direction = AxisDirection.down,
  }) => ZoomFrame.dragFrame(page, anchor, translation, direction: direction);

  /// The page pinched by fingers that began about [from] and stand [scale]
  /// times as far apart about [from] plus [delta]: it shows the scale held
  /// inside [ZoomPageTuning.pinchMinimumScale] and full size by UIKit's rubber
  /// band, [ZoomPageTuning.pinchStretchBelow] and
  /// [ZoomPageTuning.pinchStretchAbove] past them (iOS's pinch also turns the
  /// page with the fingers, which this does not), about the point between the
  /// fingers, which it follows.
  Rect pinchFrame(Rect page, Offset from, double scale, Offset delta) {
    const low = ZoomPageTuning.pinchMinimumScale;
    final shown = scale < low
        ? const RubberBand(
            low,
            double.infinity,
            dimension: ZoomPageTuning.pinchStretchBelow,
          ).apply(scale)
        : const RubberBand(
            double.negativeInfinity,
            1,
            dimension: ZoomPageTuning.pinchStretchAbove,
          ).apply(scale);
    return Rect.fromCenter(
      center: from + delta + (page.center - from) * shown,
      width: page.width * shown,
      height: page.height * shown,
    );
  }

  void _set(double t, Rect r) {
    _cx.snap(t, r.center.dx);
    _cy.snap(t, r.center.dy);
    _w.snap(t, r.width);
    _h.snap(t, r.height);
  }

  /// The container's frame.
  Rect get rect {
    final at = Rect.fromCenter(
      center: Offset(_cx.valueAt(now), _cy.valueAt(now)),
      width: math.max(0, _w.valueAt(now)),
      height: math.max(0, _h.valueAt(now)),
    );
    return switch (_closeSource) {
      final from? => at.shift(ZoomFrame.carried(at, from, _source, _size)),
      null => at,
    };
  }

  /// How far the container's frame has come from the source toward the
  /// page: the mean of its width's and its height's share, 0
  /// at the source and 1 at the page.
  double get reach => ZoomFrame.reach(rect, _source.size, _page.size);

  /// The container's corner radius, from the source's to [displayRadius]
  /// by [reach].
  ///
  /// NEAR: 0.6 points off the device along its pushes.
  double get radius => ZoomFrame.radius(_sourceRadius, displayRadius, reach);

  /// Where the page's content is drawn in the container, as a uniform
  /// scale and the shift of its top left: the container's width over the
  /// page's, from the container's top; filling the container, centered,
  /// while the page commits.
  ZoomPlacement get contentPlacement => _placed(_size);

  /// Where the source's look is drawn in the container, as
  /// [contentPlacement] is.
  ZoomPlacement get lookPlacement => _placed(_source.size);

  ZoomPlacement _placed(Size size) {
    final r = rect;
    if (!_committing || size.width <= 0 || size.height <= 0) {
      return ZoomFrame.placement(r, size);
    }
    final scale = math.max(r.width / size.width, r.height / size.height);
    return ZoomPlacement(
      scale: scale,
      shift: Offset(
        (r.width - size.width * scale) / 2,
        (r.height - size.height * scale) / 2,
      ),
    );
  }

  /// The opacity of the page's content.
  double get fade => _fade.valueAt(now).clamp(0.0, 1.0);

  /// The opacity of the source's look: one minus [fade], and its own fade
  /// while the page commits.
  double get lookOpacity => _inPlace
      ? 0
      : _committing
      ? _look.valueAt(now).clamp(0.0, 1.0)
      : 1 - fade;

  /// Whether what lies under the container is the screen giving way to the
  /// page's background, as while the page commits, rather than a dimming.
  bool get coversBackdrop => _committing;

  /// The fraction of the dimming and of the shadow, or of the backdrop's
  /// cover while the page commits.
  double get dimming => _dim.valueAt(now).clamp(0.0, 1.0);

  // The page underneath recedes with the dimming, as iOS moves both on the
  // transition's progress.
  @override
  double get recede => dimming;
}
