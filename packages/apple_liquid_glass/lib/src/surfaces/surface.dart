import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/surfaces/renderer.dart';
import 'package:apple_liquid_glass/src/surfaces/renderer_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassLens, GlassLensContent, GlassLensKind, GlassRole;

/// A glass body behind [child], drawn by the ambient `GlassRenderer`.
///
/// UIKit: `UIVisualEffectView` with a `UIGlassEffect`. SwiftUI:
/// `.glassEffect(_:in:)`.
///
/// The child is drawn over the body and clipped to it. The same surface is
/// real glass, fake glass or flat depending on the renderer of the
/// enclosing [GlassRendererScope] (flat without one), so an app's own
/// panels follow its user's choice too; the child keeps its state when the
/// renderer changes.
///
/// ```dart
/// GlassSurface.interactive(
///   child: Padding(
///     padding: const EdgeInsets.all(12),
///     child: Text('Now playing'),
///   ),
/// )
/// ```
///
/// An [outline] gives the body any shape Flutter draws, or any path:
///
/// ```dart
/// const GlassSurface(
///   outline: StarBorder(points: 5, pointRounding: 0.4),
///   child: SizedBox.square(dimension: 120),
/// )
/// ```
///
/// See also:
///
///  * [GlassRendererScope], which picks how it is drawn.
///  * `GlassGroup`, for surfaces that belong together.
///  * `GlassIsland`, a body that morphs by an identity.
class GlassSurface extends StatefulWidget {
  /// Creates a still body whose outline is `shape`, a capsule by default, or
  /// [outline] where one is given.
  const GlassSurface({
    required this.child,
    LiquidShape this._shape = LiquidRoundedSuperellipse.capsule,
    this.outline,
    this.role = GlassRole.control,
    this.glass = const Glass.regular(),
    this.lens = const GlassLens.selection(),
    this.states,
    this.focusColor,
    this.hoverColor,
    super.key,
  }) : frame = null,
       lensContent = null,
       interactive = false;

  /// Creates a body whose outline is `shape`, a capsule by default, that a
  /// touch lifts as iOS lifts interactive glass: it grows, stretches and
  /// leans after a finger that drags, glows under it, and settles back when
  /// the touch ends.
  ///
  /// UIKit: `UIGlassEffect.isInteractive`. SwiftUI:
  /// `.glassEffect(.regular.interactive())`.
  ///
  /// The press is a glass button's ([FlexLaw.button]: interactive glass was
  /// not measured apart from it), sized by the surface's box. The body
  /// follows a touch and takes none: a tap goes to the gesture detector in
  /// [child] under it, and where a scroll or a control that presses itself,
  /// such as a `GlassButton`, takes the touch, the body settles. Unlike a
  /// `RawGlassButton`, which presses only while it is enabled, the surface
  /// lifts whether or not anything in it answers. Under Reduce Motion it
  /// glows and holds still.
  const GlassSurface.interactive({
    required this.child,
    LiquidShape this._shape = LiquidRoundedSuperellipse.capsule,
    this.role = GlassRole.control,
    this.glass = const Glass.regular(),
    this.lens = const GlassLens.selection(),
    this.states,
    this.focusColor,
    this.hoverColor,
    super.key,
  }) : frame = null,
       lensContent = null,
       outline = null,
       interactive = true;

  /// Creates a body that follows [frame]: moved, scaled, lifted, tinted and lit
  /// frame by frame without a rebuild.
  ///
  /// Pass a selection of the motion that moves the body (`Motion.select`): the
  /// renderer hears it in the frame's publish phase, before build, or in its
  /// resolve phase after a layout commanded the motion, so the glass shows each
  /// step in the frame the motion takes it.
  ///
  /// [child] keeps the size of the surface's box and is drawn centered on the
  /// body ([GlassFrame.rect]), scaled with it and clipped to it.
  const GlassSurface.live({
    required MotionSelection<GlassFrame> this.frame,
    required this.child,
    this.role = GlassRole.control,
    this.glass = const Glass.regular(),
    this.lens = const GlassLens.selection(),
    this.states,
    this.focusColor,
    this.hoverColor,
    this.lensContent,
    super.key,
  }) : _shape = null,
       outline = null,
       interactive = false;

