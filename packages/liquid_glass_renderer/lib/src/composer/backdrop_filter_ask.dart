import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:meta/meta.dart';

/// The ask of a backdrop filter drawn in [clip] with [blendMode], in the
/// coordinates of a layer at [place] on the screen, which [toScreen] maps
/// where the place is not [Shifted]: [filter]'s image filter reads as far
/// past the clip as its reach, or as its frost blurs, and a shader may draw
/// that frost over a copy instead.
///
/// A frosted read of a filter that draws over its backdrop comes from a
/// copy in the frame, which the shader frosts as it draws it; one that draws
/// otherwise, or is [imageOnly], from an image. [band], given what the
/// filter shows and the place's offset, makes a filter that draws over its
/// backdrop a band the glass over it can draw.
@internal
SiteAsk backdropFilterAsk({
  required Rect clip,
  required ScreenPlace place,
  required Matrix4 toScreen,
  required ResolvedBackdropFilter filter,
  required double devicePixelRatio,
  required BlendMode blendMode,
  bool imageOnly = false,
  BandLook? Function(Rect shown, Offset origin)? band,
  Object? paints,
}) {
  final dpr = devicePixelRatio;
  final frost = filter.frost;
  final reach = switch (frost) {
    final frost? => ImpellerBlur.reach(frost.sigma, dpr),
    null => filter.reach,
  };
  if (place is! Shifted) {
    return _backdropOnly(clip, toScreen, reach, paints);
  }
  final origin = place.offset;
  final shown = clip.shift(origin);
  final need = frost == null
      ? null
      : frostNeed(frost.sigma, devicePixelRatio: dpr);
  if (need == null) {
    return SiteAsk(
      drawn: shown,
      reads: shown.inflate(reach),
      look: FilterLook(
        key: null,
        need: const PlainNeed(),
        imageRead: FilteredImage(
          filter: filter.filter,
          clip: shown,
          blendMode: blendMode,
        ),
      ),
      noJoin: NoJoin.noGeometry,
      groupsBackdrop: false,
      paints: paints,
    );
  }
  final over = blendMode == BlendMode.srcOver;
  final bandLook = over ? band?.call(shown, origin) : null;
  return SiteAsk(
    drawn: shown,
    reads: shown.inflate(need.reachAt(dpr)),
    look: FilterLook(
      key: null,
      need: need,
      imageRead: over && !imageOnly ? null : const PlainImage(),
    ),
    role: bandLook == null ? null : BandSiteRole(bandLook),
    noJoin: bandLook == null ? NoJoin.noGeometry : null,
    groupsBackdrop: bandLook != null,
    paints: paints,
  );
}

/// The ask of an app's shader drawn in [clip] with [blendMode], which reads
/// [reach] logical pixels past it, in the coordinates of a layer at [place]
/// on the screen, which [toScreen] maps where the place is not [Shifted].
///
/// Its own copy is never reduced, and the copy of glass over it that draws
/// it again lies at the screen's pixels too, so its fragments are always the
/// screen's device pixels, from the corner of its layer in the copy. A
/// shader that composites otherwise than over its backdrop reads the
/// backdrop.
@internal
SiteAsk shaderFilterAsk({
  required Rect clip,
  required ScreenPlace place,
  required Matrix4 toScreen,
  required double reach,
  required BlendMode blendMode,
  Object? paints,
}) {
  if (place is! Shifted || blendMode != BlendMode.srcOver) {
    return _backdropOnly(clip, toScreen, reach, paints);
  }
  final shown = clip.shift(place.offset);
  return SiteAsk(
    drawn: shown,
    reads: shown.inflate(reach),
    noJoin: NoJoin.noGeometry,
    groupsBackdrop: false,
    paints: paints,
  );
}

// The ask of a filter that reads its backdrop alone: drawn in [clip], which
// [toScreen] maps, and reading [reach] logical pixels past it.
SiteAsk _backdropOnly(
  Rect clip,
  Matrix4 toScreen,
  double reach,
  Object? paints,
) {
  final drawn = MatrixUtils.transformRect(toScreen, clip);
  return SiteAsk(
    drawn: drawn,
    reads: drawn.inflate(reach),
    noJoin: NoJoin.noGeometry,
    groupsBackdrop: false,
    backdropOnly: true,
    paints: paints,
  );
}
