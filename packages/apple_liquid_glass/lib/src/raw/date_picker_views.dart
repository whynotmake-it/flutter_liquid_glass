part of 'date_picker.dart';

/// The states of the header's parts, one controller for each part's input
/// region.
final class _HeaderStates() {
  final WidgetStatesController title = WidgetStatesController();
  final WidgetStatesController previous = WidgetStatesController();
  final WidgetStatesController next = WidgetStatesController();

  void dispose() {
    title.dispose();
    previous.dispose();
    next.dispose();
  }
}

/// A repaint boundary that is also a build scope of its own, as a
/// [LayoutBuilder] is: a rebuild of its subtree lays out and repaints
/// from here down, where the overlay's [LayoutBuilder] above would lay
/// itself out and repaint the overlay's box around it.
class const _ScopedRepaintBoundary({required super.builder})
    extends ConstrainedLayoutBuilder<BoxConstraints> {
  @override
  RenderAbstractLayoutBuilderMixin<BoxConstraints, RenderBox>
  createRenderObject(BuildContext context) => _RenderScopedRepaintBoundary();
}

class _RenderScopedRepaintBoundary()
    extends RenderBox
    with
        RenderObjectWithChildMixin<RenderBox>,
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<BoxConstraints, RenderBox> {
  @override
  bool get isRepaintBoundary => true;

  // A layout marks its render object for paint; this one paints nothing
  // but its child at its origin, so a layout that keeps its size and its
  // child leaves the paint to whatever below it changed (a change below
  // marks this boundary on its own).
  bool _keepsPaint = false;

  @override
  void markNeedsPaint() {
    if (_keepsPaint) {
      _keepsPaint = false;
      return;
    }
    super.markNeedsPaint();
  }

  @override
  void performLayout() {
    final constraints = this.constraints;
    final before = hasSize ? size : null;
    final childBefore = this.child;
    runLayoutCallback();
    final child = this.child;
    if (child != null) {
      child.layout(constraints, parentUsesSize: true);
      size = constraints.constrain(child.size);
    } else {
      size = constraints.biggest;
    }
    _keepsPaint = size == before && identical(child, childBefore);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      child?.hitTest(result, position: position) ?? false;

  @override
  void paint(PaintingContext context, Offset offset) {
    _keepsPaint = false;
    final child = this.child;
    if (child != null) context.paintChild(child, offset);
  }
}

/// Paints its child clipped [inset] inside its left and right edges and
/// [overhang] above its top, but takes hits in its whole box and bounds
/// semantics in that box and the [overhang] above: the outer days' targets
/// reach past the grid that the paging months must not paint beyond, and a
/// day's disc and target may reach above it.
class const _PageClip({
  required final double inset,
  required final double overhang,
  super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderPageClip createRenderObject(BuildContext context) =>
      _RenderPageClip(inset: inset, overhang: overhang);

  @override
  void updateRenderObject(BuildContext context, _RenderPageClip renderObject) {
    if (renderObject.inset != inset || renderObject.overhang != overhang) {
      renderObject.inset = inset;
      renderObject.overhang = overhang;
      renderObject.markNeedsPaint();
    }
  }
}

class _RenderPageClip({required var double inset, required var double overhang})
    extends RenderProxyBox {
  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      _clip.layer = null;
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(inset, -overhang, size.width - inset, size.height),
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      Rect.fromLTRB(0, -overhang, size.width, size.height);

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
