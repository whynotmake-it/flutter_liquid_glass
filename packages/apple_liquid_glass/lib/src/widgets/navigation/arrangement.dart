import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/motion_laws/arrangement_layout.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/pane.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion_laws.dart'
    show
        GlassArrangementLayout,
        GlassArrangementState,
        GlassOverlayArrangement,
        GlassSplitArrangement;

/// Two children laid out by an arrangement: side by side, stacked, one
/// alone, or one over the other.
///
/// UIKit: `UIArrangementViewController` (iOS 27.1). SwiftUI: `ArrangementView`
/// (iOS 27.1). Flutter: none.
///
/// ```dart
/// GlassArrangement(
///   layout: const GlassArrangementLayout.split(
///     primary: GlassSplitProperties(
///       width: GlassDimensionRange(
///         preferred: GlassDimension.fractional(0.4),
///         minimum: GlassDimension.absolute(320),
///       ),
///     ),
///   ),
///   primary: const Inbox(),
///   secondary: const Message(),
/// )
/// ```
///
/// [GlassSplitProperties], [GlassDimensionRange] and [GlassDimension] come
/// from `package:apple_liquid_glass/motion_laws.dart`.
///
/// A split follows the window's horizontal size class
/// ([GlassEnvironment.horizontalSizeClass]), not the arrangement's width,
/// as UIKit's does ([resolveGlassArrangement]): a compact window shows one
/// child over the whole arrangement and hides the other. A hidden child
/// keeps its state, paints nothing, takes no touch and is not read by
/// screen readers. The arrangement draws nothing of its own: no divider,
/// no background, no glass. A new [layout] takes effect at once, as
/// UIKit's does: it does not animate a switch between split and overlay.
///
/// Each child is a [GlassPane] of the arrangement: it reaches the sides of
/// the arrangement it stands at, so a child that stands away from a side
/// takes nothing of that side's safe area, window buttons or bar column. A
/// child reads which it is, whether it shows and whether it is on top with
/// [maybeStateOf].
///
/// Fidelity. Measured on the iOS 27.2 simulator: the frames, on an iPhone 16
/// Pro and the Duo unfolded (arrangement passport, "Split, horizontal axis" and
/// "Overlay"). UIKit animates no switch between split and overlay there, so
/// there is none to port (arrangement passport, "Split and overlay animation").
/// Not measured: the Duo's cover, where a default split stacked its children.
///
/// See also:
///
///  * `GlassSplitView`, two columns with bars of their own.
///  * [GlassPane], what each child is of the arrangement.
///  * [GlassArrangementLayout], the layouts it takes.
///  * [resolveGlassArrangement], the law that places the two children.
class const GlassArrangement({
  /// The child that leads, on top in an overlay.
  required final Widget primary,

  /// The other child.
  required final Widget secondary,

  /// How the children are placed.
  final GlassArrangementLayout layout = const GlassArrangementLayout.split(),
  super.key,
}) extends StatelessWidget {
  /// Arranges [primary] and [secondary] by [layout].
  this;

  /// The state of the child of the arrangement around [context], or null
  /// outside an arrangement.
  ///
  /// UIKit: `UIArrangementViewController.state(for:)`.
  ///
  /// [context] rebuilds when the state of its own child changes, not when
  /// the arrangement rebuilds with the same states.
  static GlassArrangementState? maybeStateOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ArrangementScope>()?.state;

  @override
  Widget build(BuildContext context) {
    final regularWidth = GlassEnvironment.of(context).isRegularWidth;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final states = glassArrangementStates(
      layout,
      regularWidth: regularWidth,
    );
    Widget pane(GlassArrangementState state, Widget child) {
      final leads = state.placement == GlassArrangementPlacement.primary;
      final (left, top, right, bottom) = switch (states.splitAxis) {
        Axis.horizontal => (leads != rtl, true, leads == rtl, true),
        Axis.vertical => (true, leads, true, !leads),
        null => (true, true, true, true),
      };
      return GlassPane(
        left: left,
        top: top,
        right: right,
        bottom: bottom,
        child: _ArrangementScope(state: state, child: child),
      );
    }

    return _Arrangement(
      layout: layout,
      regularWidth: regularWidth,
      rtl: rtl,
      children: [
        pane(states.primary, primary),
        pane(states.secondary, secondary),
      ],
    );
  }
}

