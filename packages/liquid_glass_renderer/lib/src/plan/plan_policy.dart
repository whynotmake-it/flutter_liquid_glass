import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';

/// Decisions a person made once, from the measured trades of how copies are
/// drawn to the bounds of a frame's plan. Only tests replace them, through
/// `debugGlassPolicy`.
@immutable
final class PlanPolicy {
  /// Creates a policy.
  const PlanPolicy({
    this.maxPasses = 24,
    this.maxShapes = geometryMaxShapesPerDraw,
    this.shaderBlurs = true,
    this.maxCopyShare = 4,
    this.maxFrostShare = 16,
    this.passPixels = 345714,
    this.deadWeight = 3 / 7,
    this.imagePasses = 7.438,
    this.clipDeadRatio = 1.3,
  });

  /// Shapes one shared atlas can hold.
  final int maxShapes;

  /// Passes a frame may issue before reads move to images. Counted as
  /// `GlassRead.passes` counts them: a read whose copy passes through
  /// levels or a frost is two to four (`CornerPlace.passes`).
  final int maxPasses;

  /// Whether shaders draw the blurs of copies: glass blurs a copy it reads
  /// and mixes in its fill from the copy's levels, and fake glass and scroll
  /// edge bands frost their copies through a shader; without, a copy is
  /// blurred or filtered as the backdrop is and glass draws no fill. Glass
  /// picks its final shader by it.
  ///
  /// NEAR, for glass: one bilinear read of a level (`CopyLevelPasses`) is
  /// not Impeller's blur, and its peak sits up to half a cell of the level
  /// off, by where the screen's grid falls. Over the white bars of the host
  /// test at a device pixel ratio of 1, glass blurred all over by the sigma
  /// Impeller's blur delivers, with no fill (a fixed blur), by 3 to 20
  /// px over copies of 1 to 4 device px a pixel, differs from the backdrop
  /// filter by 0.3 to 0.9 channel levels on average, 8 to 12 at the 99th
  /// percentile and at most 20 to 31. The backdrop draws no fill and one
  /// sigma for the whole face, so the paths differ by the recipe's ramp and
  /// fill besides. In return the copy takes at most two passes for its
  /// levels, whatever the blur and the fill.
  ///
  /// NEAR, for a frost of a copy: the shader weighs every pixel of the copy
  /// the frost reaches (_latticeTaps in copy_frost.dart), so a point under
  /// the frost stays one point. Over colored rows and white lines under a
  /// scroll edge frost, the bands differ from the copy filtered as the
  /// backdrop by at most 11 channel levels at a device pixel ratio of 2.625
  /// and 6 at 3. Fake glass with 6 px of frost
  /// over the test font's white blocks, the hardest edges a frost meets,
  /// differs by at most 20 at 2.625 (13 for the filtered copy); at 3 the
  /// frost is too wide for the shader and the copy stays filtered. In return
  /// the copy takes no blur passes and, once the frost spans 3.6 device px,
  /// holds a quarter of the pixels or fewer; a change of the color matrix
  /// alone, as a band or a glass fades in, keeps it.
  final bool shaderBlurs;

  /// How many device pixels along each side one pixel of a copy stands for
  /// at most. A copy Impeller blurs takes at most 2 of them
  /// ([CopyNeed.blurred]); one glass blurs from its levels takes them from
  /// its least blur ([CopyNeed.levelled]), and one a frost shader frosts
  /// from the frost ([CopyNeed.edgeFrost]). 8 gave no clear GPU gain on the
  /// Pixel 6a.
  final int maxCopyShare;

  /// How many device pixels along each side one pixel of a frost shader's
  /// copy may stand for where [maxCopyShare] leaves the frost too wide for
  /// the shader ([CopyNeed.edgeFrost]): the copy shrinks only as far as the
  /// frost fits, where the shader frosts it in the frame, and a frost wider
  /// still reads an image filtered as the backdrop would be. An image is a
  /// render of its own every frame its content moves: on the Pixel 6a a
  /// frost of 7 on a 2.625x screen took two of them a frame, 7.6 ms of the
  /// raster thread.
  ///
  /// With 16 that frost took about 15 % fewer of the app's CPU cycles than
  /// its image read, drew some 40 mW less on the GPU rail, 50 less on the
  /// CPU's and 27 less on the memory's, and the app's GPU time fell from 26.5
  /// % of the frame to 19.5 (two alternated rounds under a scrolling list).
  final int maxFrostShare;

  /// How many device pixels of copy one read is worth: glass beside a read
  /// joins it while the pixels the shared copy grows by, at its size, and
  /// [deadWeight] of the pixels of the shared quad nothing draws in stay
  /// below it.
  ///
  /// One read is a pass on the GPU and a filter on the raster thread. The
  /// number signs the in-launch pairs of 2026-11-05 on the Pixel 6a: 12
  /// buttons scattered over a page share a read, a group over the whole
  /// screen does not, a band under glass joins it and dead area in a menu
  /// at full resolution keeps it apart. It is a read's 0.121 GPU ms over
  /// the 0.35 a million copied pixels took there; the pairs disagree with
  /// any one price of a pixel, so this is a join rule, not a prediction.
  final double passPixels;

