import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// A [TickerMode] that mutes [child]'s animations while no part of it is on
/// the screen, and lets them run again when it comes back.
///
/// UIKit: a view that pauses its display link in `didMoveToWindow`. Flutter:
/// `TickerMode`, set for you.
///
/// An animation that never ends, such as a pulse or a shimmer, asks for
/// frames for as long as it is in the tree. A list keeps its rows built for
/// some way past its edge, and a column keeps all of them, so it draws the
/// whole screen again, and the glass on it, for something no one sees. Put
/// this around it, above the widget whose state holds the controller:
///
/// ```dart
/// VisibleTickerMode(child: PulsingDot())
/// ```
///
/// [child] counts as off the screen where nothing paints it (past the edge of
/// a list, under a page that covers it, in an [Offstage], at an opacity of
/// zero) and where the clips over it or the edges of the window cut all of it
/// away. What lies over it does not count: under an opaque box it runs on.
///
/// Muted, an [AnimationController] keeps its time, and a motion of this
/// library is muted by the `MotionScope` that holds it under here, whoever
/// listens to it. The first two frames that show [child] again show it as it
/// left; from then on it is where it would be had it run all along.
///
/// [child] paints in a layer of its own, as under a [RepaintBoundary]: what
/// moves in it repaints nothing around it.
///
/// `MotionSymbol` and the widgets that move for long on their own, such as
/// `GlassActivityIndicator` and `GlassProgressView`, hold one already. Motion
/// that ends by itself, as a spring does, needs none.
///
/// See also:
///
///  * [TickerMode], which mutes a subtree when told to.
///  * `MotionVisibility`, which shows and hides a subtree.
class const VisibleTickerMode({
  /// The subtree whose animations run while it is on the screen.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Mutes the animations of [child] while it is off the screen.
  this;

  @override
  State<VisibleTickerMode> createState() => _VisibleTickerModeState();
}

class _VisibleTickerModeState() extends State<VisibleTickerMode> {
  var _visible = true;

  void _changed(bool visible) {
    if (mounted) setState(() => _visible = visible);
  }

  @override
  Widget build(BuildContext context) => _Watched(
    onChanged: _changed,
    child: TickerMode(enabled: _visible, child: widget.child),
  );
}

class const _Watched({
  required final ValueChanged<bool> onChanged,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWatched(onChanged);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderWatched).onChanged = onChanged;
}

/// Tells [onChanged], after the frame, when its layer comes on the screen or
/// leaves it.
class _RenderWatched(var ValueChanged<bool> onChanged) extends RenderProxyBox {
  bool _visible = true;
  bool _told = true;
  bool _telling = false;
  Layer? _watched;
  VoidCallback? _unwatch;
  RenderView? _view;

  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _tellAfterFrame();
  }

  @override
  void detach() {
    _view = null;
    super.detach();
  }

  @override
  void dispose() {
    _unwatch?.call();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!identical(layer, _watched)) {
      _unwatch?.call();
      _watched = layer;
      _unwatch = context.addCompositionCallback(_composited);
    }
    super.paint(context, offset);
  }

  // A parent that paints again takes the layer out and puts it back within
  // one frame, so only where it stands after the frame is told.
  void _composited(Layer layer) {
    _visible =
        layer.attached &&
        _isOnScreen(
          layer as ContainerLayer,
          Offset.zero & size,
          _view ??= _viewOver(this),
        );
    if (_visible != _told) _tellAfterFrame();
  }

  void _tellAfterFrame() {
    if (_telling) return;
    _telling = true;
    // After the frame: the scene says what shows only once it is composed,
    // and what is told draws nothing; it only stops and starts tickers.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _telling = false;
      if (!attached) return;
      if (_watched == null) _visible = false;
      if (_visible == _told) return;
      _told = _visible;
      // Dirty while it is out of the scene, it paints as it comes back,
      // rather than show what it drew when it left.
      if (!_visible) markNeedsPaint();
      onChanged(_visible);
    });
  }
}

/// Whether any of [object] is on the screen, as its layers stood in the last
/// frame: what [VisibleTickerMode] asks of its child, asked of any render
/// object in a debug build.
@internal
bool debugIsOnScreen(RenderObject object) {
  var boundary = object;
  while (!boundary.isRepaintBoundary) {
    final parent = boundary.parent;
    if (parent == null) return false;
    boundary = parent;
  }
  final rect = MatrixUtils.transformRect(
    object.getTransformTo(boundary),
    object.paintBounds,
  );
  // The layer of a view carries the transform the view has just applied.
  if (boundary is RenderView) {
    return rect.isEmpty || rect.overlaps(boundary.paintBounds);
  }
  final layer = boundary.debugLayer;
  return layer != null &&
      layer.attached &&
      _isOnScreen(layer, rect, _viewOver(object));
}

// Whether any of [rect], in the space of [layer], is in the scene of [view]:
// neither cut away by a clip over it nor past the view's edges. A box with no
// size stands for wherever it is.
bool _isOnScreen(ContainerLayer layer, Rect rect, RenderView? view) {
  if (rect.isEmpty) return true;
  var shown = rect;
  final toParent = Matrix4.identity();
  Layer at = layer;
  for (ContainerLayer? over = layer; over != null; over = over.parent) {
    toParent.setIdentity();
    over.applyTransform(at, toParent);
    shown = MatrixUtils.transformRect(toParent, shown);
    if (over.describeClipBounds() case final clip?) {
      shown = shown.intersect(clip);
      if (shown.isEmpty) return false;
    }
    at = over;
  }
  return view == null || !shown.intersect(view.paintBounds).isEmpty;
}

RenderView? _viewOver(RenderObject object) {
  RenderObject? over = object;
  while (over != null && over is! RenderView) {
    over = over.parent;
  }
  return over as RenderView?;
}