  /// Creates a body that follows frames its owner writes in the frame's
  /// resolve phase: a bar writes its capsules' frames after its items are
  /// laid out, and an overlay the frames of a platter placed in its layout,
  /// from what no selection can read.
  const GlassSurface.written({
    required ValueListenable<GlassFrame> this.frame,
    required this.child,
    this.role = GlassRole.control,
    this.glass = const Glass.regular(),
    super.key,
  }) : _shape = null,
       lens = const GlassLens.selection(),
       states = null,
       focusColor = null,
       hoverColor = null,
       lensContent = null,
       outline = null,
       interactive = false;

  final LiquidShape? _shape;

  /// The outline of a still body that no [LiquidShape] describes, in the box
  /// [child] takes, or null to draw the shape: one of Flutter's borders, such
  /// as a [StarBorder], or any path as a [GlassPathBorder].
  ///
  /// The body is clipped to it, glass, shadow and [child] alike. Liquid and
  /// fake glass measure the outline when the box or the border changes, and
  /// not for an equal border, and shade the body from a layer of its own: in
  /// a `GlassGroup` or a `GlassContainer` the body draws flat. Where a
  /// [LiquidShape] describes the body, pass that, which costs no measuring
  /// and joins groups.
  ///
  /// A body that moves or that a touch lifts takes a [LiquidShape], or the
  /// [GlassFrame.outline] of its own frames.
  final ShapeBorder? outline;

  /// Whether a touch lifts the body ([GlassSurface.interactive]).
  final bool interactive;

  /// The frames of a live surface, or null for a still one.
  final ValueListenable<GlassFrame>? frame;

  /// The glass family of the surface.
  final GlassRole role;

  /// What a [GlassRole.lens] body asks of its glass; other roles ignore
  /// it.
  final GlassLens lens;

  /// The glass it is made of.
  final Glass glass;

  /// The content drawn over the body.
  final Widget child;

  /// The states of the control the body belongs to, or null for a body
  /// that shows neither the keyboard focus nor the pointer over it.
  ///
  /// The renderer follows them without rebuilding the surface: with
  /// [WidgetState.focused] it draws a focus ring around the body's shape,
  /// outside it and following its frame, and with [WidgetState.hovered] a
  /// hover response over the body. Pass the controller a control's
  /// `InputRegion` writes, which reports focus only while the keyboard
  /// focus should show and hover only from a mouse.
  final ValueListenable<Set<WidgetState>>? states;

  /// The color of the focus ring, or null for the renderer's; a
  /// transparent one draws none.
  final Color? focusColor;

  /// The color the hover response adds to the body, or null for the
  /// renderer's; a transparent one shows none.
  final Color? hoverColor;

  /// Where the renderer of a [GlassRole.lens] body reports how its lens
  /// shows the content drawn over it, or null; see
  /// [GlassSurfaceDetails.lensContent].
  final ValueNotifier<GlassLensContent?>? lensContent;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState() extends State<GlassSurface> {
  final _child = GlobalKey(debugLabel: 'GlassSurface.child');
  late final _press = GlassPressMotion(clock: MotionClockScope.of(context));
  late final _follow = [FollowInteraction(_press)];
  (LiquidShape, MotionSelection<GlassFrame>)? _pressed;

  MotionSelection<GlassFrame> _pressedAs(LiquidShape shape) {
    if (_pressed case (final at, final frame) when at == shape) return frame;
    final frame = _press.select(
      (press) => press.pressing(GlassFrame(shape: shape)),
    );
    _pressed = (shape, frame);
    return frame;
  }

  _OutlineFrame? _outlined;

  _OutlineFrame _outlinedAs(ShapeBorder border, TextDirection? direction) {
    final last = _outlined;
    if (last != null && last.border == border && last.direction == direction) {
      return last;
    }
    return _outlined = _OutlineFrame(border, direction, last?._size);
  }

  Glass _resolved(BuildContext context) {
    final glass = widget.glass;
    final tint = glass.tint;
    if (tint is! GlassDynamicColor) return glass;
    final resolved = tint.resolveFrom(context);
    return glass.isClear
        ? Glass.clear(tint: resolved)
        : Glass.regular(tint: resolved);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.outline case final border?) {
      final frame = _outlinedAs(border, Directionality.maybeOf(context));
      return MotionMeasure(
        onSize: (_, size) => _outlined!.fit(size),
        child: _drawn(context, frame),
      );
    }
    final shape = widget._shape;
    final frame =
        widget.frame ??
        (widget.interactive
            ? _pressedAs(shape!)
            : StillGlassFrame(GlassFrame(shape: shape!)));
    final drawn = _drawn(context, frame);
    if (!widget.interactive) return drawn;
    return MotionScope(
      motion: _press,
      child: InputRegion(interactions: _follow, child: drawn),
    );
  }

