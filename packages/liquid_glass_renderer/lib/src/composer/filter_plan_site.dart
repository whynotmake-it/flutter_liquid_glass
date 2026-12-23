import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/backdrop_filter_ask.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/composer/site_placement.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/rect_scaling.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';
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
/// effect hold. An app's color filter filters the copy in the frame too, or
/// is drawn through with the image.
///
/// Where the plan has it read the backdrop, it shares the backdrop the plan
/// gives it.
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

  // How the layer's coordinates lie on the screen this frame.
  SitePlacement _at = SitePlacement(Matrix4.identity());

  // The app's color filter a copy serves this frame, if any.
  ui.ColorFilter? _color;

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
  final _bandFilters =
      HeldFilters<(FrostSampling, LiquidGlassFrostBand, CopyPlace)>(
        _heldScenes,
      );
  ui.Picture? _imagePicture;
  Object? _imageKey;
  ui.FragmentShader? _frostShader;
  ui.FragmentShader? _bandShader;
  final _images = ImageFilterRecorder();
  final _shaderFilter = ShaderEffectFilter(held: _heldScenes);

  // How many scenes' filters the site keeps: its own, and those of up to
  // three glass reads that draw it again, each at its own place in its copy.
  static const int _heldScenes = 4;

  ImageCopy? _debugImageCopy;

  // What the copy or image the site serves draws every frame, counted where
  // the layer adds it; what its own read of the backdrop draws.
  final _servedWork = <LiquidGlassPassKind, LiquidGlassPassWork>{};
  LiquidGlassPassWork _imageWork = const LiquidGlassPassWork();
  Map<LiquidGlassPassKind, LiquidGlassPassWork> _backdropWork = const {};

  @override
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get standingWork =>
      _serves ? _servedWork : _backdropWork;

  bool get _drawsGroup => _painterOf(_fate) != null;

  bool get _serves => _scene != null || _imagePicture != null;

  // The scale the layer's blur follows on the screen, 1 where there is none
  // and only a color filter reads a copy.
  double get _scale => _at.scale ?? 1;

  Rect get _shown => _at.shown(_layer.clip);

  Matrix4 get _deviceToLocal => _deviceToLocalAt(_at);

  Matrix4 _deviceToLocalAt(SitePlacement at) {
    final pixel = 1 / _layer.devicePixelRatio;
    return at.toLocal()..scaleByDouble(pixel, pixel, 1, 1);
  }

  // The layer's frost as the screen sees it.
  LiquidGlassFrostFilterEffect? get _frost =>
      _layer.resolved?.frost?.scaledBy(_scale);

  // Where the layer's frost dissolves, in the screen's logical rows.
  FrostDissolve get _dissolve => _dissolveAt(_at);

  FrostDissolve _dissolveAt(SitePlacement at) {
    if (at.place case Shifted(:final offset)) {
      return _layer.dissolve.mapped(offset.dy, 1);
    }
    final m = at.toScreen.storage;
    return _layer.dissolve.mapped(m[13] / m[5], m[5]);
  }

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
    final at = _at = SitePlacement(siteToScreen(layer, dpr, walk: walk));
    _color = switch ((at.place, layer.resolved)) {
      (Shifted() || Scaled(), final filter?) => colorOverCopy(
        filter,
        layer.blendMode,
      ),
      _ => null,
    };
    final clip = layer.clip;
    if (layer.leavesBackdrop) return SiteAsk.none;
    if (layer.effect case final LiquidGlassShaderFilterEffect shader) {
      return shaderFilterAsk(
        clip: clip,
        at: at,
        reach: shader.reach,
        blendMode: layer.blendMode,
        paints: (shader, layer.blendMode),
      );
    }
    final filter = layer.resolved!;
    final frost = filter.frost;
    final band = layer.band;
    if (band != null) layer.drawsBandLaw = bandLawDrawn;
    return backdropFilterAsk(
      clip: clip,
      at: at,
      filter: filter,
      blendMode: layer.blendMode,
      band: frost == null || band == null
          ? null
          : (shown, scale) => BandLook(
              band: band.scaledBy(scale),
              dissolve: _dissolve,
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
    if (fate is HiddenFate) {
      _layer.sharePlannedBackdrop(null);
      _showNothing();
    }
  }

  void _showNothing() {
    _backdropWork = const {};
    if (!kReleaseMode) _debugImageCopy = null;
    if (_scene != null || _imagePicture != null) _layer.markStandInChanged();
    _scene = null;
    _sceneKey = null;
    _imagePicture?.dispose();
    _imagePicture = null;
    _imageKey = null;
  }

  // The band, as the screen sees it, whose frost this site draws from the
  // levels beside the copy of [read], which it leads, or null where it
  // frosts otherwise.
  LiquidGlassFrostBand? _bandDrawnFrom(GlassRead read) =>
      read.lead.ask.look.need is LevelNeed
      ? _layer.band?.scaledBy(_scale)
      : null;

  // The frost of the part [corner] holds, as a filter: a band over a scroll
  // keeps its place, so its filter too.
  ui.ImageFilter? _frostOf(GlassRead read, CornerRead corner) {
    final dissolve = _dissolve;
    if (_bandDrawnFrom(read) case final band?) {
      final sampling = corner.bandSampling(_shown, dissolve: dissolve);
      if (sampling == null) return null;
      return _bandFilters.of(
        (sampling, band, corner.place),
        () => bandFilter(
          sampling,
          bandFrostOf(
            band,
            corner,
            devicePixelRatio: _layer.devicePixelRatio,
          ),
          _bandShader ??= newBandShader(),
        ),
      );
    }
    final frosting = _frost!;
    final sampling = corner.frostSampling(
      _shown,
      frosting.sigma,
      dissolve: dissolve,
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
    if (_color case final color?) {
      return (
        corner: corner,
        filter: color,
        clip: _shown.scaled(_layer.devicePixelRatio),
      );
    }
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
    // A band alone has its frost drawn over the copy, at the copy's pixels.
    final filter = _frostOf(read, corner);
    return filter == null ? null : (corner: corner, filter: filter, clip: null);
  }

  @override
  void show(GlassRead read, ReadPixels pixels) {
    _layer.sharePlannedBackdrop(switch (pixels) {
      BackdropPixels(:final group) => group,
      _ => null,
    });
    switch (pixels) {
      case ScenePixels(:final corner):
        _showScene(read, corner);
      case ImagePixels(:final copy):
        _showImage(read, copy);
      case BackdropPixels():
        _showNothing();
        _layer.placeShaderRect();
        _backdropWork = switch (_layer.resolved) {
          final filter? => backdropFilterWork(
            _layer.clip.size * _layer.devicePixelRatio,
            blurs: blursBackdrop(filter),
          ),
          null => const {},
        };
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
      _at,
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
    final screen = copy.screenOf(read);
    final at = SitePlacement(screen.transform(_at.toScreen));
    final shown = at.shown(_layer.clip);
    final region = shown.intersect(copy.rect);
    final effect = _layer.effect;
    final frost = _frost;
    final band = _bandDrawnFrom(read);
    final dissolve = _dissolveAt(at);
    final color = _color;
    final cut = switch (read.inFrame) {
      final place? => screen.box(place.device),
      null => null,
    };
    final key = switch (effect) {
      LiquidGlassShaderFilterEffect() => (
        copy.image,
        copy.placement,
        shown,
        at,
        effect,
      ),
      _ when color != null => (
        copy.image,
        copy.placement,
        region,
        at,
        color,
      ),
      _ => (
        copy.image,
        copy.placement,
        region,
        at,
        frost,
        band,
        dissolve,
        painter?.imageKey(read, copy),
      ),
    };
    _scene = null;
    _sceneKey = null;
    _imageWork = passOver(
      (effect is LiquidGlassShaderFilterEffect ? shown : region).size *
          _layer.devicePixelRatio,
    );
    if (key == _imageKey && _imagePicture != null) return;
    _imagePicture?.dispose();
    _imageKey = key;
    _imagePicture = switch ((effect, painter)) {
      (final LiquidGlassShaderFilterEffect shader, _) => _images.recordShaded(
        copy,
        shown,
        at.toLocal(),
        (shown) => _shaderFilter.of(shader, shown),
      ),
      _ when color != null => _images.recordColored(
        copy,
        region,
        at.toLocal(),
        color,
      ),
      (_, final painter?) => painter.recordImage(
        read,
        copy,
        _deviceToLocalAt(at),
      ),
      _ when band != null => _images.recordBand(
        copy,
        region,
        at.toLocal(),
        frost: bandFrostOf(
          band,
          copy,
          devicePixelRatio: _layer.devicePixelRatio,
        ),
        dissolve: dissolve,
        cut: cut,
      ),
      _ => _images.record(
        copy,
        region,
        at.toLocal(),
        frost: read.lead.ask.look.need.frostedByShader ? frost! : null,
        dissolve: dissolve,
        cut: cut,
      ),
    };
    _layer.markStandInChanged();
  }

  @override
  void addOutput(SceneOut out, CornerRead outer) {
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
      _deviceToLocal,
      out.retained,
      screenClip: scene.clip,
    );
  }

  @override
  bool get outputsInPlace => true;

  @override
  bool addTo(ui.SceneBuilder builder) => GlassWork.countInto(_servedWork, () {
    if (_scene case final scene?) {
      scene.corner.addToScene(
        builder,
        scene.filter,
        _deviceToLocal,
        _held,
        screenClip: scene.clip,
      );
      _held.built();
      return true;
    }
    if (_imagePicture case final picture?) {
      if (!kReleaseMode) {
        GlassWork.addPass(LiquidGlassPassKind.glass, _imageWork);
      }
      builder.addPicture(Offset.zero, picture);
      return true;
    }
    return false;
  });

  // What the plan decided counts from the moment it did: glass the filter
  // holds places its own read by it before this site is shown its pixels.
  @override
  bool get draws => switch (_fate) {
    LeadFate(:final read) ||
    FollowFate(:final read) => read.source is! BackdropRead,
    HiddenFate() => false,
  };

  @override
  bool get drawsChildren => !_drawsGroup;

  @override
  void dispose() {
    _frostShader?.dispose();
    _frostShader = null;
    _bandShader?.dispose();
    _bandShader = null;
    _bandFilters.clear();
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

// A frost, a group's glass, an app's shader or its color filter drawn over
// a layer of the scene, cut to [clip] in the screen's device pixels where it
// has one.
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
