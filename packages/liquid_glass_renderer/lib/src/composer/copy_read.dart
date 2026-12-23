import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/composer/pinned_layer.dart';
import 'package:liquid_glass_renderer/src/composer/read.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/impeller.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';

/// How the final glass shader reads a copy (`reading`), with what the
/// glass's mapping needs of it: where the shader's fragment coordinate zero
/// lies on the screen, in device pixels (`zero`), and the screen rect in
/// logical pixels past which the read holds nothing and the shader mirrors
/// at it, or null for a copy held in an image, which mirrors where the read's
/// copy in the frame does (`GlassRead.inFrame`), or at the glass's own bounds
/// for a read that only ever reads an image.
@internal
typedef PlacedReading = ({CopyReading reading, Offset zero, Rect? covers});

/// The part [shown] (screen logical pixels) of an image copy that a surface
/// paints from its image.
@internal
final class ImagePart {
  /// The part [shown] of [copy].
  ImagePart(ImageCopy copy, this.shown) : _copy = copy;

  final ImageCopy _copy;

  /// The part painted, in the screen's logical pixels.
  final Rect shown;

  /// [shown] in the image's pixels.
  Rect get source => _copy.place.texelsOf(shown);

  /// Takes [canvas] from the screen's logical pixels to the image's, so
  /// that [source] drawn there lands on [shown].
  void toImage(Canvas canvas) {
    final source = this.source;
    canvas
      ..translate(shown.left, shown.top)
      ..scale(1 / _copy.place.pixels)
      ..translate(-source.left, -source.top);
  }

  /// How `backdrop_frost.frag` reads [source] drawn under [toImage] to frost
  /// it for Impeller's blur by [frost] logical pixels, less what the copy's
  /// pixels and the frost it holds already blur by.
  ///
  /// [dissolve] is in the screen's logical rows; [cut] is where the read's
  /// copy in the frame ends (`ImagePlace.frostSampling`).
  FrostSampling frostSampling(
    double frost, {
    FrostDissolve dissolve = FrostDissolve.none,
    DeviceBox? cut,
  }) {
    final image = _copy.image;
    return _copy.place.frostSampling(
      Size(image.width.toDouble(), image.height.toDouble()),
      _copy._frostLeft(frost),
      dissolve: dissolve,
      cut: cut,
    );
  }

  /// How `backdrop_band.frag` reads [source] drawn under [toImage] to draw a
  /// band's frost, its mask's rows [dissolve] in the screen's logical rows,
  /// no further than [cut] (`ImagePlace.frostSampling`).
  FrostSampling bandSampling({
    FrostDissolve dissolve = FrostDissolve.none,
    DeviceBox? cut,
  }) {
    final image = _copy.image;
    return _copy.place.frostSampling(
      Size(image.width.toDouble(), image.height.toDouble()),
      0,
      dissolve: dissolve,
      cut: cut,
    );
  }
}

typedef _LaneInputs = ({
  LevelStrip? strip,
  GlassBlur blur,
  double frost,
  Offset at,
  double texels,
  int share,
  bool bandFill,
});

// The lanes the last copies were read with, by what they were worked out
// from. A scroll lays its chrome's copies out anew each frame with the same
// levels and blur, so they read the lanes the frame before read.
final class _HeldLanes {
  static const _most = 16;

  final _inputs = <_LaneInputs>[];
  final _lanes = <List<double>>[];
  int _oldest = 0;

  List<double> of(_LaneInputs inputs) {
    final held = _inputs.indexOf(inputs);
    if (held >= 0) return _lanes[held];
    final lanes = copyLanes(
      strip: inputs.strip,
      blur: inputs.blur,
      frost: inputs.frost,
      at: inputs.at,
      texels: inputs.texels,
      share: inputs.share,
      bandFill: inputs.bandFill,
    );
    if (_inputs.length < _most) {
      _inputs.add(inputs);
      _lanes.add(lanes);
    } else {
      _inputs[_oldest] = inputs;
      _lanes[_oldest] = lanes;
      _oldest = (_oldest + 1) % _most;
    }
    return lanes;
  }
}

