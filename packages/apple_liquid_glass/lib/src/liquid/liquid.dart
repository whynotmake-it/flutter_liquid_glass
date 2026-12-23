import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/foundation/after_build.dart';
import 'package:apple_liquid_glass/src/foundation/outline.dart';
import 'package:apple_liquid_glass/src/liquid/lens_content.dart';
import 'package:apple_liquid_glass/src/liquid/lens_shadows.dart';
import 'package:apple_liquid_glass/src/liquid/magnifier.dart';
import 'package:apple_liquid_glass/src/liquid/scroll_edge.dart';
import 'package:apple_liquid_glass/src/liquid/underlay_layers.dart';
import 'package:apple_liquid_glass/src/surfaces/flat.dart';
import 'package:apple_liquid_glass/src/surfaces/solid_backdrop.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/widgets.dart';

part 'package:apple_liquid_glass/src/liquid/liquid_group.dart';

/// [child] under the glass settings of the traits at [context] that
/// `MediaQuery` cannot carry to the renderer's glass (`LiquidGlassTheme`):
/// the Liquid Glass slider, Reduce Transparency, Reduce Motion and the
/// system's wish for less resource use, and [fallback], the theme above's
/// where it is null.
/// The renderer reads brightness and contrast from `MediaQuery` itself.
Widget themedLiquidGlass(
  BuildContext context,
  Widget child, {
  LiquidGlassFallback? fallback,
}) {
  final traits = GlassTraits.of(context);
  return carryTraitsToLiquidGlass(
    GlassTraitsOverrideData(
      glassSliderPosition: traits.glassSliderPosition,
      reduceTransparency: traits.reduceTransparency,
      reduceMotion: traits.reduceMotion,
      prefersReducedResourceUsage: traits.prefersReducedResourceUsage,
    ),
    child,
    fallback: fallback,
  );
}

/// [child] under the glass settings [data] sets, and [fallback], for the
/// renderer's glass: what an app draws itself below a
/// `GlassTraitsOverride`, and the package's own through
/// [themedLiquidGlass]. The renderer keeps the slider in its range.
Widget carryTraitsToLiquidGlass(
  GlassTraitsOverrideData data,
  Widget child, {
  LiquidGlassFallback? fallback,
  bool keepsPlace = false,
}) {
  if (!keepsPlace &&
      data.glassSliderPosition == null &&
      data.reduceTransparency == null &&
      data.reduceMotion == null &&
      data.prefersReducedResourceUsage == null &&
      fallback == null) {
    return child;
  }
  return LiquidGlassTheme.merge(
    sliderPosition: data.glassSliderPosition,
    reduceTransparency: data.reduceTransparency,
    reduceMotion: data.reduceMotion,
    prefersReducedResourceUsage: data.prefersReducedResourceUsage,
    fallback: fallback,
    child: child,
  );
}

