import 'package:apple_liquid_glass/src/motion/widgets/matched_identity.dart'
    show movedWithScroll;
import 'package:apple_liquid_glass/src/motion/widgets/scroll.dart';
import 'package:flutter/rendering.dart';
import 'package:meta/meta.dart' show protected;

/// A box that knows where it was presented: each paint keeps the transform
/// from the box to its nearest repaint boundary and the box's size, and
/// [lastPresented] puts them on screen.
///
/// Mix it into a render object that moves from where it was drawn, as a
/// `Matched` participant flies from where the one before it was presented,
/// or that compares this frame's layout with where it stood. It costs a
/// walk to the nearest repaint boundary at each paint of the box, and
/// nothing in a frame the box does not paint.
///
/// [lastPresented] is the transform to the nearest repaint boundary as the
/// box last painted, times that boundary's transform now, read when it is
/// asked. A move of the box inside its boundary is not in the answer until
/// the box paints again; a move of the boundary is, at once. So the answer
/// is where the box stood as the last frame ended only while its boundary
/// has not moved since: a boundary that this frame's layout moved carries
/// the answer with it. Where the boundary is a scroll view, the answer also
/// follows its scroll since that paint, for a box that rode its scroll
/// between its last two paints, as a row of a list does and a header the
/// scroll view pins does not. A box whose boundary left the tree answers
/// from that boundary's layer, which holds the last frame until the
/// boundary is disposed, and so does one whose boundary this frame's build
/// moved under parents that are not laid out yet.
///
/// A box that a parent can move without painting it, or whose [paint] does
/// not call super, calls [capturePresented] itself.
///
/// ```dart
/// class RenderSlide(final ValueChanged<Offset> _moved) extends RenderProxyBox
///     with MotionResolveHost, RenderLastPresented {
///   @override
///   void performLayout() {
///     super.performLayout();
///     scheduleResolve();
///   }
///
///   @override
///   void resolve() {
///     final stood = lastPresented();
///     if (stood != null) _moved(stood.topLeft - localToGlobal(Offset.zero));
///   }
/// }
/// ```
///
/// See also:
///
///  * `Matched`, whose participants fly from where the last one was
///    presented.
///  * `MotionResolveHost`, where a render object places what was just laid
///    out, and can compare it with [lastPresented].
mixin RenderLastPresented on RenderBox {
  RenderObject? _boundary;
  Matrix4? _toBoundary;
  Size _presentedSize = Size.zero;

  // How far the boundary had scrolled its content at the last capture, where
  // it is a scroll view, and whether the box moved with that scroll between
  // its last two captures, as one pinned in a header does not.
  Offset _boundaryScrolled = Offset.zero;
  bool _followsBoundary = true;

  /// Where the box was presented at its last paint, in global coordinates:
  /// its place in its nearest repaint boundary and its size as it last
  /// painted, under that boundary's transform now.
  ///
  /// Null before the first paint, and once the boundary the box left the
  /// tree with is disposed.
  Rect? lastPresented() {
    final boundary = _boundary;
    final toBoundary = _toBoundary;
    if (boundary == null || toBoundary == null) return null;
    final stands = boundary.attached && _laidOut(boundary);
    final global = stands
        ? boundary.getTransformTo(null)
        : _layerTransform(boundary);
    if (global == null) return null;
    global.multiply(toBoundary);
    // The boundary's transform is current for the scroll views above it,
    // but the transform to it holds its own scroll as the box last painted.
    final scrolled = stands && _followsBoundary
        ? _ownScroll(boundary) - _boundaryScrolled
        : Offset.zero;
    return MatrixUtils.transformRect(
      global,
      Offset.zero & _presentedSize,
    ).shift(-scrolled);
  }

  /// Keeps the box's place in its nearest repaint boundary and its size as
  /// what [lastPresented] answers from, as each paint does.
  ///
  /// For a box that a parent can move without painting it, as one that is a
  /// repaint boundary itself, and for a [paint] that does not call super.
  /// Call it once the box is laid out.
  @protected
  void capturePresented() {
    final path = <RenderObject>[this];
    RenderObject node = this;
    do {
      final parent = node.parent;
      if (parent == null) {
        _boundary = null;
        _toBoundary = null;
        return;
      }
      path.add(parent);
      node = parent;
    } while (!node.isRepaintBoundary);
    final transform = Matrix4.identity();
    for (var i = path.length - 1; i > 0; i--) {
      // The root's own transform takes logical points to the device's, which
      // global geometry leaves out, as getTransformTo(null) does.
      if (path[i].parent == null) continue;
      path[i].applyPaintTransform(path[i - 1], transform);
    }
    final scrolled = _ownScroll(node);
    final was = _toBoundary;
    final by = scrolled - _boundaryScrolled;
    if (identical(node, _boundary) && was != null && by != Offset.zero) {
      final moved =
          MatrixUtils.transformPoint(transform, Offset.zero) -
          MatrixUtils.transformPoint(was, Offset.zero);
      _followsBoundary = movedWithScroll(moved, by);
    }
    _boundary = node;
    _toBoundary = transform;
    _presentedSize = size;
    _boundaryScrolled = scrolled;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    capturePresented();
    super.paint(context, offset);
  }

  // How far [boundary] scrolls its content, where it is a scroll view, as
  // the transform to it from a box it paints holds it.
  static Offset _ownScroll(RenderObject boundary) =>
      boundary is RenderViewportBase
      ? scrollOffsetOf(boundary, ancestor: boundary.parent)
      : Offset.zero;

  static bool _laidOut(RenderObject boundary) {
    for (RenderObject? at = boundary; at != null; at = at.parent) {
      if (at is RenderBox && !at.hasSize) return false;
      if (at is RenderSliver && at.geometry == null) return false;
    }
    return true;
  }

  static Matrix4? _layerTransform(RenderObject boundary) {
    final layer = boundary.layer;
    if (layer == null) return null;
    final pairs = <(ContainerLayer, Layer)>[];
    Layer child = layer;
    for (var parent = layer.parent; parent != null; parent = parent.parent) {
      pairs.add((parent, child));
      child = parent;
    }
    final transform = Matrix4.identity();
    for (final (parent, child) in pairs.reversed) {
      if (parent.parent == null) continue;
      parent.applyTransform(child, transform);
    }
    final content = layer.firstChild;
    if (content == null) return null;
    layer.applyTransform(content, transform);
    return transform;
  }
}
