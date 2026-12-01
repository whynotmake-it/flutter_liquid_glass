import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/rect_scaling.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/rendering/full_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_frames.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_filter.dart';

/// A backdrop filter of [effect] over [clip].
///
/// Without the frame's composer it reads its backdrop as a
/// [BackdropFilterLayer] does. Where the app installed the composer
/// (`installLiquidGlassComposer`, from `composer.dart`), it filters a copy of
/// what is painted under it wherever the composer can draw those layers
/// again, so a frame whose backdrop effects all draw from copies keeps clear
/// of the offscreen pass Impeller renders a whole frame in for any backdrop
/// filter, and of its split at every read. A frost the shader can draw
/// ([LiquidGlassFilterEffect.frost] or a band), composited with
/// [BlendMode.srcOver], is drawn over the copy unblurred in the frame itself
/// and frosted as it is drawn; an app's shader
/// ([LiquidGlassFilterEffect.shader]), composited the same way, filters the
/// copy in the frame while what lies under it moves and an image of it while
/// it rests; any other copy is drawn into a small image, filtered as the
/// backdrop would be, which serves later frames while those layers are
/// unchanged. Under a texture, a platform view, a backdrop filter
/// or a layer type the copy cannot draw (see `LiquidGlassUnderlay`) it reads
/// the backdrop.
///
/// The filter applies to the screen-aligned backdrop: under a transform that
/// scales or turns the layer, it reads the backdrop.
///
/// A shader of the app's ([LiquidGlassFilterEffect.shader]) is given the
/// clip on the screen as its rect wherever it reads the backdrop, the
/// backdrop's fragments taken as the screen's device pixels; the layer is
/// added again whenever that rect moves.
///
/// The render object that holds the layer mixes in
/// [LiquidGlassBackdropFilterHost].
class LiquidGlassBackdropFilterLayer extends ContainerLayer {
  /// Creates the layer that draws [effect] over what lies under [clip],
  /// composited by [blendMode].
  LiquidGlassBackdropFilterLayer({
    required this._effect,
    required this._clip,
    this._blendMode = BlendMode.srcOver,
  }) {
    _resolve();
  }

  /// What the layer does to what lies under [clip].
  ///
  /// Where the frame's composer is installed, the children of a band
  /// ([LiquidGlassFrostBand]) are left out of the frames in which glass over
  /// the band draws it in its own filter.
  LiquidGlassBackdropEffect get effect => _effect;
  LiquidGlassBackdropEffect _effect;
  set effect(LiquidGlassBackdropEffect value) {
    if (value == _effect) return;
    final dissolve = _dissolve;
    final leftBackdrop = _leavesBackdrop;
    _effect = value;
    final changed = _resolve() || _dissolve != dissolve;
    // A layer that leaves its backdrop adds its children alone, whatever
    // fade its band steps through.
    if (changed && !(leftBackdrop && _leavesBackdrop)) markNeedsAddToScene();
  }

  /// How the filtered backdrop composites over the backdrop, as
  /// [BackdropFilterLayer.blendMode] does.
  ///
  /// A soft band dissolves only with [BlendMode.srcOver]. Where the frame's
  /// composer is installed, glass draws a band in its own filter only with
  /// it too, and a copy drawn in the filter's place holds the backdrop's own
  /// alpha and composites as [BlendMode.srcOver]: under a fractional
  /// opacity, whose pass starts empty, the filter's mode would find nothing
  /// to draw over.
  BlendMode get blendMode => _blendMode;
  BlendMode _blendMode;
  set blendMode(BlendMode value) {
    if (value == _blendMode) return;
    _blendMode = value;
    markNeedsAddToScene();
  }

  /// Where the filter applies, in this layer's coordinates.
  Rect get clip => _clip;
  Rect _clip;
  set clip(Rect value) {
    if (value == _clip) return;
    _clip = value;
    markNeedsAddToScene();
  }

  double _devicePixelRatio = 1;

  // The filter that reads the backdrop: an app's shader is made for where
  // the layer lies on the screen, which [_prepare] takes.
  ui.ImageFilter get _imageFilter {
    if (_effect case final LiquidGlassShaderFilterEffect shader) {
      assert(
        _shaderRect != null,
        "A shader filter layer is prepared by its view's GlassFrames before "
        'it is added to a scene.',
      );
      return _shaderFilter.of(shader, _shaderRect!);
    }
    return _resolved!.filter;
  }

  // What [effect] comes to at this view's pixel ratio: the filter that reads
  // the backdrop, the frost a shader may draw over a copy instead, and how
  // far past its clip a filter with no such frost reads; null for an app's
  // shader.
  ResolvedBackdropFilter? _resolved;

  // An app's shader over the backdrop, and the clip on the screen, in device
  // pixels, it was last given.
  final _shaderFilter = ShaderEffectFilter();
  Rect? _shaderRect;

  Rect _screenRectOf(Matrix4 toScreen) =>
      MatrixUtils.transformRect(toScreen, _clip).scaled(_devicePixelRatio);

  // Whether what the filter comes to changed.
  bool _resolve() {
    final dpr = _devicePixelRatio;
    final frost = backdropFrostOf(_effect, devicePixelRatio: dpr);
    if (frost != null && frost == _resolved?.frost) return false;
    _resolved = resolveBackdropEffect(_effect, devicePixelRatio: dpr);
    return true;
  }

  // Whether the layer leaves its backdrop as it was, so reads none.
  bool get _leavesBackdrop =>
      _blendMode == BlendMode.srcOver && backdropEffectLeavesBackdrop(_effect);

  LiquidGlassFrostBand? get _band => switch (_effect) {
    final LiquidGlassFrostBand band => band,
    _ => null,
  };