/// The liquid renderer: every surface is liquid glass, and the members of
/// a group share one glass layer.
///
/// A lone body whose [GlassFrame.outline] has a field is shaded from that
/// field in a layer of its own, which casts its shadow by the field's edge,
/// and its content is clipped to the outline; an outlined body in a group
/// or without a field draws flat.
/// The renderer chooses from the frame the surface builds with, not per
/// frame.
///
/// A surface outside a group draws as a group of one, and a track as a
/// plain fill, as iOS draws one. A lens or thumb is an opaque platter at
/// rest and gets a glass layer of its own over the platter only while it
/// is lifted.
///
/// A group draws its regular members on a regular glass layer and its clear
/// members on a clear one nested in it, each fusing only with its own kind,
/// as UIKit draws the clear and the regular glass of a container as two
/// groups; a group of one kind is one layer. The glass follows the
/// ambient traits: brightness and contrast through `MediaQuery`,
/// [GlassTraits.glassSliderPosition], [GlassTraits.reduceTransparency] and
/// [GlassTraits.prefersReducedResourceUsage] through the `LiquidGlassTheme`
/// each surface and group writes.
///
/// A body whose control is focused from the keyboard draws Flutter's
/// Cupertino focus ring outside its shape, and a hovered one a pressed
/// body's wash at half strength over it ([GlassSurfaceDetails.states]),
/// both plain painting over the glass that costs it no pass.
///
/// Until full glass has loaded, and where it does not, the layers draw fake
/// glass, as [FakeGlassRenderer] does.
base class const LiquidGlassRenderer() extends GlassRenderer {
  /// Creates the liquid renderer.
  this;

  /// Where its layers draw fake glass: full glass wherever it draws.
  LiquidGlassFallback get _fallback => LiquidGlassFallback.whereUnavailable;

  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) =>
      buildHighlights(
        context,
        details,
        themedLiquidGlass(
          context,
          _body(context, details),
          fallback: _fallback,
        ),
      );

  Widget _body(BuildContext context, GlassSurfaceDetails details) {
    if (details.role == GlassRole.track) {
      return FlatGlassSurface(details: details);
    }
    if (details.role == GlassRole.lens) {
      return _LiquidLens(details: details);
    }
    final grouped = _LiquidGroupScope.maybeOf(context) != null;
    if (details.frame.value.outline case final outline?
        when grouped || !outline.hasField) {
      return FlatGlassSurface(details: details);
    }
    if (grouped) return _LiquidSurface(details: details);
    return _LiquidGroup(
      glass: details.glass,
      body: details.frame,
      child: _LiquidSurface(details: details),
    );
  }

  @override
  Widget buildScrollEdge(
    BuildContext context,
    GlassScrollEdgeDetails details,
  ) => GlassTraits.of(context).reduceTransparency
      ? super.buildScrollEdge(context, details)
      : ScrollEdge(details: details);

  @override
  Widget buildMagnifier(BuildContext context, GlassMagnifierDetails details) =>
      LiquidMagnifier(details: details);

  // The renderer's backdrop filter, so where the frame's composer is
  // installed it filters a copy of what lies under it; under Reduce
  // Transparency the fallback, as iOS draws cells opaque there.
  @override
  Widget buildBackdropFill(
    BuildContext context,
    GlassBackdropFillDetails details,
  ) {
    if (GlassTraits.of(context).reduceTransparency) {
      return super.buildBackdropFill(context, details);
    }
    final strength = details.strength;
    if (strength == null) {
      return LiquidGlassBackdropFilter(
        effect: LiquidGlassFilterEffect.image(
          ColorFilter.matrix(details.matrix),
          reach: 0,
        ),
        child: const SizedBox.expand(),
      );
    }
    // A fill at no strength reads nothing: a row's press over glass costs a
    // backdrop read only while it shows.
    return MotionDriven(
      template: () {
        final share = strength.value;
        return LiquidGlassBackdropFilter(
          enabled: share > 0,
          effect: LiquidGlassFilterEffect.image(
            ColorFilter.matrix(details.matrixAt(share)),
            reach: 0,
          ),
        );
      },
      child: const SizedBox.expand(),
    );
  }

  @override
  Widget buildGroup(BuildContext context, GlassGroupDetails details) =>
      themedLiquidGlass(
        context,
        _LiquidGroup(blend: details.merge.spacing, child: details.child),
        fallback: _fallback,
      );

  @override
  bool operator ==(Object other) => other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => '${objectRuntimeType(this, 'LiquidGlassRenderer')}()';
}

/// The liquid renderer on fake glass: every surface blurred and lit, with
/// no refraction.
///
/// It is the glass a platform without shader filters, such as the web, can
/// draw. It still reads and blurs what lies under it, so it costs only a
/// little less than real glass; [FlatGlassRenderer] reads nothing.
final class const FakeGlassRenderer() extends LiquidGlassRenderer {
  /// Creates the fake glass renderer.
  this;

  @override
  LiquidGlassFallback get _fallback => LiquidGlassFallback.always;

  @override
  String toString() => 'FakeGlassRenderer()';
}

