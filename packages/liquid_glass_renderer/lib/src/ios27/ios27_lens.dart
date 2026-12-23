import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_lens.dart';

/// The optics of a lens iOS lifts out of a held control, [lift] of the way
/// lifted, over [resting], the optics of the glass it rests as, as on iOS 27.2.
///
/// At rest a small lens (a switch's or a slider's thumb) bends what lies
/// under it by 50 and blurs it by 6, and a large lens rests clear. Lifted, a
/// lens's edge bends by a share of its short side over a bevel of another
/// share, a lens that [pulls] reads its surroundings in by up to 9 points
/// over 36, and a large lens parts colours at its rim ([lensParting]). A lens
/// of no known short side keeps the bevel of the glass it rests as.
@internal
@immutable
final class GlassLensLaw implements GlassOpticsLaw {
  /// The law of a lens [lift] of the way lifted over [resting].
  const GlassLensLaw({
    required this.lift,
    required this.small,
    required this.pulls,
    required this.resting,
  });

  /// How far the lens is lifted, from 0 at rest to 1.
  final double lift;

  /// Whether the lens is a switch's or a slider's thumb.
  final bool small;

  /// Whether the lens pulls in its surroundings as it lifts.
  final bool pulls;

  /// The optics of the glass the lens rests as.
  final GlassOptics resting;

  /// How far a lifted lens reads its surroundings in at its edge, and how
  /// deep from the edge the pull reaches, in logical pixels.
  static const lensPull = (amount: 9.0, depth: 36.0);

  @override
  GlassOptics opticsAt(double? shortSide) {
    final l = lift.clamp(0.0, 1.0);
    final base = resting.copyWith(
      blur: small ? 6 * (1 - l) : 0,
      lens: resting.lens.copyWith(
        pull: pulls ? lensPull.amount * l : 0,
        pullDepth: pulls ? lensPull.depth : 0,
        dispersion: 0,
      ),
    );
    if (shortSide == null) {
      return small ? base.copyWith(refractionAmount: 50 * (1 - l)) : base;
    }
    final lifted = (small ? 0.3 : 0.15) * shortSide;
    final bevel = (small ? 0.18 : 0.1) * shortSide;
    final parting = small ? null : lensParting(shortSide, lift: l);
    return base.copyWith(
      refractionAmount: small ? 50 + (lifted - 50) * l : lifted * l,
      refractionHeight: small
          ? resting.refractionHeight + (bevel - resting.refractionHeight) * l
          : bevel,
      lens: base.lens.copyWith(
        aberration: parting?.amount ?? 0,
        aberrationDepth: lensParting(shortSide).depth,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassLensLaw &&
      other.lift == lift &&
      other.small == small &&
      other.pulls == pulls &&
      other.resting == resting;

  @override
  int get hashCode => Object.hash(lift, small, pulls, resting);
}

/// The optics of the text loupe iOS raises over a caret, [open] of the way
/// open, as on iOS 27.2.
///
/// The loupe wears the glass of its open size, [shortSide], at every size:
/// its edge bends straight in by 0.3 of the short side over a bevel of
/// 0.095 of it (at most 60 over 20), and it parts colours by 0.012 of it,
/// fading over 0.135 of it. The bend and the parting grow with [open]; it
/// blurs nothing and pulls nothing in. Under [reduceTransparency] it bends
/// nothing; under [reduceMotion] it bends nothing and parts no colours.
@internal
@immutable
final class GlassLoupeLaw implements GlassOpticsLaw {
  /// The law of a loupe [open] of the way open.
  const GlassLoupeLaw({
    required this.open,
    required this.reduceTransparency,
    required this.reduceMotion,
  });

  /// How far the loupe is open, from 0 closed to 1.
  final double open;

  /// Whether the glass draws under Reduce Transparency.
  final bool reduceTransparency;

  /// Whether the glass draws under Reduce Motion.
  final bool reduceMotion;

  /// The short side of the open loupe, whose glass it wears at every size.
  static const double shortSide = 85;

  @override
  GlassOptics opticsAt(double? shortSide) {
    final o = reduceMotion ? 0.0 : open.clamp(0.0, 1.0);
    const s = GlassLoupeLaw.shortSide;
    return GlassOptics(
      refractionHeight: math.min(0.095 * s, 20),
      refractionAmount: math.min(0.3 * s, 60) * o,
      refractionFitsShape: false,
      lens: LiquidGlassLens(
        aberration: 0.012 * s * o,
        aberrationDepth: 0.135 * s,
      ),
      blur: 0,
      reduceTransparency: reduceTransparency,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassLoupeLaw &&
      other.open == open &&
      other.reduceTransparency == reduceTransparency &&
      other.reduceMotion == reduceMotion;

  @override
  int get hashCode => Object.hash(open, reduceTransparency, reduceMotion);
}

/// How far a lifted lens of short side [shortSide], lifted by [lift], parts
/// colours at its rim, in logical pixels (1/19 of the short side), and how
/// deep from the rim the parting fades to nothing (0.2 of it): the glass's
/// own and the content drawn over it alike.
@internal
({double amount, double depth}) lensParting(
  double shortSide, {
  double lift = 1,
}) => (amount: shortSide / 19 * lift, depth: 0.2 * shortSide);
