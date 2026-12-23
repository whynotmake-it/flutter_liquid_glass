part of 'sheet.dart';

/// Lays the sheet out as tall as its frame and draws it moved, scaled and
/// clipped to its body and its glass by the frame, laying out again only when
/// its height changes.
class const _SheetBox({
  required final ValueListenable<_Frame> frame,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderSheetBox createRenderObject(BuildContext context) =>
      _RenderSheetBox(frame);
}

class _RenderSheetBox(
  // The view's own notifier, which lives as long as the view.
  final ValueListenable<_Frame> _frame,
) extends RenderProxyBox {
  double _laidOut = -1;
  Matrix4? _placed;
  final _transform = LayerHandle<TransformLayer>();
  final _clip = LayerHandle<ClipRSuperellipseLayer>();
  final _glassClip = LayerHandle<ClipPathLayer>();

  void _changed() {
    final frame = _frame.value;
    if (frame.height != _laidOut) {
      markNeedsLayout();
    } else {
      markNeedsPaint();
    }
    // Where a screen reader finds the sheet follows [applyPaintTransform],
    // which a move by paint alone leaves stale before Flutter 3.50.
    if (frame.transform != _placed) {
      _placed = frame.transform;
      markNeedsSemanticsUpdate();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frame.addListener(_changed);
  }

  @override
  void detach() {
    _frame.removeListener(_changed);
    super.detach();
  }

  @override
  void dispose() {
    _transform.layer = null;
    _clip.layer = null;
    _glassClip.layer = null;
    super.dispose();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void performLayout() {
    size = constraints.biggest;
    final h = _frame.value.height;
    _laidOut = h;
    child?.layout(BoxConstraints.tight(Size(size.width, math.max(0, h))));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    final frame = _frame.value;
    if (frame.hidden) return false;
    return result.addWithPaintTransform(
      transform: frame.transform,
      position: position,
      hitTest: (result, local) =>
          frame.body.contains(local) && child.hitTest(result, position: local),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_frame.value.transform);
  }

  // The glass renderer places a resting sheet's backdrop pass from its
  // ancestors' clips, as Impeller sizes the pass; without this clip the
  // sheet's glass sits off by the sheet's inset at rest.
  @override
  Rect? describeApproximatePaintClip(RenderObject child) {
    final frame = _frame.value;
    return MatrixUtils.transformRect(frame.transform, frame.body.outerRect);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    final frame = _frame.value;
    if (frame.hidden) {
      _transform.layer = null;
      _clip.layer = null;
      _glassClip.layer = null;
      return;
    }
    if (frame.glassEdge case final edge?) {
      _glassClip.layer = context.pushClipPath(
        needsCompositing,
        offset,
        edge.getBounds(),
        edge,
        (context, offset) => _paintSheet(context, offset, child, frame),
        oldLayer: _glassClip.layer,
      );
    } else {
      _glassClip.layer = null;
      _paintSheet(context, offset, child, frame);
    }
  }

  void _paintSheet(
    PaintingContext context,
    Offset offset,
    RenderBox child,
    _Frame frame,
  ) {
    _transform.layer = context.pushTransform(
      needsCompositing,
      offset,
      frame.transform,
      (context, offset) {
        _clip.layer = context.pushClipRSuperellipse(
          needsCompositing,
          offset,
          Offset.zero & child.size,
          frame.body,
          (context, offset) {
            context.paintChild(child, offset);
            // Cut to the body again, not by the layer's clip alone: past a
            // backdrop read in the content Impeller may have dropped it.
            if (frame.cover > 0) {
              context.canvas
                ..save()
                ..clipRSuperellipse(frame.body.shift(offset))
                ..drawRect(
                  offset & child.size,
                  Paint()
                    ..color = Color.fromRGBO(0, 0, 0, frame.cover.clamp(0, 1)),
                )
                ..restore();
            }
          },
          oldLayer: _clip.layer,
        );
      },
      oldLayer: _transform.layer,
    );
  }
}

/// A touch on the sheet as it reaches the sheet, before any gesture in it:
/// the press that swells the sheet, a tap on its top band, and the stamp a
/// drag the content's scrollable hands on happens at.
final class _SheetTouch(final _SheetViewState sheet) extends Interaction {
  this : super(role: InteractionRole.observer);

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput():
        sheet._down(input);
      case PointerMoveInput():
        sheet._move(input);
      case PointerUpInput(:final pointer, :final time):
        sheet._up(pointer, time, lifted: true);
      case PointerCancelInput(:final pointer, :final time):
        sheet._up(pointer, time, lifted: false);
      default:
        break;
    }
    return InteractionUpdate.none;
  }
}

// A touch that lands on the page above the sheet, heard through the
// sheet's capture: it picks the sheet up once the finger crosses the
// sheet's top edge, from where the top follows the finger and lets go as a
// drag on the sheet does.
final class _ExteriorPan(final _SheetViewState sheet) extends Interaction {
  this : super(role: InteractionRole.observer);

  int? _pointer;
  bool _picked = false;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput(:final pointer, :final globalPosition):
        if (_pointer == null && sheet._exteriorAbove(globalPosition)) {
          _pointer = pointer;
          _picked = false;
        }
      case PointerMoveInput(:final pointer, :final time, :final globalPosition)
          when pointer == _pointer:
        if (!_picked) {
          final top = sheet._drawnTop;
          if (top == null || globalPosition.dy < top) break;
          _picked = sheet._exteriorPick(time, top, globalPosition.dy);
          if (!_picked) _pointer = null;
        } else {
          sheet._exteriorMove(time, globalPosition.dy);
        }
      case PointerUpInput(
            :final pointer,
            :final time,
            :final globalVelocity,
            :final heldStill,
          )
          when pointer == _pointer:
        _pointer = null;
        if (_picked) {
          sheet._release(
            _SheetPull.sheet,
            time,
            heldStill ? 0 : globalVelocity.dy,
          );
        }
      case PointerCancelInput(:final pointer, :final time)
          when pointer == _pointer:
        _pointer = null;
        if (_picked) sheet._motion?.dragCancel(time);
      default:
        break;
    }
    return InteractionUpdate.none;
  }
}