// The tint [frame] gives a body whose glass has [own], crossing from it
// (or from none: an untinted iOS material is one with a transparent tint)
// by the frame's amount, or null where the frame keeps the glass's look.
Color? _tintOf(GlassFrame frame, Color? own) {
  final tint = frame.tint;
  final amount = frame.drawnTintAmount;
  if (tint == null || amount == 0) return null;
  if (amount == 1) return tint;
  return Color.lerp(own ?? tint.withValues(alpha: 0), tint, amount);
}

/// Where a member's glass draws in its group.
enum _Placement() {
  /// Fused with the others on its kind's layer.
  joined,

  /// On its kind's layer, fused with none of the others
  /// ([GlassFrame.apart]), or blurring ([GlassFrame.blur]): one read serves
  /// it and them.
  alone,
}

// An outlined body's content is clipped to its outline, so its glass clips
// to no more than the box the outline spans.
const _outlineBox = LiquidRoundedRectangle(radius: 0);

class const _LiquidSurface({required final GlassSurfaceDetails details})
    extends StatefulWidget {
  @override
  State<_LiquidSurface> createState() => _LiquidSurfaceState();
}

class _LiquidSurfaceState() extends State<_LiquidSurface> {
  late final _shape = ValueNotifier(_shapeFrame);
  late Brightness _brightness;
  bool _glowless = false;
  _LiquidGroupState? _group;
  // Keeps the glass and its content as the surface moves between its
  // group's layers and one of its own.
  final _glassKey = GlobalKey(debugLabel: 'GlassSurface.glass');

  ValueListenable<GlassFrame> get _source => widget.details.frame;

