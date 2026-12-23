part of 'package:apple_liquid_glass/src/widgets/navigation/split_view.dart';

// A column side by side reads the size class of its own width past what
// covers its leading side, as UIKit gives a column its own trait collection.
Widget _sizeClassOf(double width, Widget child) => GlassEnvironmentOverride(
  horizontalSizeClass: width >= GlassEnvironment.regularWidthFrom
      ? GlassSizeClass.regular
      : GlassSizeClass.compact,
  child: child,
);

// A column as a glass page of the collapsed stack; the page's latest child
// shows.
class const _SplitLayout({
  required final _GlassSplitViewState state,
  required final TextDirection direction,
  required final bool clipsSecondary,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderSplit createRenderObject(BuildContext context) =>
      _RenderSplit(state, direction, clipsSecondary);

  @override
  void updateRenderObject(BuildContext context, _RenderSplit renderObject) {
    renderObject
      ..direction = direction
      ..clipsSecondary = clipsSecondary
      ..markNeedsLayout();
  }
}

class _SplitParentData() extends ContainerBoxParentData<RenderBox> {}

// Lays out the secondary column, the primary column and the divider, in
// that order, from the split view's live widths: a frame of the sidebar's
// slide or of a drag lays out again without a build.
class _RenderSplit(
  final _GlassSplitViewState _state,
  var TextDirection _direction,
  var bool _clipsSecondary,
) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SplitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SplitParentData> {
  TextDirection get direction => _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  bool get clipsSecondary => _clipsSecondary;
  set clipsSecondary(bool value) {
    if (value == _clipsSecondary) return;
    _clipsSecondary = value;
    markNeedsPaint();
  }

  double get _reveal => _state._motion.reveal.value.clamp(0.0, 1.0);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SplitParentData) {
      child.parentData = _SplitParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _state._motion.reveal.addRenderListener(markNeedsLayout);
    _state._motion.share.addRenderListener(markNeedsLayout);
    _state._drag.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _state._motion.reveal.removeRenderListener(markNeedsLayout);
    _state._motion.share.removeRenderListener(markNeedsLayout);
    _state._drag.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    final width = size.width;
    final height = size.height;
    final inset = _state._inset(width);
    final primaryWidth = inset + _state._laidOut(width - inset);
    final shown = primaryWidth * _reveal;
    final secondary = firstChild!;
    final primary = childAfter(secondary)!;
    final divider = childAfter(primary);
    double x(double start, double extent) =>
        _direction == TextDirection.ltr ? start : width - start - extent;
    secondary.layout(
      BoxConstraints.tight(Size(width - shown, height)),
    );
    (secondary.parentData! as _SplitParentData).offset = Offset(
      x(shown, width - shown),
      0,
    );
    primary.layout(
      BoxConstraints.tight(Size(primaryWidth, height)),
    );
    (primary.parentData! as _SplitParentData).offset = Offset(
      x(shown - primaryWidth, primaryWidth),
      0,
    );
    if (divider != null) {
      const zone = GlassColumnDivider.width;
      divider.layout(
        BoxConstraints.tight(Size(zone, height)),
      );
      (divider.parentData! as _SplitParentData).offset = Offset(
        x(shown - zone / 2, zone),
        0,
      );
    }
  }

  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  // Beside an opaque primary, what the secondary leaves past its edge (a
  // bar's leaving item) lies under the primary; cut there, its glass stays
  // out of what the primary's glass reads.
  Rect? get _secondaryClip {
    final secondary = firstChild!;
    if (!_clipsSecondary || secondary.size.width >= size.width) return null;
    return (secondary.parentData! as _SplitParentData).offset & secondary.size;
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      child == firstChild ? _secondaryClip : null;

  @override
  void paint(PaintingContext context, Offset offset) {
    final secondary = firstChild!;
    final primary = childAfter(secondary)!;
    final at = (secondary.parentData! as _SplitParentData).offset;
    if (_secondaryClip case final clip?) {
      _clip.layer = context.pushClipRect(
        needsCompositing,
        offset,
        clip,
        (context, offset) => context.paintChild(secondary, offset + at),
        oldLayer: _clip.layer,
      );
    } else {
      _clip.layer = null;
      context.paintChild(secondary, offset + at);
    }
    if (_reveal > 0) {
      context.paintChild(
        primary,
        offset + (primary.parentData! as _SplitParentData).offset,
      );
    }
    if (childAfter(primary) case final divider?) {
      context.paintChild(
        divider,
        offset + (divider.parentData! as _SplitParentData).offset,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final secondary = firstChild!;
    final primary = childAfter(secondary)!;
    for (final child in [
      ?childAfter(primary),
      if (_reveal > 0) primary,
      secondary,
    ]) {
      final offset = (child.parentData! as _SplitParentData).offset;
      final hit = result.addWithPaintOffset(
        offset: offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    final secondary = firstChild!;
    final primary = childAfter(secondary)!;
    visitor(secondary);
    if (_reveal > 0) visitor(primary);
    if (childAfter(primary) case final divider?) visitor(divider);
  }
}