final _heldLanes = _HeldLanes();

/// A read's copy where glass reads it: laid out over a layer of the frame's
/// scene ([CornerRead]) or held in an image ([ImageCopy]).
@internal
sealed class PlacedCopy {
  const PlacedCopy();

  /// Where the copy lies.
  CopyPlace get place;

  double get _baked;

  double _frostLeft(double frost) => place.tapFrost(frost, baked: _baked);

  /// The levels the copy carries beside it, as `backdrop_band.frag` reads
  /// them over the texture the copy lies in.
  List<double> get bandLanes => _heldLanes.of((
    strip: place.levels,
    blur: GlassBlur.none,
    frost: 0,
    at: place.levelAt,
    texels: 1,
    share: place.share,
    bandFill: false,
  ));

  /// The texels of the texture the copy lies in to a pixel of the final
  /// shader's size.
  double get _texels;

  List<double> _copyLanes(GlassBlur blur, {bool bandFill = false}) {
    final layout = place.layout;
    return _heldLanes.of((
      strip: place.levels,
      blur: blur,
      frost: layout.frostLeftOut * layout.view.devicePixelRatio,
      at: place.levelAt,
      texels: _texels,
      share: place.share,
      bandFill: bandFill,
    ));
  }

  // The lanes of glass blurring by [blur], or of glass that draws a band
  // beside it and mixes the band's fill in by [bandFill].
  List<double> _lanesUnder(GlassBlur blur, List<double>? bandFill) =>
      switch (bandFill) {
        final fillMix? => _copyLanes(
          GlassBlur(sigmas: blur.sigmas, depths: blur.depths, fillMix: fillMix),
          bandFill: true,
        ),
        null => _copyLanes(blur),
      };

  /// How the final shader reads the copy to blur it by [blur] from the
  /// levels beside it; for glass that draws a scroll edge's band beside it,
  /// which fills nothing of its own, mixing the band's fill in by
  /// [bandFill], as `fillMix` takes it.
  PlacedReading glassReading(GlassBlur blur, {List<double>? bandFill});
}

/// The screen as an image was drawn, which all it shows and the glass over it
/// rode across since.
///
/// Glass over an image draws where it lay then. Whatever it rode, that is the
/// same to the last bit, and its layers put it where it lies now: the picture
/// of the glass and the glass finished ride along.
@internal
@immutable
final class ScreenAsDrawn {
  /// The screen everything rode across by [pixels], whole device pixels of
  /// [devicePixelRatio] to a logical one.
  const ScreenAsDrawn(this.pixels, this.devicePixelRatio);

  /// How far everything rode, in device pixels.
  final Offset pixels;

  /// The device pixels of a logical one.
  final double devicePixelRatio;

  /// How far everything rode, in logical pixels.
  Offset get rode => pixels / devicePixelRatio;

  /// Where the box of whole pixels [now] lay.
  DeviceBox box(DeviceBox now) => now.movedBy(-pixels);

  /// Where what lies in [now] lay.
  Rect rect(Rect now) => steadyRect(now.shift(-rode));

  /// How the band that looks like [now] looked.
  BandLook band(BandLook now) => now.movedBy(-rode);

  /// What took to the screen what [now] takes there.
  Matrix4 transform(Matrix4 now) {
    final then = now.clone();
    final storage = then.storage;
    storage[12] = steady(storage[12] - rode.dx);
    storage[13] = steady(storage[13] - rode.dy);
    return then;
  }
}

/// A read's copy in an image held between frames: [rect] of the screen, in
/// logical pixels. A surface paints the part [readOf] gives.
@internal
final class ImageCopy extends PlacedCopy {
  /// The copy at [place] in [image], with the frost drawn into it.
  ImageCopy(this.image, this.place, this._baked);

