import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/backdrop_filter_ask.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/read.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/rect_scaling.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/rendering/backdrop_filter_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_site.dart';
import 'package:liquid_glass_renderer/src/rendering/held_filters.dart';
import 'package:liquid_glass_renderer/src/rendering/shader_filter.dart';

/// A [LiquidGlassBackdropFilterLayer] as the frame's composer draws it: the
/// site the plan asks, and what the layer adds in place of its backdrop
/// read when a copy serves.
///
/// For a frost the shader can draw, composited with [BlendMode.srcOver],
/// the copy is drawn unblurred in the frame itself and frosted as it is
/// drawn. Any other copy is drawn into a small image, filtered as the
/// backdrop would be, which serves later frames while those layers are
/// unchanged. Glass over a band draws the band in its own filter.
///
/// An app's shader filters the copy in the frame, cut to the layer's clip,
/// or, from an image, once into an image of its own while the image and the
/// effect hold.
@internal
final class FilterPlanSite implements PlanSite, SceneStandIn {
  FilterPlanSite._(this._layer);

  /// The plan site of [layer], made the first time the composer meets it.
  factory FilterPlanSite.of(LiquidGlassBackdropFilterLayer layer) {
    if (layer.standIn case final FilterPlanSite site) return site;
    final site = FilterPlanSite._(layer);
    layer.standIn = site;
    return site;
  }

  final LiquidGlassBackdropFilterLayer _layer;

  // Where the layer's coordinates begin on the screen, while on it untouched.
  Offset? _origin;
  SiteFate _fate = const HiddenFate();

  @override
  SiteFate get fate => _fate;

  // How this frame's read draws.
  _Scene? _scene;
  Object? _sceneKey;

  // What the read of the scene keeps between the scenes it is added to.
  final _held = RetainedLayers();
  final _frostFilters = HeldFilters<(FrostSampling, List<double>?)>(
    _heldScenes,
  );
  ui.Picture? _imagePicture;
  Object? _imageKey;
  ui.FragmentShader? _frostShader;
  final _images = ImageFilterRecorder();
  final _shaderFilter = ShaderEffectFilter(held: _heldScenes);

  // How many scenes' filters the site keeps: its own, and those of up to
  // three glass reads that draw it again, each at its own place in its copy.
  static const int _heldScenes = 4;

  ImageCopy? _debugImageCopy;

  bool get _drawsGroup => _painterOf(_fate) != null;

  bool get _serves => _scene != null || _imagePicture != null;

  Offset get _screenOrigin => _origin ?? Offset.zero;

  Rect get _shown => _layer.clip.shift(_screenOrigin);

  /// The glass that draws this layer's frost in its filter, if any.
  static ReadPainter? _painterOf(SiteFate fate) => switch (fate) {
    LeadFate(:final read) => switch (read.bandPainter?.ask.role) {
      PainterRole(:final painter) => painter,
      _ => null,
    },
    _ => null,
  };

  @override
  SiteAsk ask(ViewPixels view, {SiteWalk? walk}) {
    final layer = _layer;
    final dpr = view.devicePixelRatio;
    final screen = siteToScreen(layer, dpr, walk: walk);
    final place = ScreenPlace.of(screen);
    _origin = place is Shifted ? place.offset : null;
    final clip = layer.clip;
    if (layer.leavesBackdrop) return SiteAsk.none;
    if (layer.effect case final LiquidGlassShaderFilterEffect shader) {
      return shaderFilterAsk(
        clip: clip,
        place: place,
        toScreen: screen,
        reach: shader.reach,
        blendMode: layer.blendMode,
        paints: (shader, layer.blendMode),
      );
    }
    final filter = layer.resolved!;
    final frost = filter.frost;
    final band = layer.band;
    return backdropFilterAsk(
      clip: clip,
      place: place,
      toScreen: screen,
      filter: filter,
      blendMode: layer.blendMode,
      band: frost == null || band == null
          ? null
          : (shown, origin) => BandLook(
              sigma: frost.sigma,
              band: band,
              dissolve: layer.dissolve,
              origin: origin,
              shown: shown,
              devicePixelRatio: dpr,
            ),
      devicePixelRatio: dpr,
      paints: (filter, band, layer.blendMode),
    );
  }

  @override
  void beginFate(SiteFate fate) {
    if (fate.runtimeType != _fate.runtimeType) _layer.markStandInChanged();
    _fate = fate;
    if (fate is HiddenFate) _showNothing();
  }

  void _showNothing() {
    if (!kReleaseMode) _debugImageCopy = null;
    if (_scene != null || _imagePicture != null) _layer.markStandInChanged();
    _scene = null;
    _sceneKey = null;
    _imagePicture?.dispose();
    _imagePicture = null;
    _imageKey = null;
  }

  // The frost of the part [corner] holds, as a filter: a band over a scroll
  // keeps its place, so its filter too.
  ui.ImageFilter? _frostOf(CornerRead corner) {
    final frosting = _layer.resolved!.frost!;
    final sampling = corner.frostSampling(
      _shown,
      frosting.sigma,
      dissolve: _layer.dissolve.mapped(_screenOrigin.dy, 1),
    );
    if (sampling == null) return null;
    return _frostFilters.of(
      (sampling, frosting.colorMatrix),
      () => frostFilter(
        sampling,
        frosting.colorMatrix,
        _frostShader ??= newFrostShader(),
      ),
    );
  }

