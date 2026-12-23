import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';
import 'package:meta/meta.dart';

/// Where what a picture holds lies: `rects` in the coordinates of what
/// `boundary`, the layer of the repaint boundary around it, holds.
@internal
typedef PaintedInk = ({Layer boundary, List<Rect> rects});

/// What the render objects of a type paint of their own, beside their
/// children, which they paint in the order they visit them.
@internal
enum OwnPaint {
  /// Nothing.
  none,

  /// Something, but nothing before their children.
  over,

  /// Anything.
  any,
}

/// What lies in the picture that ends where a layer of glass begins, read
/// off the render objects that painted it.
///
/// A picture holds all a repaint boundary paints between two of its layers,
/// and its own bounds are the boundary's. The render objects say more: only
/// what comes before the glass, from the nearest thing with a layer of its own
/// on, painted into it.
@internal
final class PaintedInkWalk {
  /// Starts at [_glass], the render object [_cut] is the layer of or of the
  /// repaint boundary around it.
  PaintedInkWalk(this._glass, this._cut, this._layerOf, this._ownPaintOf);

  final RenderObject _glass;
  final Layer _cut;
  final Layer? Function(RenderObject object) _layerOf;
  final OwnPaint Function(Type type) _ownPaintOf;

  // The render objects a walk reads before it gives up: a row of a list holds
  // tens.
  static const int _most = 96;

  int _read = 0;
  bool _unsure = false;

  // Whether what was read last has a layer before the picture, which began
  // after it.
  bool _began = false;

  // What painted into the picture, each beside how many of [_steps] up the
  // coordinates it is in lie.
  final _ink = <(Rect, int)>[];

  // The place of each render object on the way up in its parent.
  final _steps = <Matrix4>[];

  /// The ink, or null where a render object the walk met may paint anywhere
  /// or under all it holds.
  PaintedInk? find() {
    var at = _glass;
    while (!identical(_layerOf(at), _cut)) {
      if (at.parent case final above?) {
        at = above;
      } else {
        return null;
      }
    }
    for (var above = at.parent; above != null; above = at.parent) {
      _steps.add(_placeOf(at, above));
      if (!_began) {
        if (_ownPaintOf(above.runtimeType) == OwnPaint.any) return null;
        final siblings = _childrenOf(above);
        final before = siblings.indexOf(at);
        _collectLast(above, siblings.take(before), Matrix4.identity());
        if (_unsure) return null;
      }
      if (above.isRepaintBoundary) {
        final boundary = _layerOf(above);
        return boundary == null
            ? null
            : (boundary: boundary, rects: _inkOfBoundary());
      }
      at = above;
    }
    return null;
  }

  List<Rect> _inkOfBoundary() {
    final toBoundary = Matrix4.identity();
    final placed = <Rect>[];
    var step = _steps.length;
    for (final (rect, at) in _ink.reversed) {
      while (step > at) {
        toBoundary.multiply(_steps[--step]);
      }
      placed.add(MatrixUtils.transformRect(toBoundary, rect));
    }
    return placed;
  }

  static List<RenderObject> _childrenOf(RenderObject object) {
    final children = <RenderObject>[];
    object.visitChildren(children.add);
    return children;
  }

  static Matrix4 _placeOf(RenderObject child, RenderObject parent) {
    final place = Matrix4.identity();
    // The layer of a view carries the transform the view applies.
    if (parent is! RenderView) parent.applyPaintTransform(child, place);
    return place;
  }

  // Reads the [children] of [parent] from the last back, to the one the
  // picture began after.
  void _collectLast(
    RenderObject parent,
    Iterable<RenderObject> children,
    Matrix4 place,
  ) {
    for (final child in children.toList().reversed) {
      if (!parent.paintsChild(child)) continue;
      final inner = place.clone();
      parent.applyPaintTransform(child, inner);
      _collect(child, inner);
      if (_unsure || _began) return;
    }
  }

  void _collect(RenderObject object, Matrix4 place) {
    if (++_read > _most) {
      _unsure = true;
      return;
    }
    final layered = identical(_layerOf(object)?.parent, _cut.parent);
    if (object.isRepaintBoundary) {
      _began = layered;
      if (!layered) _add(place, object.paintBounds);
      return;
    }
    // Glass lies in layers of its own.
    if (_ownPaintOf(object.runtimeType) != OwnPaint.none &&
        object is! TransformTrackingRenderObjectMixin) {
      final bounds = _boundsOf(object);
      if (bounds == null) {
        _unsure = true;
        return;
      }
      _add(place, bounds);
    }
    _collectLast(object, _childrenOf(object), place);
    _began |= layered;
  }

  void _add(Matrix4 place, Rect rect) =>
      _ink.add((MatrixUtils.transformRect(place, rect), _steps.length));

  // Where [object] paints of its own, or null where it may paint past its
  // bounds by more than it says.
  static Rect? _boundsOf(RenderObject object) {
    switch (object) {
      // A follower says where it draws once the scene is built, and a painter
      // of the app's may draw past its size.
      case RenderFollowerLayer() || RenderCustomPaint():
        return null;
      case RenderParagraph(:final textSize):
        return object.paintBounds.expandToInclude(Offset.zero & textSize);
      case RenderPhysicalModel(:final elevation) ||
              RenderPhysicalShape(:final elevation)
          when elevation > 0:
        return null;
      case RenderDecoratedBox(:final decoration):
        final shadows = switch (decoration) {
          BoxDecoration(:final boxShadow) => boxShadow,
          ShapeDecoration(:final shadows) => shadows,
          _ => null,
        };
        var bounds = object.paintBounds;
        for (final shadow in shadows ?? const <BoxShadow>[]) {
          bounds = bounds.expandToInclude(
            object.paintBounds
                .shift(shadow.offset)
                .inflate(shadow.spreadRadius + shadow.blurRadius),
          );
        }
        return bounds;
      default:
        return object.paintBounds;
    }
  }
}
