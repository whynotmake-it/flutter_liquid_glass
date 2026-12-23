import 'dart:ui' as ui;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// The content of a glass body its frame moves at paint: drawn, touched and
/// read by a screen reader only while the body shows, and found by a screen
/// reader where the frame draws it.
@internal
mixin RenderGlassBodyContent on RenderProxyBox {
  /// The frame the body is drawn by now.
  GlassFrame get bodyFrame;

  // The body as the screen reader last read it. A change of the box's size
  // reaches the screen reader through layout.
  bool? _readShown;
  Size? _readSize;
  Matrix4? _readMoved;

  /// Tells a screen reader of a frame that shows, hides or moves the
  /// content. Where it finds the content follows [applyPaintTransform],
  /// which a move by paint alone leaves stale before Flutter 3.50.
  ///
  /// A frame may change while another object lays out, where this box's
  /// size cannot be read, so the move is measured at the size the screen
  /// reader last read.
  @protected
  void bodyFramed() {
    final read = _readShown;
    final size = _readSize;
    if (read == null || size == null) return;
    final frame = bodyFrame;
    if (frame.opacity > 0 == read &&
        MatrixUtils.matrixEquals(
          GlassBody.of(frame, size).childToBox,
          _readMoved,
        )) {
      return;
    }
    _readShown = null;
    markNeedsSemanticsUpdate();
  }

  @override
  bool paintsChild(RenderBox child) => bodyFrame.opacity > 0;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      bodyFrame.opacity > 0 &&
      super.hitTestChildren(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    final frame = bodyFrame;
    final shown = frame.opacity > 0;
    final size = hasSize ? this.size : null;
    _readShown = shown;
    _readSize = size;
    _readMoved = size == null ? null : GlassBody.of(frame, size).childToBox;
    if (shown) super.visitChildrenForSemantics(visitor);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (GlassBody.of(bodyFrame, size).childToBox case final toBox?) {
      transform.multiply(toBox);
    }
  }
}

/// The layers the content of a glass body is pushed through while its
/// frame fades, moves or blurs it, held by the render object that paints
/// the content: none at rest, and the same ones from frame to frame.
///
/// The content fades by the frame's opacity ([paintFaded]); inside, after
/// whatever the owner paints and clips there, it moves by
/// [GlassBody.childToBox] and blurs by [GlassFrame.contentBlur]
/// ([paintContent]).
@internal
final class GlassContentLayers(final RenderGlassBodyContent _owner) {
  /// Creates the layers of the content its owner paints.
  this;

  final _opacity = LayerHandle<OpacityLayer>();
  final _transform = LayerHandle<TransformLayer>();
  final _blur = LayerHandle<ImageFilterLayer>();

  // The content being painted, held across the move so a moved frame
  // allocates no closure.
  PaintingContextCallback? _child;
  late final PaintingContextCallback _blurredPainter = _paintBlurred;

  /// The Gaussian blur of [sigma] logical pixels a body's content takes,
  /// as does a flat body appearing in place: decal, so it fades out past
  /// the edges of what it blurs rather than stretching them.
  static ui.ImageFilter blurOf(double sigma) => ui.ImageFilter.blur(
    sigmaX: sigma,
    sigmaY: sigma,
    tileMode: TileMode.decal,
  );

  /// Paints [inner] at [opacity]: as it is at 1 or above, through an
  /// opacity layer below 1, and not at all at 0 or below, where it lets go
  /// of every layer.
  void paintFaded(
    PaintingContext context,
    Offset offset,
    double opacity,
    PaintingContextCallback inner,
  ) {
    if (opacity >= 1) {
      _opacity.layer = null;
      inner(context, offset);
      return;
    }
    if (opacity <= 0) {
      dispose();
      return;
    }
    _opacity.layer = context.pushOpacity(
      offset,
      (opacity * 255).round(),
      inner,
      oldLayer: _opacity.layer,
    );
  }

  /// Paints [child] where [body] draws the content: moved by
  /// [GlassBody.childToBox], through a transform layer while the owner
  /// composites, then blurred by its frame's [GlassFrame.contentBlur].
  void paintContent(
    PaintingContext context,
    Offset offset,
    GlassBody body,
    PaintingContextCallback child,
  ) {
    _child = child;
    final transform = body.childToBox;
    if (transform == null) {
      _transform.layer = null;
      _paintBlurred(context, offset);
    } else {
      _transform.layer = context.pushTransform(
        _owner.needsCompositing,
        offset,
        transform,
        _blurredPainter,
        oldLayer: _transform.layer,
      );
    }
    _child = null;
  }

  void _paintBlurred(PaintingContext context, Offset offset) {
    final child = _child!;
    final sigma = GlassFrame.visibleBlur(_owner.bodyFrame.contentBlur);
    if (sigma <= 0) {
      _blur.layer = null;
      child(context, offset);
      return;
    }
    final layer = (_blur.layer ??= ImageFilterLayer())
      ..imageFilter = blurOf(sigma);
    context.pushLayer(layer, child, offset);
  }

  /// Lets go of the layers; the content pushes new ones if it shows again.
  ///
  /// The owner calls it as it is disposed.
  void dispose() {
    _opacity.layer = null;
    _transform.layer = null;
    _blur.layer = null;
  }
}