  LiquidGlassShapeFrame get _shapeFrame {
    final frame = _source.value;
    final glass = widget.details.glass;
    final lens = widget.details.role == GlassRole.lens;
    return LiquidGlassShapeFrame(
      shape: frame.outline == null ? frame.shape : _outlineBox,
      tint: lens ? null : _tintOf(frame, glass.tint) ?? glass.tint,
      visibility: lens ? frame.lensVisibility : frame.drawnOpacity,
      rect: frame.bodyRect,
      scaleX: frame.scaleX,
      scaleY: frame.scaleY,
      restingSize: frame.restingSize,
      glow: switch (frame.glow) {
        _ when _glowless => null,
        final glow? => LiquidGlassGlow(
          center: glow.center,
          sigma: glow.sigma,
          gain: glow.gainOn(widget.details.glass, _brightness),
          wash: glow.wash,
        ),
        null => null,
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _source.addListener(_onFrame);
  }

  @override
  void didUpdateWidget(_LiquidSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.details.frame != _source) {
      oldWidget.details.frame.removeListener(_onFrame);
      _source.addListener(_onFrame);
    }
  }

  @override
  void dispose() {
    _source.removeListener(_onFrame);
    _group?.reportGlass(this, null);
    _shape.dispose();
    super.dispose();
  }

  // Where the body draws in its group, as it last built.
  _Placement _placement = _Placement.joined;

  static _Placement _placementIn(GlassFrame frame) =>
      frame.apart || frame.blur > 0 ? _Placement.alone : _Placement.joined;

  void _onFrame() {
    _shape.value = _shapeFrame;
    if (_placementIn(_source.value) != _placement) {
      runAfterBuild(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = _LiquidGroupScope.maybeOf(context)!;
    if (!identical(group, _group)) {
      _group?.reportGlass(this, null);
      _group = group;
    }
    group.reportGlass(this, widget.details.glass);
    final traits = GlassTraits.of(context);
    _brightness = traits.brightness;
    _glowless = traits.reduceHighlighting;
    _shape.value = _shapeFrame;
    _placement = _placementIn(_source.value);
    return group.place(
      widget.details,
      placement: _placement,
      LiquidGlass.live(
        key: _glassKey,
        frame: _shape,
        child: _LiquidGroupScope.outside(
          child: _FramedContent(
            frame: _source,
            takesBodyBlur: group._grouped,
            child: widget.details.child,
          ),
        ),
      ),
    );
  }
}

/// A surface's content as its frame draws it, inside its glass: blurred by
/// the frame's content blur, compositing nothing while there is none, and
/// clipped to the frame's outline while it has one.
///
/// The glass centers its child on the body it draws, an outline's bounds;
/// the content of an outlined body goes back to where [GlassBody] has it.
///
/// A member of a group blurs its content by its body's blur too: its glass
/// stays sharp on the group's layer, where a blur of its own would cost a
/// backdrop read of its own (a lone surface's layer blurs its glass and
/// content together).
class const _FramedContent({
  required final ValueListenable<GlassFrame> frame,
  required final bool takesBodyBlur,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFramedContent(frame, takesBodyBlur: takesBodyBlur);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFramedContent renderObject,
  ) {
    renderObject
      ..frame = frame
      ..takesBodyBlur = takesBodyBlur;
  }
}

class _RenderFramedContent(
  var ValueListenable<GlassFrame> _frame, {
  required var bool _takesBodyBlur,
}) extends RenderProxyBox {
  this
    : _sigma = _sigmaOf(_frame.value, takesBodyBlur: _takesBodyBlur),
      _outline = _frame.value.outline;

  static double _sigmaOf(GlassFrame frame, {required bool takesBodyBlur}) =>
      GlassFrame.visibleBlur(
        takesBodyBlur
            ? math.sqrt(
                frame.blur * frame.blur + frame.contentBlur * frame.contentBlur,
              )
            : frame.contentBlur,
      );

  ValueListenable<GlassFrame> get frame => _frame;
  set frame(ValueListenable<GlassFrame> value) {
    if (identical(value, _frame)) return;
    if (attached) {
      _frame.removeListener(_onFrame);
      value.addListener(_onFrame);
    }
    _frame = value;
    _onFrame();
  }

  bool get takesBodyBlur => _takesBodyBlur;
  set takesBodyBlur(bool value) {
    if (value == _takesBodyBlur) return;
    _takesBodyBlur = value;
    _onFrame();
  }

  double _sigma;
  GlassOutline? _outline;
  final _blur = LayerHandle<ImageFilterLayer>();
  final _clip = LayerHandle<ClipPathLayer>();

  void _onFrame() {
    final frame = _frame.value;
    final sigma = _sigmaOf(frame, takesBodyBlur: _takesBodyBlur);
    if (sigma == _sigma && identical(frame.outline, _outline)) return;
    final composites = (sigma > 0) != (_sigma > 0);
    _sigma = sigma;
    _outline = frame.outline;
    if (composites) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frame.addListener(_onFrame);
    _onFrame();
  }

  @override
  void detach() {
    _frame.removeListener(_onFrame);
    super.detach();
  }

  @override
  void dispose() {
    _blur.layer = null;
    _clip.layer = null;
    super.dispose();
  }

  @override
  bool get alwaysNeedsCompositing => _sigma > 0;

  Offset get _shift {
    if (_outline == null) return Offset.zero;
    final body = GlassBody.of(_frame.value, size);
    return body.childOffset -
        LiquidGlassBody(size, rect: body.rect).childOffset;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_outline case final outline?) {
      _clip.layer = context.pushClipPath(
        needsCompositing,
        offset + _shift,
        Offset.zero & size,
        outline.path,
        _paintBlurred,
        oldLayer: _clip.layer,
      );
    } else {
      _clip.layer = null;
      _paintBlurred(context, offset);
    }
  }

  void _paintBlurred(PaintingContext context, Offset offset) {
    if (_sigma <= 0) {
      _blur.layer = null;
      super.paint(context, offset);
      return;
    }
    final layer = (_blur.layer ??= ImageFilterLayer())
      ..imageFilter = ImageFilter.blur(
        sigmaX: _sigma,
        sigmaY: _sigma,
        tileMode: TileMode.decal,
      );
    context.pushLayer(layer, super.paint, offset);
  }
}