class const _ArrangementScope({
  required final GlassArrangementState state,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_ArrangementScope oldWidget) =>
      oldWidget.state != state;
}

class const _Arrangement({
  required final GlassArrangementLayout layout,
  required final bool regularWidth,
  required final bool rtl,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  _RenderArrangement createRenderObject(BuildContext context) =>
      _RenderArrangement(
        arrangement: layout,
        regularWidth: regularWidth,
        rtl: rtl,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderArrangement renderObject,
  ) {
    renderObject
      ..arrangement = layout
      ..regularWidth = regularWidth
      ..rtl = rtl;
  }
}

class _ArrangementParentData() extends ContainerBoxParentData<RenderBox> {
  // Whether the child shows: a hidden one is laid out at nothing.
  bool shown = true;
}

class _RenderArrangement({
  required var GlassArrangementLayout _arrangement,
  required var bool _regularWidth,
  required var bool _rtl,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ArrangementParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ArrangementParentData> {
  GlassArrangementLayout get arrangement => _arrangement;
  set arrangement(GlassArrangementLayout value) {
    if (value == _arrangement) return;
    _arrangement = value;
    markNeedsLayout();
  }

  bool get regularWidth => _regularWidth;
  set regularWidth(bool value) {
    if (value == _regularWidth) return;
    _regularWidth = value;
    markNeedsLayout();
  }

  bool get rtl => _rtl;
  set rtl(bool value) {
    if (value == _rtl) return;
    _rtl = value;
    markNeedsLayout();
  }

  bool _primaryOnTop = false;

  RenderBox get _primary => firstChild!;
  RenderBox get _secondary => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ArrangementParentData) {
      child.parentData = _ArrangementParentData();
    }
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    final frames = resolveGlassArrangement(
      _arrangement,
      size: size,
      regularWidth: _regularWidth,
      textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
      intrinsic: (placement, axis) {
        final child = placement == GlassArrangementPlacement.primary
            ? _primary
            : _secondary;
        return axis == Axis.horizontal
            ? child.getMaxIntrinsicWidth(size.height)
            : child.getMaxIntrinsicHeight(size.width);
      },
    );
    _primaryOnTop = frames.primaryOnTop;
    for (final (child, frame) in [
      (_primary, frames.primary),
      (_secondary, frames.secondary),
    ]) {
      final data = child.parentData! as _ArrangementParentData;
      if (data.shown != (frame != null)) markNeedsSemanticsUpdate();
      data.shown = frame != null;
      child.layout(BoxConstraints.tight(frame?.size ?? Size.zero));
      data.offset = frame?.topLeft ?? Offset.zero;
    }
  }

  // The children from the bottom up.
  List<RenderBox> get _drawOrder => [
    if (_primaryOnTop) ...[_secondary, _primary] else ...[_primary, _secondary],
  ];

  bool _shows(RenderBox child) =>
      (child.parentData! as _ArrangementParentData).shown;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _drawOrder) {
      if (!_shows(child)) continue;
      final data = child.parentData! as _ArrangementParentData;
      context.paintChild(child, offset + data.offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _drawOrder.reversed) {
      if (!_shows(child)) continue;
      final data = child.parentData! as _ArrangementParentData;
      final hit = result.addWithPaintOffset(
        offset: data.offset,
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
    for (final child in _drawOrder) {
      if (_shows(child)) visitor(child);
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final data = child.parentData! as _ArrangementParentData;
    transform.translateByDouble(data.offset.dx, data.offset.dy, 0, 1);
  }
}