  _Scene? _sceneOf(GlassRead read, CornerRead corner) {
    if (_layer.effect case final LiquidGlassShaderFilterEffect shader) {
      if (!meets(_shown, corner.place.cut)) return null;
      assert(
        corner.place.targetShare == 1,
        "A read that nests a filter site lies at the screen's pixels, which "
        'uRect counts.',
      );
      return (
        corner: corner,
        filter: _shaderFilter.of(shader, corner.place.fragmentsAcross(_shown)),
        clip: _shown.scaled(_layer.devicePixelRatio),
      );
    }
    if (_painterOf(_fate) case final painter?) {
      return (
        corner: corner,
        filter: painter.readFilter(read, corner),
        clip: null,
      );
    }
    // A band alone has its frost drawn into the copy, at the copy's pixels.
    final filter = _frostOf(corner);
    return filter == null ? null : (corner: corner, filter: filter, clip: null);
  }

  @override
  void show(GlassRead read, ReadPixels pixels) {
    switch (pixels) {
      case ScenePixels(:final corner):
        _showScene(read, corner);
      case ImagePixels(:final copy):
        _showImage(read, copy);
      case BackdropPixels():
        _showNothing();
    }
  }

  void _showScene(GlassRead read, CornerRead corner) {
    final scene = _sceneOf(read, corner);
    if (scene == null) {
      _showNothing();
      return;
    }
    if (!kReleaseMode) _debugImageCopy = null;
    _imagePicture?.dispose();
    _imagePicture = null;
    _imageKey = null;
    final key = (
      scene.filter,
      scene.corner.inPlace.filter,
      read.layout.layer,
      _origin,
    );
    if (read.changed || key != _sceneKey || _scene == null) {
      _layer.markStandInChanged();
    }
    _scene = scene;
    _sceneKey = key;
  }

  void _showImage(GlassRead read, ImageCopy copy) {
    if (!kReleaseMode) _debugImageCopy = copy;
    final painter = _painterOf(_fate);
    final origin = _screenOrigin;
    final region = _shown.intersect(copy.rect);
    final effect = _layer.effect;
    final frost = _layer.resolved?.frost;
    final layerDissolve = _layer.dissolve;
    final key = switch (effect) {
      LiquidGlassShaderFilterEffect() => (
        copy.image,
        copy.placement,
        _shown,
        origin,
        effect,
      ),
      _ => (
        copy.image,
        copy.placement,
        region,
        origin,
        frost,
        layerDissolve,
        painter?.imageKey(read, copy),
      ),
    };
    _scene = null;
    _sceneKey = null;
    if (key == _imageKey && _imagePicture != null) return;
    _imagePicture?.dispose();
    _imageKey = key;
    _imagePicture = switch ((effect, painter)) {
      (final LiquidGlassShaderFilterEffect shader, _) => _images.recordShaded(
        copy,
        _shown,
        origin,
        (shown) => _shaderFilter.of(shader, shown),
      ),
      (_, final painter?) => painter.recordImage(
        read,
        copy,
        frostToLocal(origin, _layer.devicePixelRatio),
      ),
      _ => _images.record(
        copy,
        region,
        origin,
        frost: read.lead.ask.look.need.frostedByShader ? frost! : null,
        dissolve: layerDissolve.mapped(origin.dy, 1),
      ),
    };
    _layer.markStandInChanged();
  }

  @override
  void addOutput(SceneOut out, ReplayedCopy outer) {
    final fate = _fate;
    if (fate is! LeadFate) return;
    final read = fate.read;
    if (read.source is ImageRead) {
      if (_imagePicture case final picture?) out.picture(picture);
      return;
    }
    final corner = outer.cornerOf(read);
    final scene = corner == null ? null : _sceneOf(read, corner);
    if (scene == null) return;
    out.settle();
    scene.corner.addToScene(
      out.builder,
      scene.filter,
      frostToLocal(_screenOrigin, _layer.devicePixelRatio),
      out.retained,
      screenClip: scene.clip,
    );
  }

  @override
  bool get outputsInPlace => true;

  @override
  bool addTo(ui.SceneBuilder builder) {
    if (_scene case final scene?) {
      scene.corner.addToScene(
        builder,
        scene.filter,
        frostToLocal(_screenOrigin, _layer.devicePixelRatio),
        _held,
        screenClip: scene.clip,
      );
      _held.built();
      return true;
    }
    if (_imagePicture case final picture?) {
      builder.addPicture(Offset.zero, picture);
      return true;
    }
    return false;
  }

  @override
  bool get drawsChildren => !_drawsGroup;

  @override
  void dispose() {
    _frostShader?.dispose();
    _frostShader = null;
    _images.dispose();
    _shaderFilter.dispose();
    _frostFilters.clear();
    _imagePicture?.dispose();
    _imagePicture = null;
    _scene = null;
    _held.dispose();
  }

  @override
  String toString() => _serves ? 'draws a copy' : 'reads the backdrop';
}

// A frost, a group's glass or an app's shader drawn over a layer of the
// scene, cut to [clip] in the screen's device pixels where it has one.
typedef _Scene = ({CornerRead corner, ui.ImageFilter filter, Rect? clip});

/// What the package and its tests read of a
/// [LiquidGlassBackdropFilterLayer] the composer draws.
@internal
extension PlannedBackdropFilterLayer on LiquidGlassBackdropFilterLayer {
  FilterPlanSite? get _site => switch (standIn) {
    final FilterPlanSite site => site,
    _ => null,
  };

  /// Whether this frame's frost is drawn in the filter of the glass over it.
  bool get drawsGroup => _site?._drawsGroup ?? false;

  /// Whether this frame draws a copy in place of the backdrop read.
  bool get serves => _site?._serves ?? false;

  /// The image copy this frame draws from, if it draws from one.
  ImageCopy? get debugImageCopy => _site?._debugImageCopy;
}
