import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/composer/pinned_layer.dart';
import 'package:liquid_glass_renderer/src/composer/read.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/impeller.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_blur.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';

/// How the final glass shader reads a copy (`reading`), with what the
/// glass's mapping needs of it: where the shader's fragment coordinate zero
/// lies on the screen, in device pixels (`zero`), and the screen rect in
/// logical pixels past which the read holds nothing and the shader mirrors
/// at it, or null where the glass's own bounds say (`covers`).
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
  /// [dissolve] is in the screen's logical rows.
  FrostSampling frostSampling(
    double frost, {
    FrostDissolve dissolve = FrostDissolve.none,
  }) {
    final image = _copy.image;
    return _copy.place.frostSampling(
      Size(image.width.toDouble(), image.height.toDouble()),
      _copy._frostLeft(frost),
      dissolve: dissolve,
    );
  }
}

// The lanes a place's copy was last read with: chrome over a scroll keeps
// its place and its blur.
final _lanesOf = Expando<(GlassBlur, List<double>)>();

/// A read's copy where glass reads it: laid out over a layer of the frame's
/// scene ([CornerRead]) or held in an image ([ImageCopy]).
@internal
sealed class PlacedCopy {
  const PlacedCopy();

  /// Where the copy lies.
  CopyPlace get place;

  double get _baked;

  double _frostLeft(double frost) => place.tapFrost(frost, baked: _baked);

  /// The texels of the texture the copy lies in to a pixel of the final
  /// shader's size.
  double get _texels;

  List<double> _copyLanes(GlassBlur blur) {
    if (_lanesOf[place] case (final held, final lanes) when held == blur) {
      return lanes;
    }
    final layout = place.layout;
    final lanes = copyLanes(
      strip: place.levels,
      blur: blur,
      frost: layout.frostLeftOut * layout.view.devicePixelRatio,
      at: place.levelAt,
      texels: _texels,
      share: place.share,
    );
    _lanesOf[place] = (blur, lanes);
    return lanes;
  }

  /// How the final shader reads the copy to blur it by [blur] from the
  /// levels beside it.
  PlacedReading glassReading(GlassBlur blur);
}

/// A read's copy in an image held between frames: [rect] of the screen, in
/// logical pixels. A surface paints the part [readOf] gives.
@internal
final class ImageCopy extends PlacedCopy {
  /// The copy at [place] in [image], with the frost drawn into it.
  ImageCopy(this.image, this.place, this._baked);

  /// The image, shared with other copies of its frame.
  final ui.Image image;

  @override
  final ImagePlace place;

  @override
  final double _baked;

  /// The screen rect the copy holds, in logical pixels.
  Rect get rect => place.rect;

  /// Where the copy lies in [image].
  @visibleForTesting
  Offset get debugOffset => place.at;

  /// Equal while the copy lies at the same place on the same grid.
  Object get placement => (place.at, place.share);

  /// The shader's size is the image's, scaled to the screen's device
  /// pixels (see [glassReading]).
  @override
  double get _texels => 1 / place.share;

  // The glass is painted over the image, as many times larger as the copy is
  // smaller, so a texel spans as many fragments as device pixels.
  @override
  PlacedReading glassReading(GlassBlur blur) {
    final share = place.share;
    return (
      reading: CopyReading(
        origin: place.zero,
        targetShare: 1,
        texels: share > 1 ? const StretchedTexels() : const OwnTexels(),
        copy: _copyLanes(blur),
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

  @override
  double get _baked => inPlace.sigma;

  /// The copy lies in the top-left corner of the layer the shader filters,
  /// at the screen's pixels or coarser.
  @override
  double get _texels => 1;

  // The glass filters the layer, whose texture and size the engine binds.
  @override
  PlacedReading glassReading(GlassBlur blur) {
    final perTexel = place.fragmentsPerTexel;
    return (
      reading: CopyReading(
        origin: Offset.zero,
        targetShare: place.targetShare,
        texels: perTexel > 1 ? CornerTexels(perTexel) : const OwnTexels(),
        copy: _copyLanes(blur),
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
  /// is coarser than the screen.
  late final CopyLevelPasses? levels = switch (place.levels) {
    final strip? => CopyLevelPasses.of(strip, place.levelAt),
    null => null,
  };

  /// What blurs the copy where it lies in the layer, by the most its glass
  /// blurs it, where the layer has no room for the copy's levels: the
  /// shader then reads it as it is.
  ///
  /// NEAR: the glass blurs by one sigma over all of its face, and mixes in
  /// no fill.
  late final ui.ImageFilter? _blurInPlace = switch (place.layout.levels) {
    final wanted? when place.blursInPlace => ui.ImageFilter.blur(
      sigmaX: _impellerSigma(wanted.most),
      sigmaY: _impellerSigma(wanted.most),
      tileMode: glassBlurTileMode,
    ),
    _ => null,
  };

  // The sigma, in the target's pixels, to ask of Impeller's blur for a blur
  // by [sigma] logical pixels.
  double _impellerSigma(double sigma) =>
      sigma *
      place.devicePixelRatio /
      place.targetShare /
      ImpellerBlur.deliveredFraction;

  /// Adds the layer to [builder] with [filter] as its image filter, in
  /// coordinates [deviceToLocal] takes the screen's device pixels to. The
  /// copy passes through [inPlace] first, then through its [levels], and it
  /// keeps in [retained] what holds between scenes ([ReplayedCopy.addTo]).
  /// Returns the outermost engine layer.
  ///
  /// The filter is cut to [clip], in the screen's device pixels, a hair
  /// above and left of where it lies with the read's layers
  /// ([ImpellerLayers.nestedOriginBias]), or to [screenClip], in the
  /// screen's device pixels, exactly where it lies.
  ui.TransformEngineLayer addToScene(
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
    final engine = builder.pushTransform(
      (deviceToLocal.clone()..translateByDouble(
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
    builder.pop();
    if (clip != null) builder.pop();
    if (screenClip != null) builder.pop();
    builder.pop();
    return engine;
  }
}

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
  levels?.push(builder, origin, levelSize);
  if (blur != null) PinnedLayers.push(builder, blur, origin, copySize);
  frost?.push(builder, origin, copySize);
  draw();
  frost?.pop(builder);
  if (blur != null) builder.pop();
  levels?.pop(builder);
}