abstract final class _SheetLook() {
  /// The radius of the top corners, in the sheet's unscaled points.
  static const double topRadius = 38;

  /// The drag handle's size in unscaled points.
  static const Size dragHandleSize = glassSheetDragHandleSize;

  /// The distance from the sheet's top edge to the drag handle's center.
  static const double dragHandleOffset = 8;
}

// The band's drawing in its own element below the sheet's scopes: it reads
// the detent through GlassSheet.of, so a detent change rebuilds it alone.
class const _SheetDragHandlePart({
  required final RawGlassSheetDragHandleBuilder? builder,
  required final bool shown,
  required final List<GlassSheetDetent> detents,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final builder = this.builder;
    if (builder == null) return const SizedBox.shrink();
    return builder(
      context,
      RawGlassSheetDragHandleDetails(
        shown: shown,
        detent: GlassSheet.of(context).detent,
        detents: detents,
      ),
    );
  }
}

typedef _LookPose = ({Size size, Size over, double opacity});

/// Draws the source's look over a sheet that zooms, as the zoom poses it:
/// laid out at the source's size, stretched over the container from the
/// sheet's top leading corner and faded; nothing while the sheet does not
/// zoom. It takes no touches.
class const _ZoomLook({
  required final ValueListenable<_LookPose?> look,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderZoomLook createRenderObject(BuildContext context) =>
      _RenderZoomLook(look);
}

class _RenderZoomLook(
  // The view's own selection, which lives as long as the view.
  final ValueListenable<_LookPose?> _look,
) extends RenderProxyBox {
  Size? _laidAt;
  final _fade = LayerHandle<OpacityLayer>();
  final _scale = LayerHandle<TransformLayer>();

  void _changed() {
    if (_look.value?.size != _laidAt) {
      markNeedsLayout();
    } else {
      markNeedsPaint();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _look.addListener(_changed);
  }

  @override
  void detach() {
    _look.removeListener(_changed);
    super.detach();
  }

  @override
  void dispose() {
    _fade.layer = null;
    _scale.layer = null;
    super.dispose();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final at = _laidAt = _look.value?.size;
    child?.layout(BoxConstraints.tight(at ?? Size.zero));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_stretch(_look.value));
  }

  static Matrix4 _stretch(_LookPose? look) {
    final size = look?.size;
    if (look == null || size == null || size.isEmpty) {
      return Matrix4.identity();
    }
    return Matrix4.diagonal3Values(
      look.over.width / size.width,
      look.over.height / size.height,
      1,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    final look = _look.value;
    if (child == null || look == null || look.opacity <= 0) {
      _fade.layer = null;
      _scale.layer = null;
      return;
    }
    _fade.layer = context.pushOpacity(
      offset,
      (look.opacity.clamp(0.0, 1.0) * 255).round(),
      (context, offset) {
        _scale.layer = context.pushTransform(
          needsCompositing,
          offset,
          _stretch(look),
          (context, offset) => context.paintChild(child, offset),
          oldLayer: _scale.layer,
        );
      },
      oldLayer: _fade.layer,
    );
  }
}

// Fades the sheet's content in as the sheet grows out of a glass source and
// out as it shrinks back into it (SheetMotionLiquid.liquid).
class const _Shown({
  required final ValueListenable<double> shown,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderShown createRenderObject(BuildContext context) => _RenderShown(shown);
}

class _RenderShown(
  // The view's own selection, which lives as long as the view.
  final ValueListenable<double> _shown,
) extends RenderProxyBox {
  final _fade = LayerHandle<OpacityLayer>();
  bool _fading = false;

  void _changed() {
    final fading = _shown.value < 1;
    if (fading != _fading) {
      _fading = fading;
      markNeedsCompositingBitsUpdate();
    }
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _fading = _shown.value < 1;
    _shown.addListener(_changed);
  }

  @override
  void detach() {
    _shown.removeListener(_changed);
    super.detach();
  }

  @override
  void dispose() {
    _fade.layer = null;
    super.dispose();
  }

  @override
  bool get alwaysNeedsCompositing => child != null && _fading;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    final shown = _shown.value.clamp(0.0, 1.0);
    if (child == null || shown <= 0) {
      _fade.layer = null;
      return;
    }
    if (shown >= 1) {
      _fade.layer = null;
      context.paintChild(child, offset);
      return;
    }
    _fade.layer = context.pushOpacity(
      offset,
      (shown * 255).round(),
      (context, offset) => context.paintChild(child, offset),
      oldLayer: _fade.layer,
    );
  }
}

// The fill of the fused glass of a liquid zoom: none, as the sheet draws its
// docked fill itself, over that glass.
final class const _NoFill() implements ValueListenable<double> {
  @override
  double get value => 0;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
