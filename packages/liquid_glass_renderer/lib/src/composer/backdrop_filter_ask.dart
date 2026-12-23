import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/site_placement.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_cause.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:meta/meta.dart';

/// The ask of a backdrop filter drawn in [clip] with [blendMode], in the
/// coordinates of a layer placed [at] on the screen: [filter]'s image filter
/// reads as far past the clip as its reach, or as its frost blurs, and a
/// shader may draw that frost over a copy instead.
///
/// A frosted read of a filter that draws over its backdrop comes from a
/// copy in the frame, which the shader frosts as it draws it; one that draws
/// otherwise, or is [imageOnly], from an image. [band], given what the
/// filter shows and the place's scale, makes a filter that draws over its
/// backdrop a band the glass over it can draw.
///
/// Under a scale a blur follows ([Scaled.blurScale]) a frost or a band the
/// shader draws is the one of the screen that the scale widens, so a copy
/// serves it as it serves one moved by an offset. A frost the shader does not
/// draw reads the backdrop there.
///
/// An app's color filter that draws over its backdrop reads only the pixel
/// it draws, so a copy at the screen's pixels serves it, as it serves an
/// app's shader, and under a scale too: the pixel it reads is the one it
/// draws whatever the scale.
@internal
SiteAsk backdropFilterAsk({
  required Rect clip,
  required SitePlacement at,
  required ResolvedBackdropFilter filter,
  required double devicePixelRatio,
  required BlendMode blendMode,
  bool imageOnly = false,
  BandLook? Function(Rect shown, double scale)? band,
  Object? paints,
}) {
  final dpr = devicePixelRatio;
  final frost = filter.frost;
  final reach = switch (frost) {
    final frost? => ImpellerBlur.reach(frost.sigma, dpr),
    null => filter.reach,
  };
  final shown = at.shown(clip);
  if (at.place is Turned) {
    return _backdropOnly(
      shown,
      reach,
      paints,
      LiquidGlassBackdropCause.turned,
    );
  }
  if (colorOverCopy(filter, blendMode, imageOnly: imageOnly) != null) {
    return SiteAsk(
      drawn: shown,
      reads: shown,
      noJoin: NoJoin.noGeometry,
      pointwise: true,
      paints: paints,
    );
  }
  final over = blendMode == BlendMode.srcOver;
  final scale = at.scale;
  final bandLook = over && frost != null && scale != null
      ? band?.call(shown, scale)
      : null;
  final need = switch ((frost, bandLook, scale)) {
    (_, final look?, _) => bandNeed(look.band, devicePixelRatio: dpr),
    (final frost?, null, final scale?) => frostNeed(
      frost.scaledBy(scale).sigma,
      devicePixelRatio: dpr,
    ),
    _ => null,
  };
  if (need == null && at.place is! Shifted) {
    return _backdropOnly(
      shown,
      reach,
      paints,
      LiquidGlassBackdropCause.scaled,
    );
  }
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
      paints: paints,
    );
  }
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
    paints: paints,
  );
}

/// The ask of an app's shader drawn in [clip] with [blendMode], which reads
/// [reach] logical pixels past it, in the coordinates of a layer placed [at]
/// on the screen.
///
/// Its own copy is never reduced, and the copy of glass over it that draws
/// it again lies at the screen's pixels too, so its fragments are always the
/// screen's device pixels, from the corner of its layer in the copy. A
/// shader that composites otherwise than over its backdrop reads the
/// backdrop.
@internal
SiteAsk shaderFilterAsk({
  required Rect clip,
  required SitePlacement at,
  required double reach,
  required BlendMode blendMode,
  Object? paints,
}) {
  final shown = at.shown(clip);
  if (at.place is Shifted && blendMode == BlendMode.srcOver) {
    return SiteAsk(
      drawn: shown,
      reads: shown.inflate(reach),
      noJoin: NoJoin.noGeometry,
      paints: paints,
    );
  }
  return _backdropOnly(shown, reach, paints, switch (at.place) {
    Turned() => LiquidGlassBackdropCause.turned,
    Scaled() => LiquidGlassBackdropCause.scaled,
    Shifted() => LiquidGlassBackdropCause.blendMode,
  });
}

/// The app's color filter of [filter] where a copy at the screen's pixels
/// serves it, which it does unless [imageOnly]: composited with [blendMode]
/// [BlendMode.srcOver], it draws over its backdrop and reads only the pixel
/// it draws.
@internal
ui.ColorFilter? colorOverCopy(
  ResolvedBackdropFilter filter,
  BlendMode blendMode, {
  bool imageOnly = false,
}) => blendMode == BlendMode.srcOver && !imageOnly ? filter.color : null;

// The ask of a filter that reads its backdrop alone for [cause]: drawn in
// [drawn] of the screen, and reading [reach] logical pixels past it.
SiteAsk _backdropOnly(
  Rect drawn,
  double reach,
  Object? paints,
  LiquidGlassBackdropCause cause,
) {
  return SiteAsk(
    drawn: drawn,
    reads: drawn.inflate(reach),
    noJoin: NoJoin.noGeometry,
    backdropOnly: cause,
    paints: paints,
  );
}