  /// The image, shared with other copies of its frame.
  final ui.Image image;

  /// This copy in a clone of [image], for another read it serves.
  ImageCopy clone() => ImageCopy(image.clone(), place, _baked);

  @override
  final ImagePlace place;

  @override
  final double _baked;

  /// The screen rect the copy holds, in logical pixels.
  Rect get rect => place.rect;

  /// Where the copy lies in [image].
  @visibleForTesting
  Offset get debugOffset => place.at;

  /// The screen as the image was drawn, for the glass of [read].
  ScreenAsDrawn screenOf(GlassRead read) => ScreenAsDrawn(
    read.layout.rode - place.layout.rode,
    place.layout.view.devicePixelRatio,
  );

  /// Equal while the copy lies at the same place on the same grid.
  Object get placement => (place.at, place.share);

  /// The shader's size is the image's, scaled to the screen's device
  /// pixels (see [glassReading]).
  @override
  double get _texels => 1 / place.share;

  // The glass is painted over the image, as many times larger as the copy is
  // smaller, so a texel spans as many fragments as device pixels.
  @override
  PlacedReading glassReading(GlassBlur blur, {List<double>? bandFill}) {
    final share = place.share;
    return (
      reading: CopyReading(
        origin: place.zero,
        targetShare: 1,
        texels: share > 1 ? const StretchedTexels() : const OwnTexels(),
        copy: _lanesUnder(blur, bandFill),
        size: Size(
          image.width * share.toDouble(),
          image.height * share.toDouble(),
        ),
        image: image,
      ),
      zero: place.zero,
      covers: null,
    );
  }

  /// The part [shown] (screen logical pixels, inside [rect]) of the copy.
  ImagePart readOf(Rect shown) => ImagePart(this, shown);
}

/// One layer of the screen's pixels holding a read's copy for the part
/// of it inside a region, laid out as its [place] says.
@internal
final class CornerRead extends PlacedCopy {
  /// The copy [_copy] laid out at [place].
  CornerRead(this._copy, this.place);

  /// The copy laid out over its whole layer in the frame's scene.
  factory CornerRead.inFrame(ReplayedCopy copy) =>
      CornerRead(copy, CornerPlace.inFrame(copy.read.layout));

  final ReplayedCopy _copy;

  @override
  final CornerPlace place;

  /// The copy of [inner], whose glass this copy holds, where it lies inside
  /// this one, or null where none of it does.
  CornerRead? cornerOf(GlassRead inner) =>
      switch (CornerPlace.nestedIn(inner.layout, place)) {
        final held? => CornerRead(_copy.of(inner), held),
        null => null,
      };

  @override
  double get _baked => inPlace.sigma;

  /// The copy lies in the top-left corner of the layer the shader filters,
  /// at the screen's pixels or coarser.
  @override
  double get _texels => 1;

  // The glass filters the layer, whose texture and size the engine binds.
  @override
  PlacedReading glassReading(GlassBlur blur, {List<double>? bandFill}) {
    final perTexel = place.fragmentsPerTexel;
    return (
      reading: CopyReading(
        origin: place.fragmentOrigin,
        targetShare: place.targetShare,
        texels: perTexel > 1 ? CornerTexels(perTexel) : const OwnTexels(),
        copy: _lanesUnder(blur, bandFill),
        size: null,
        image: null,
      ),
      zero: place.zero,
      covers: place.covers,
    );
  }

  /// How `backdrop_frost.frag` reads the layer to cover [shown] (screen
  /// logical pixels) pixel by pixel, frosted for Impeller's blur by [frost]
  /// logical pixels less what the copy holds, or null where
  /// none of [shown] lies in it.
  ///
  /// [dissolve] is in the screen's logical rows.
  FrostSampling? frostSampling(
    Rect shown,
    double frost, {
    FrostDissolve dissolve = FrostDissolve.none,
  }) => place.frostSampling(
    shown,
    _frostLeft(frost),
    size: place.layerSize,
    dissolve: dissolve,
  );

