import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/composer/glass_form.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_cause.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/rendering/transform_tracking_render_object_mixin.dart';

/// Whether a debug build prints, once for each glass and backdrop filter,
/// that it has read the screen behind it for a second of frames for a cause
/// the app controls, where the frame's composer plans its view.
///
/// Each such read takes the frame offscreen on Impeller, a pass over the
/// whole screen, where a copy of what lies under the glass costs a share of
/// it. The causes it names are a rotation or skew, a scale a copy does not
/// follow, an app's shader composited otherwise than over, and a layer under
/// the glass that a copy cannot draw. An animation that turns glass for a
/// moment passes unnamed, and so does a read the composer keeps to the
/// backdrop because that is the cheaper way.
///
/// It also names glass that an opacity held part way over what changes, which
/// draws an image of what lies under it anew in every frame.
bool debugWarnLiquidGlassBackdropReads = true;

/// The frames in a row a site reads the backdrop for one cause before it is
/// named.
@internal
const backdropWarningFrames = 60;

final _streaks = Expando<_Streak>('backdrop streak');

/// Counts a frame of [plan] on [form] for every site whose read takes the
/// backdrop, or an image drawn anew, for a cause the app controls, and prints
/// the warning of each whose frames in a row for that cause reach
/// [backdropWarningFrames].
@internal
void debugWarnBackdropReads(GlassPlan plan, GlassForm form) {
  for (final read in plan.reads) {
    switch (read.source) {
      case BackdropRead(:final cause):
        final advice = _advice(cause, () => form.whyLimited(read.lead));
        if (advice == null) continue;
        final (because, instead) = advice;
        _count(
          form,
          read,
          cause,
          'has read the screen behind it for $backdropWarningFrames frames in '
          'a row, because $because. On Impeller each such read takes the '
          'frame offscreen, a pass over the whole screen; $instead.',
        );
      case ImageRead(held: false)
          when read.lead.state.fades && read.lead.ask.look.glass != null:
        _count(
          form,
          read,
          LiquidGlassBackdropCause.fades,
          'has drawn a new image of what lies under it for '
          '$backdropWarningFrames frames in a row, because an opacity over it '
          'stands part way while that changes. LiquidGlassVisibility fades '
          'glass and what it holds in place of an Opacity, and draws none.',
        );
      case _:
        break;
    }
  }
}

void _count(
  GlassForm form,
  GlassRead read,
  LiquidGlassBackdropCause cause,
  String says,
) {
  final node = form.siteNodes[read.lead.index];
  final streak = _streaks[node.site] ??= _Streak();
  if (!streak.count(cause, form.frame)) return;
  debugPrint(
    'liquid_glass_renderer: ${_ownerOf(node)} $says Set '
    'debugWarnLiquidGlassBackdropReads to false to silence this.',
  );
}

// The frames in a row a site has read the backdrop for one cause, and the
// causes it was named for.
final class _Streak {
  LiquidGlassBackdropCause? _cause;
  int _last = -1;
  int _frames = 0;
  final _named = <LiquidGlassBackdropCause>{};

  // Counts [frame], read for [cause]: true the first time the frames in a
  // row for [cause] reach the warning.
  bool count(LiquidGlassBackdropCause cause, int frame) {
    if (cause != _cause || frame != _last + 1) {
      _cause = cause;
      _frames = 0;
    }
    _last = frame;
    _frames++;
    return _frames >= backdropWarningFrames && _named.add(cause);
  }
}

// Why a read takes the backdrop for [cause] and what would read a copy, or
// null where the app does not choose it: over glass that reads the backdrop,
// the warning names that glass; a fading read keeps to the backdrop as the
// cheaper way; and copies are a build's or a test's choice.
(String, String)? _advice(
  LiquidGlassBackdropCause cause,
  String? Function() under,
) => switch (cause) {
  LiquidGlassBackdropCause.turned => (
    'its layer is rotated, skewed or seen in perspective',
    'glass and filters that are moved, or scaled alike along both axes, '
        'read a copy instead',
  ),
  LiquidGlassBackdropCause.scaled => (
    'its layer is scaled in a way a copy does not follow',
    'a scale about alike along both axes, or a frost or a color filter in '
        'place of another image filter, reads a copy instead',
  ),
  LiquidGlassBackdropCause.blendMode => (
    'it is a shader composited otherwise than over what lies under it',
    'a shader composited with BlendMode.srcOver reads a copy instead',
  ),
  LiquidGlassBackdropCause.undrawableUnder => (
    'a layer under it cannot be copied (${under() ?? 'a texture'})',
    'keep platform views, textures and backdrop filters out from under glass, '
        'and register container layer types with '
        'LiquidGlassUnderlay.registerLayer',
  ),
  LiquidGlassBackdropCause.overBackdropGlass ||
  LiquidGlassBackdropCause.fades ||
  LiquidGlassBackdropCause.offScreen ||
  LiquidGlassBackdropCause.copiesOff => null,
};

Object _ownerOf(SiteNode node) => switch (node.layer) {
  TransformTrackingLayer(:final tracked?) => tracked.debugCreator ?? tracked,
  final layer => layer.debugCreator ?? layer,
};