  // Where the frost dissolves into what lies under it, in this layer's rows:
  // where the fade over it does.
  FrostDissolve get _dissolve => switch (_band) {
    final band? when _blendMode == BlendMode.srcOver => frostDissolveOf(
      band,
      _clip,
    ),
    _ => FrostDissolve.none,
  };

  ui.Picture? _mask;
  Object? _maskKey;

  late final _site = _FilterSite(this);

  void _markStandInChanged() => markNeedsAddToScene();

  SceneStandIn? _standIn;

  void _prepare(ViewPixels view, SiteWalk? walk) {
    final dpr = view.devicePixelRatio;
    if (dpr != _devicePixelRatio) {
      _devicePixelRatio = dpr;
      if (_band != null && _resolve()) markNeedsAddToScene();
    }
    if (_effect is! LiquidGlassShaderFilterEffect) {
      _shaderRect = null;
      return;
    }
    final rect = _screenRectOf(siteToScreen(this, dpr, walk: walk));
    if (rect == _shaderRect) return;
    _shaderRect = rect;
    markNeedsAddToScene();
  }

  @override
  void updateSubtreeNeedsAddToScene() {
    planUnlessPlanned(this);
    super.updateSubtreeNeedsAddToScene();
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<LiquidGlassBackdropEffect>('effect', _effect))
      ..add(DiagnosticsProperty<Rect>('clip', _clip))
      ..add(EnumProperty<BlendMode>('blendMode', _blendMode))
      ..add(
        DiagnosticsProperty<SceneStandIn>(
          'standIn',
          _standIn,
          defaultValue: null,
        ),
      );
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    if (_standIn case final standIn? when standIn.addTo(builder)) {
      if (standIn.drawsChildren) addChildrenToScene(builder);
      return;
    }
    if (_leavesBackdrop ||
        _effect is LiquidGlassShaderFilterEffect && !FullGlass.shaderFilters) {
      addChildrenToScene(builder);
      return;
    }
    builder
      ..pushClipRect(_clip, clipBehavior: Clip.hardEdge)
      ..pushBackdropFilter(_imageFilter, blendMode: _blendMode);
    final dissolve = _dissolve;
    if (!dissolve.isNone) {
      final key = (_clip, dissolve);
      if (key != _maskKey || _mask == null) {
        _mask?.dispose();
        final recorder = ui.PictureRecorder();
        paintFrostDissolve(Canvas(recorder), _clip, dissolve);
        _mask = recorder.endRecording();
        _maskKey = key;
      }
      builder.addPicture(Offset.zero, _mask!);
    }
    addChildrenToScene(builder);
    builder
      ..pop()
      ..pop();
  }

  @override
  void dispose() {
    _standIn?.dispose();
    _standIn = null;
    _mask?.dispose();
    _mask = null;
    _shaderFilter.dispose();
    super.dispose();
  }
}

/// A render object that holds a [LiquidGlassBackdropFilterLayer].
///
/// While attached it is registered with its view's [GlassFrames], which then
/// plans each frame's scene before it is built, as it does for glass, and
/// lives until the last render object registered with it detaches. A view
/// whose backdrop filter layers are held by no such render object fails an
/// assertion in a debug build.
///
/// Where the app installed the frame's composer
/// (`installLiquidGlassComposer`, from `composer.dart`), the layer shares
/// copies of what lies under it as glass does; without it, the layer reads
/// its backdrop every frame.
mixin LiquidGlassBackdropFilterHost on RenderObject {
  /// The [LiquidGlassBackdropFilterLayer] this render object holds, or null
  /// while it holds none.
  LiquidGlassBackdropFilterLayer? get backdropFilterLayer;

  @mustCallSuper
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    GlassFrames.host(owner, this);
  }

  @mustCallSuper
  @override
  void detach() {
    GlassFrames.unhost(owner!, this);
    super.detach();
  }
}

/// What the package and its tests read of a
/// [LiquidGlassBackdropFilterLayer].
@internal
extension ComposedBackdropFilterLayer on LiquidGlassBackdropFilterLayer {
  /// What every planner tells this layer of a frame.
  FrameSite get site => _site;

  /// What an image filter, a frost or a band comes to at the layer's pixel
  /// ratio; null for an app's shader.
  ResolvedBackdropFilter? get resolved => _resolved;

  /// Whether the layer leaves its backdrop as it was: it reads none, and its
  /// children are all it adds.
  bool get leavesBackdrop => _leavesBackdrop;

  /// The band the filter draws, if it is one.
  LiquidGlassFrostBand? get band => _band;

  /// Where the frost dissolves into what lies under it, in this layer's
  /// rows.
  FrostDissolve get dissolve => _dissolve;

  /// The pixel ratio of the view the layer was last prepared in.
  double get devicePixelRatio => _devicePixelRatio;

  /// The clip on the screen, in device pixels, that an app's shader over the
  /// backdrop was last given as its rect, or null for any other effect.
  Rect? get shaderRect => _shaderRect;

  /// What the view's planner adds in the layer's place, if it draws it.
  SceneStandIn? get standIn => _standIn;
  set standIn(SceneStandIn? value) => _standIn = value;

  /// Has the layer added to the scene again: what its [standIn] adds
  /// changed.
  void markStandInChanged() => _markStandInChanged();
}

final class _FilterSite implements FrameSite {
  _FilterSite(this._layer);

  final LiquidGlassBackdropFilterLayer _layer;

  @override
  void prepare(ViewPixels view, {SiteWalk? walk}) =>
      _layer._prepare(view, walk);

  @override
  void endFrame() {}
}