  /// How `backdrop_band.frag` reads the layer to draw a band's frost over
  /// [shown] (screen logical pixels) pixel by pixel, its mask's rows
  /// [dissolve] in the screen's logical rows, or null where none of [shown]
  /// lies in it.
  FrostSampling? bandSampling(
    Rect shown, {
    FrostDissolve dissolve = FrostDissolve.none,
  }) => place.frostSampling(
    shown,
    0,
    size: place.layerSize,
    dissolve: dissolve,
  );

  /// What frosts the copy where it lies in the layer, at its own pixels, by
  /// the frost its layout holds there ([ReadLayout.bakedIn]), which glass
  /// then reads as it is; no filter where the glass frosts it fragment by
  /// fragment.
  late final InPlaceFrost inPlace = frostInPlace(place);

  /// What draws the copy's levels beside it where it lies in the layer, or
  /// null where it carries none.
  ///
  /// Its filters see the pixels of the target the layer is drawn into, as
  /// many times fewer than the layer's own coordinates count as the target
  /// is coarser than the screen. They draw only the fill cells the read's
  /// band and glass read; a kept plan keeps what its sites ask.
  late final CopyLevelPasses? levels = switch (place.levels) {
    final strip? => CopyLevelPasses.of(
      strip,
      place.levelAt,
      fills: place.fillDrawsFor(
        fillReads: _copy.read.fillReads,
        bandFillReads: _copy.read.bandFillReads,
      ),
    ),
    null => null,
  };

  late final ui.ImageFilter? _blurInPlace = blurInPlace(place);

  /// Adds the layer to [builder] with [filter] as its image filter, in
  /// coordinates [deviceToLocal] takes the screen's device pixels to. The
  /// copy passes through [inPlace] first, then through its [levels], and it
  /// keeps in [retained] what holds between scenes ([ReplayedCopy.addTo]).
  /// Returns the outermost engine layer. Where the layer is finer than the
  /// copy holding it, it is drawn at its own pixels and halved into that
  /// copy's ([CornerPlace.layerHalvings]).
  ///
  /// The filter is cut to [clip], in the screen's device pixels, a hair
  /// above and left of where it lies with the read's layers
  /// ([ImpellerLayers.nestedOriginBias]), or to [screenClip], in the
  /// screen's device pixels, exactly where it lies.
  ui.EngineLayer addToScene(
    ui.SceneBuilder builder,
    ui.ImageFilter filter,
    Matrix4 deviceToLocal,
    RetainedLayers retained, {
    ui.Path? clip,
    Rect? screenClip,
  }) {
    final inPlace = this.inPlace.filter;
    final levels = this.levels;
    final device = place.device;
    final copySize = place.copySize;
    final halvings = place.layerHalvings;
    ui.EngineLayer? outer;
    var toLocal = deviceToLocal;
    if (halvings > 0) {
      final corner = MatrixUtils.transformPoint(deviceToLocal, device.topLeft);
      outer = builder.pushOffset(corner.dx, corner.dy);
      for (var i = 0; i < halvings; i++) {
        builder.pushImageFilter(halvingFilter);
      }
      final scale = (1 << halvings).toDouble();
      toLocal = Matrix4.diagonal3Values(scale, scale, 1)
        ..translateByDouble(-corner.dx, -corner.dy, 0, 1)
        ..multiply(deviceToLocal);
    }
    final engine = builder.pushTransform(
      (toLocal.clone()..translateByDouble(
            -ImpellerLayers.nestedOriginBias,
            -ImpellerLayers.nestedOriginBias,
            0,
            1,
          ))
          .storage,
    );
    if (clip != null) builder.pushClipPath(clip, clipBehavior: Clip.hardEdge);
    if (screenClip != null) {
      const bias = ImpellerLayers.nestedOriginBias;
      builder.pushClipRect(
        screenClip.shift(const Offset(bias, bias)),
        clipBehavior: Clip.hardEdge,
      );
    }
    PinnedLayers.push(builder, filter, device.topLeft, place.layerSize);
    if (!kReleaseMode) {
      GlassWork.addPass(LiquidGlassPassKind.glass, passOver(place.layerSize));
      for (var i = 1; i <= halvings; i++) {
        GlassWork.addPass(
          LiquidGlassPassKind.halving,
          passOver(device.size / (1 << i).toDouble()),
        );
      }
    }
    drawThroughCopyPasses(
      builder,
      origin: device.topLeft,
      levels: levels,
      levelSize: place.levelsSize,
      blur: _blurInPlace,
      frost: inPlace,
      copySize: copySize,
      draw: () => _copy.addTo(
        builder,
        place,
        inPlace == null ? device.rect : device.topLeft & copySize,
        retained,
      ),
    );
    PinnedLayers.pop(builder);
    if (clip != null) builder.pop();
    if (screenClip != null) builder.pop();
    builder.pop();
    for (var i = 0; i < halvings; i++) {
      builder.pop();
    }
    if (halvings > 0) builder.pop();
    return outer ?? engine;
  }
}