  /// How much a pixel of a shared quad that nothing draws in weighs against
  /// a copied one ([passPixels]): 0.15 GPU ms a million against 0.35 on the
  /// Pixel 6a.
  final double deadWeight;

  /// How many reads one image is worth: a read of [passPixels] or fewer
  /// holds still that many frames before it moves to an image, a larger one
  /// fewer ([imageRent]). An image took 0.9 GPU ms on the Pixel 6a, its
  /// target and its submit, a read 0.121.
  final double imagePasses;

  /// How much larger than all its glass a read's quad may be before the
  /// glass cuts the quad to itself, each glass with [clipApron] device pixels
  /// around it: rejecting the pixels no glass paints saved 0.6 ms of GPU
  /// time over twelve buttons on the Pixel 6a.
  final double clipDeadRatio;

  /// The device pixels a quad cut to its glass keeps around each glass
  /// ([clipDeadRatio]), for its antialiased edge.
  static const double clipApron = 2;

  /// This policy with the given decisions replaced.
  PlanPolicy copyWith({
    int? maxPasses,
    int? maxShapes,
    bool? shaderBlurs,
    int? maxCopyShare,
    int? maxFrostShare,
    double? passPixels,
    double? deadWeight,
    double? imagePasses,
    double? clipDeadRatio,
  }) => PlanPolicy(
    maxPasses: maxPasses ?? this.maxPasses,
    maxShapes: maxShapes ?? this.maxShapes,
    shaderBlurs: shaderBlurs ?? this.shaderBlurs,
    maxCopyShare: maxCopyShare ?? this.maxCopyShare,
    maxFrostShare: maxFrostShare ?? this.maxFrostShare,
    passPixels: passPixels ?? this.passPixels,
    deadWeight: deadWeight ?? this.deadWeight,
    imagePasses: imagePasses ?? this.imagePasses,
    clipDeadRatio: clipDeadRatio ?? this.clipDeadRatio,
  );

  @override
  bool operator ==(Object other) =>
      other is PlanPolicy &&
      other.maxPasses == maxPasses &&
      other.maxShapes == maxShapes &&
      other.shaderBlurs == shaderBlurs &&
      other.maxCopyShare == maxCopyShare &&
      other.maxFrostShare == maxFrostShare &&
      other.passPixels == passPixels &&
      other.deadWeight == deadWeight &&
      other.imagePasses == imagePasses &&
      other.clipDeadRatio == clipDeadRatio;

  @override
  int get hashCode => Object.hash(
    maxPasses,
    maxShapes,
    shaderBlurs,
    maxCopyShare,
    maxFrostShare,
    passPixels,
    deadWeight,
    imagePasses,
    clipDeadRatio,
  );

  /// The device pixels a copy of [footprint] at [share] takes on a screen
  /// of [devicePixelRatio].
  static double copyPixels(
    Rect footprint,
    int share,
    double devicePixelRatio,
  ) =>
      footprint.width *
      footprint.height *
      devicePixelRatio *
      devicePixelRatio /
      (share * share);

  /// How many frames a read over [footprint] at [share] must hold still to
  /// pay for its image, which spares the frame its [passes]: [imagePasses]
  /// over the reads the frame spares, each of its copy's pixels counted as
  /// [passPixels] count them.
  int imageRent(
    Rect footprint,
    int share, {
    required double devicePixelRatio,
    int passes = 1,
  }) => math.max(
    1,
    (imagePasses /
            (passes +
                copyPixels(footprint, share, devicePixelRatio) / passPixels))
        .ceil(),
  );
}

/// What a frame's plan is compiled under beside its sites and the layers
/// under them: a plan stands or is kept for a later frame only under an equal
/// basis.
@immutable
final class PlanBasis {
  /// Creates a basis.
  const PlanBasis({
    required this.screen,
    required this.devicePixelRatio,
    this.policy = const PlanPolicy(),
    this.copies = true,
    this.explain = false,
  });

  /// The screen in logical pixels, the most room an image can take.
  final Rect screen;

  /// The screen's device pixels per logical pixel.
  final double devicePixelRatio;

  /// The decisions the plan keeps to.
  final PlanPolicy policy;

  /// Whether glass reads copies of what lies under it; without, every read is
  /// the backdrop's.
  final bool copies;

  /// Whether the plan says why it is what it is (`GlassPlan.notes`).
  final bool explain;

  @override
  bool operator ==(Object other) =>
      other is PlanBasis &&
      other.screen == screen &&
      other.devicePixelRatio == devicePixelRatio &&
      other.policy == policy &&
      other.copies == copies &&
      other.explain == explain;

  @override
  int get hashCode =>
      Object.hash(screen, devicePixelRatio, policy, copies, explain);
}

/// The decisions glass keeps to outside release builds ([glassPolicy]), so a
/// test can draw the other side of a trade or reach a path an app reaches
/// only in a crowd, such as reads moved to images. A test sets it and puts
/// it back.
@visibleForTesting
PlanPolicy debugGlassPolicy = const PlanPolicy();

/// The decisions glass keeps to: the shipped policy in release builds,
/// [debugGlassPolicy] in others.
@internal
PlanPolicy get glassPolicy =>
    kReleaseMode ? const PlanPolicy() : debugGlassPolicy;