  Widget _drawn(BuildContext context, ValueListenable<GlassFrame> frame) {
    final body = GlassRendererScope.of(context).buildSurface(
      context,
      GlassSurfaceDetails(
        role: widget.role,
        lens: widget.lens,
        glass: _resolved(context),
        frame: frame,
        states: widget.states,
        focusColor: GlassDynamicColor.maybeResolve(widget.focusColor, context),
        hoverColor: GlassDynamicColor.maybeResolve(widget.hoverColor, context),
        lensContent: widget.lensContent,
        child: KeyedSubtree(key: _child, child: widget.child),
      ),
    );
    if (!GlassTraits.of(context).showBorders) return body;
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    return CustomPaint(
      foregroundPainter: _Border(
        frame: frame,
        color: label.withValues(alpha: label.a * 0.35),
      ),
      child: body,
    );
  }
}

/// A frame that never changes.
@internal
@immutable
final class const StillGlassFrame(@override final GlassFrame value)
    implements ValueListenable<GlassFrame> {
  /// Holds [value].
  this;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  bool operator ==(Object other) =>
      other is StillGlassFrame && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// The frame of a still body drawn by [border], in the box it was last laid
/// out in.
class _OutlineFrame(
  final ShapeBorder border,
  final TextDirection? direction,
  var Size? _size,
) extends ValueNotifier<GlassFrame> {
  this : super(_frameOf(border, direction, _size));

  void fit(Size size) {
    if (size == _size) return;
    _size = size;
    value = _frameOf(border, direction, size);
  }

  // The renderer picks how it draws the body from the first frame, before
  // layout, so an outline still without a box has a field that is null.
  static GlassFrame _frameOf(
    ShapeBorder border,
    TextDirection? direction,
    Size? size,
  ) {
    if (size == null || size.isEmpty) {
      return GlassFrame(outline: GlassOutline(Path(), field: () => null));
    }
    final path = border.getOuterPath(
      Offset.zero & size,
      textDirection: direction,
    );
    return GlassFrame(
      outline: GlassOutline(
        path,
        field: () => LiquidGlassField.fromPath(path, step: _stepIn(size)),
      ),
    );
  }

  static const double _nodes = 10000;

  // Two points follow corners of a few points' radius. A big body takes a
  // longer step, so it is measured in about as many nodes as a body of 200
  // by 200, and a small one a shorter one.
  static double _stepIn(Size size) => math.max(
    math.min(2, size.shortestSide / 10),
    math.sqrt(size.width * size.height / _nodes),
  );
}

/// The hairline Show Borders draws around a glass body, where the frame
/// draws it, faded with it.
class _Border({
  required final ValueListenable<GlassFrame> frame,
  required final Color color,
}) extends CustomPainter {
  this : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    final now = frame.value;
    if (now.opacity <= 0) return;
    final paint = Paint();
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 1;
    paint.color = color.withValues(
      alpha: color.a * now.drawnOpacity,
    );
    final body = GlassBody.of(now, size);
    if (body.outline != null) {
      canvas.drawPath(body.edgeInBox, paint);
      return;
    }
    body.paintIn(
      canvas,
      Offset.zero,
      (canvas) => canvas.drawPath(
        body.shape.getOuterPath(body.bounds.deflate(0.5)),
        paint,
      ),
    );
  }

  @override
  bool shouldRepaint(_Border oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.color != color;
}