/// What blurs a copy where it lies, by the most its glass blurs it, where it
/// carries no levels ([CopyPlace.blursInPlace]), or null: the shader then
/// reads it as it is.
///
/// NEAR: the glass blurs by one sigma over all of its face, and mixes in no
/// fill.
@internal
ui.ImageFilter? blurInPlace(CopyPlace place) {
  final wanted = place.layout.levels;
  if (wanted == null || !place.blursInPlace) return null;
  // The copy lies in its layer or image at its own pixels.
  final sigma =
      wanted.most *
      place.devicePixelRatio /
      place.share /
      ImpellerBlur.deliveredFraction;
  return ui.ImageFilter.blur(
    sigmaX: sigma,
    sigmaY: sigma,
    tileMode: glassBlurTileMode,
  );
}

/// Halves what it filters: a bilinear read at half the size lies between
/// the four pixels a pixel covers, so it takes their average.
@internal
final halvingFilter = ui.ImageFilter.matrix(
  Matrix4.diagonal3Values(0.5, 0.5, 1).storage,
  filterQuality: FilterQuality.low,
);

/// Adds what [draw] adds to [builder] through a placed copy's passes, from
/// [origin]: under its [levels], held to [levelSize], then Impeller's [blur]
/// where the copy has no room for levels, then its in-place [frost], each
/// held to [copySize].
@internal
void drawThroughCopyPasses(
  ui.SceneBuilder builder, {
  required Offset origin,
  required CopyLevelPasses? levels,
  required Size levelSize,
  required ui.ImageFilter? blur,
  required CopyFrost? frost,
  required Size copySize,
  required VoidCallback draw,
}) {
  if (!kReleaseMode) {
    if (levels != null) {
      GlassWork.addPass(LiquidGlassPassKind.levels, levels.workOver(levelSize));
    }
    if (blur != null) {
      GlassWork.addPass(LiquidGlassPassKind.blur, impellerBlurOver(copySize));
    }
    if (frost != null) {
      GlassWork.addPass(LiquidGlassPassKind.frost, frost.workOver(copySize));
    }
    GlassWork.addPass(
      LiquidGlassPassKind.copy,
      LiquidGlassPassWork(pixels: passOver(copySize).pixels),
    );
  }
  levels?.push(builder, origin, levelSize);
  if (blur != null) PinnedLayers.push(builder, blur, origin, copySize);
  frost?.push(builder, origin, copySize);
  draw();
  frost?.pop(builder);
  if (blur != null) PinnedLayers.pop(builder);
  levels?.pop(builder);
}
