import 'dart:math';
import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/impeller.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:meta/meta.dart';

// The largest sigma, in the copy's own pixels, the shader frosts by. Its taps
// lie about a sigma apart, so a wider frost shows hard edges as faint copies:
// they show at 5 copy pixels in the host test and not at 3.4.
const double _shaderFrostTexels = 3.5;

// A copy blurred by at least this many of its own pixels is drawn as the blur
// leaves it at a fraction of the screen's pixels: sampled back up, it adds a
// tent of its pixel's width to a blur many times wider.
const double _blurredCopySigma = 2.5;

// The share a copy of glass with a fitted blur takes at least, on a screen
// of at least this many device pixels per point ([CopyNeed.levelled]).
const int _coarseCopyShare = 2;
const double _coarseCopyMinRatio = 2.5;

// How many device pixels along each side one pixel of a copy holds that the
// shader frosts for Impeller's blur by [sigma] device pixels, or null when
// the frost is too wide for it even at [fitShare]: the first whose pixels the
// frost spans by at most 3.5, up to [fitShare], then, below [maxShare],
// doubled while the frost still spans [minTexels] of its pixels.
int? _shaderFrostShare(
  double sigma, {
  required double minTexels,
  required int maxShare,
  required int fitShare,
}) {
  final delivered = sigma * ImpellerBlur.deliveredFraction;
  var share = 1;
  while (share < max(maxShare, fitShare) &&
      delivered / share > _shaderFrostTexels) {
    share *= 2;
  }
  if (delivered <= 0 || delivered / share > _shaderFrostTexels) return null;
  while (share < maxShare && delivered / (share * 2) >= minTexels) {
    share *= 2;
  }
  return share;
}

// The sigma, in device pixels, the shaders' taps frost a copy by for
// Impeller's blur by [sigma] device pixels, where each pixel of the copy
// holds [share] device pixels along each side.
//
// The taps frost by what the copy leaves: a pixel of a smaller copy averages
// k x k device px (a box), every bilinear tap adds a tent of a copy pixel,
// and Gaussians add in variance.
double _frostResidual(double sigma, {required int share}) {
  final delivered = sigma * ImpellerBlur.deliveredFraction;
  final carried = share * share * (bilinearTapVariance + copyPixelBox(share));
  return sqrt(max(delivered * delivered - carried, 0));
}

/// What glass blurs the copy it reads by, in logical pixels: the least and
/// the most sigma of its blur inside the glass, and the sigma of the wide
/// blur it mixes in, its fill (0 for none), and of a scroll edge's fill. The
/// read lays out the levels they take beside its copy ([LevelStrip]).
@immutable
final class CopyLevels {
  /// Levels for a blur from [least] to [most], a fill of [fill] and a scroll
  /// edge's fill of [bandFill], read [margin] past the glass.
  const CopyLevels({
    this.least = 0,
    this.most = 0,
    this.fill = 0,
    this.bandFill = 0,
    this.margin,
  });

  /// The least sigma the glass blurs by inside, past its edge's fringe.
  final double least;

  /// The most sigma the glass blurs by.
  final double most;

  /// The sigma of the fill, 0 for none.
  final double fill;

  /// The sigma of the fill a scroll edge mixes into its frost, 0 for none:
  /// a level of its own, as glass that draws the band beside it fills by
  /// another sigma.
  final double bandFill;

  /// How far past the glass the copy holds what lies under it, in logical
  /// pixels, or null for as far as the blur reaches; the blur reads the
  /// copy's edge past it (`BlurRecipe.margin`).
  ///
  /// A level's cells the copy's edge cuts average what the copy holds
  /// (copy_levels.frag), so they change smoothly as the glass moves.
  final double? margin;

  /// Whether the glass blurs what it shows.
  bool get blurs => most > 0;

  /// How far, in logical pixels, the coarsest level's blur reads past what
  /// it covers: three of its sigmas, past which a Gaussian adds less than a
  /// level shows.
  double get reach => 3 * most;

  /// Whether the glass mixes a fill in.
  bool get fills => fill > 0;

  /// The levels that serve both these and [other]: from the lesser least
  /// blur of the two that blur to the greater most, this fill, the scroll
  /// edge's fill of either, and the farther margin.
  CopyLevels joining(CopyLevels other) => CopyLevels(
    least: !blurs
        ? other.least
        : !other.blurs
        ? least
        : min(least, other.least),
    most: max(most, other.most),
    fill: fill,
    bandFill: max(bandFill, other.bandFill),
    margin: switch ((margin, other.margin)) {
      (final a?, final b?) => max(a, b),
      _ => null,
    },
  );

  /// These levels for glass that adds [frost] to its blur ([blurAdding]);
  /// its fills and margin stay.
  CopyLevels adding(double frost) => frost <= 0
      ? this
      : CopyLevels(
          least: blurAdding(least, frost),
          most: blurAdding(most, frost),
          fill: fill,
          bandFill: bandFill,
          margin: margin,
        );

  @override
  bool operator ==(Object other) =>
      other is CopyLevels &&
      other.least == least &&
      other.most == most &&
      other.fill == fill &&
      other.bandFill == bandFill &&
      other.margin == margin;

  @override
  int get hashCode => Object.hash(least, most, fill, bandFill, margin);
}

/// [sigma] with [frost] added, as Gaussians add: what glass blurring by
/// [sigma] blurs by where its copy leaves [frost] to it.
double blurAdding(double sigma, double frost) =>
    sqrt(sigma * sigma + frost * frost);

/// What a site needs of a copy of its backdrop: how many device pixels along
/// each side one pixel of the copy may stand for, and whether a frost's
/// shader frosts it ([FrostNeed]), glass or a scroll edge blurs it from
/// levels it carries ([LevelNeed]), or it is read as it is ([PlainNeed]).
///
/// A site states the most a copy may be reduced for it; the read joining
/// sites takes the least of their shares, and its [ReadLayout] decides the
/// copy's grid.
@immutable
sealed class CopyNeed {
  const CopyNeed({required this.share});

  /// The need of a copy Impeller blurs by at least [sigma] logical pixels
  /// along each axis: halved while the blur spans 2.5 of its pixels, to at
  /// most [maxShare] and 2.
  ///
  /// NEAR: a copy drawn at half size differs from the full one by at most 10
  /// channel levels on the Pixel 6a (5 in the scroll scene, 10 under the
  /// crowd of buttons), and by 4 in the host test of white text under 8 px
  /// of frost at dpr 1. In return the Pixel's rails spend 7 % less on a dot
  /// or the Liquid tab and 32 % less under the crowd. A quarter size differs
  /// by 15 on the Liquid tab and saves no more.
  factory CopyNeed.blurred(
    double sigma, {
    required double devicePixelRatio,
    required int maxShare,
  }) {
    var share = 1;
    while (share * 2 <= min(maxShare, 2) &&
        sigma * devicePixelRatio / (share * 2) >= _blurredCopySigma) {
      share *= 2;
    }
    return PlainNeed(share: share);
  }

  /// The need of glass that blurs an unblurred copy from [levels]: halved
  /// while its least blur spans two pixels of the copy, to at most
  /// [maxShare]. Glass whose blur follows iOS 27's [fittedBlur] reads at
  /// least half the screen's pixels on a screen of 2.5 or more, and glass
  /// whose recipe gives iOS's [captureShare] is drawn at least that coarse,
  /// [maxShare] or not.
  ///
  /// A blur narrower than two of the copy's pixels mixes the copy itself
  /// in, whose pixels show as the page moves under the glass: against a
  /// Gaussian under sub-pixel shifts, 29 to 73 levels off below it and 2 to
  /// 10 above, glass of 64 to 90 points on a replica of the levels.
  ///
  /// iOS captures what lies under glass at half the screen's pixels, which a
  /// screen of 2.5 device pixels per point or more shows that soft. Against
  /// native glass 63 points high over hard cells, glass with a fitted blur
  /// lies 2.0 levels off so and 3.4 at the screen's pixels (dark glass 1.1
  /// and 4.0).
  factory CopyNeed.levelled(
    CopyLevels levels, {
    required double devicePixelRatio,
    required int maxShare,
    bool fittedBlur = false,
    int? captureShare,
  }) {
    final atLeast = fittedBlur && devicePixelRatio >= _coarseCopyMinRatio
        ? _coarseCopyShare
        : 1;
    var share = max(min(atLeast, maxShare), captureShare ?? 1);
    while (share * 2 <= maxShare &&
        levels.least * devicePixelRatio / (share * 2) >= 2) {
      share *= 2;
    }
    return LevelNeed(levels, share: share);
  }

  /// The need of a frost filter or fake glass whose frost shader frosts an
  /// unblurred copy by [sigma] logical pixels, to at most [maxShare], or to
  /// at most [fitShare] where the frost is too wide for the shader at
  /// [maxShare], or null where it is too wide at [fitShare] too. A copy whose
  /// pixels the frost spans by less than 1.5 is not halved again: drawn
  /// smaller, its edges show through the frost.
  static FrostNeed? edgeFrost(
    double sigma, {
    required double devicePixelRatio,
    required int maxShare,
    required int fitShare,
  }) => switch (_shaderFrostShare(
    sigma * devicePixelRatio,
    minTexels: 1.5,
    maxShare: maxShare,
    fitShare: fitShare,
  )) {
    final share? => FrostNeed(sigma, share: share),
    null => null,
  };

  /// Device pixels along each side one pixel of the copy may stand for.
  final int share;

  /// The frost a frost's shader draws over the copy, in logical pixels;
  /// none but for a [FrostNeed].
  double get shaderFrost => 0;

  /// Whether a frost shader draws over the copy ([shaderFrost]), where
  /// otherwise the copy holds the filtered backdrop.
  bool get frostedByShader => false;

  /// What glass blurs the copy by; none but for a [LevelNeed].
  CopyLevels? get levels => null;

  /// The least blur, in logical pixels, a shader draws over all of the
  /// copy it shows: a frost filter's frost, or the least blur of glass or
  /// of a scroll edge.
  double get leastBlur;

  /// The logical pixels a shader frosting or blurring the copy reads around a
  /// region on a screen of [devicePixelRatio]. A blur reads three sigmas
  /// out, or its levels' margin where that is less; the fill reads the
  /// copy's edge for what lies past it.
  ///
  /// A copy drawn at the screen's pixels in place of the ones asked reaches
  /// less: its taps lie at most a sigma wider and its pixel is smaller.
  double reachAt(double devicePixelRatio);
}

/// A copy read as it is, or blurred by Impeller.
final class PlainNeed extends CopyNeed {
  /// A copy of [share] device pixels a pixel.
  const PlainNeed({super.share = 1});

  @override
  double get leastBlur => 0;

  @override
  double reachAt(double devicePixelRatio) => 0;

  @override
  bool operator ==(Object other) => other is PlainNeed && other.share == share;

  @override
  int get hashCode => Object.hash(PlainNeed, share);
}

/// A copy glass blurs from [levels] it carries beside it.
final class LevelNeed extends CopyNeed {
  /// A copy blurred from [levels], of [share] device pixels a pixel.
  const LevelNeed(this.levels, {super.share = 1});

  @override
  final CopyLevels levels;

  @override
  double get leastBlur => levels.least;

  @override
  double reachAt(double devicePixelRatio) {
    if (!levels.blurs) return 0;
    final blur = levels.reach;
    final margin = levels.margin;
    return (margin == null ? blur : min(blur, margin)) +
        share / devicePixelRatio;
  }

  @override
  bool operator ==(Object other) =>
      other is LevelNeed && other.share == share && other.levels == levels;

  @override
  int get hashCode => Object.hash(LevelNeed, share, levels);
}

/// A copy fake glass's or a frost filter's shader frosts by [shaderFrost].
final class FrostNeed extends CopyNeed {
  /// A copy frosted by [shaderFrost] logical pixels, of [share] device
  /// pixels a pixel.
  const FrostNeed(this.shaderFrost, {super.share = 1})
    : assert(shaderFrost > 0, 'A frost need frosts.');

  @override
  final double shaderFrost;

  @override
  bool get frostedByShader => true;

  @override
  double get leastBlur => shaderFrost;

  @override
  double reachAt(double devicePixelRatio) =>
      (frostTapReach *
              _frostResidual(shaderFrost * devicePixelRatio, share: share) +
          share) /
      devicePixelRatio;

  @override
  bool operator ==(Object other) =>
      other is FrostNeed &&
      other.share == share &&
      other.shaderFrost == shaderFrost;

  @override
  int get hashCode => Object.hash(FrostNeed, share, shaderFrost);
}

/// The frost, in logical pixels, a read's copy holds, frosted once at its own
/// pixels so the frost filter or fake glass over it takes one read per
/// fragment in place of its taps, or 0 where the shader frosts it.
///
/// Only a copy that every reader frosts by at least [shaderFrost] holds it, at
/// fewer pixels than the screen's: at the screen's pixels the frost costs
/// more than the taps it saves. A coarser copy holds it whether or not it
/// holds glass: left to the shader's sparse taps, a frost of 8 over glass in
/// a copy of 8 x 8 pixels drew the copy's pixels as blocks, and an image of
/// the copy and the copy in the frame stood 57 levels apart, now 27
/// (read_source_fuzz.txt, seed 7). Glass blurs from the levels beside its
/// copy, which stays unfrosted, as does the copy of a band that glass draws.
///
/// Where the frost's program is not loaded yet the copy is drawn unfrosted
/// and the shader frosts it.
///
/// NEAR: the frost drawn into the copy weighs every pixel of the copy it
/// reaches (_latticeTaps in copy_frost.dart), where the shader's own taps
/// are sparse.
double _bakedFrost({required int share, required double shaderFrost}) =>
    share < 2 ? 0 : shaderFrost;

// The pairs along an axis a frost over every pixel of a copy reads, fewest
// first.
const _latticePairs = [latticeSquarePairs, 4, 6, latticeMostPairs];

// n pairs of a copy's pixels hold a Gaussian up to this many times n wide.
const double _sigmaPerPair = 1.3 / 3;

/// How many pairs of a copy's pixels along each axis a frost by a sigma of
/// [inCopyPixels] of them reads where it weighs every pixel it reaches: 3, 4,
/// 6 or 8, or null for one wider than eight pairs hold.
///
/// A bilinear read of the copy adds [bilinearTapVariance] to the frost.
int? latticePairsOf(double inCopyPixels) {
  final sigma = sqrt(inCopyPixels * inCopyPixels + bilinearTapVariance);
  for (final pairs in _latticePairs) {
    if (sigma <= pairs * _sigmaPerPair) return pairs;
  }
  return null;
}

/// How a frost is drawn over every pixel of a copy it reaches, at the copy's
/// own pixels (see [frostLatticeOf]).
enum FrostLattice {
  /// One pass of nine reads: three pairs of pixels along each axis.
  square(passes: 1),

  /// One pass along x and one along y over what it left.
  axes(passes: 2);

  const FrostLattice({required this.passes});

  /// The filtered layers that draw it, each a pass of the frame.
  final int passes;
}

/// How a frost by a sigma of [inCopyPixels] of a copy's pixels is drawn over
/// every pixel of the copy it reaches, or null where it is not: no frost, or
/// one too wide for eight pairs of the copy's pixels ([latticePairsOf]), which
/// sparse taps draw.
///
/// The one rule both the plan, which counts the passes a copy's frost
/// takes, and the filters that draw it follow.
FrostLattice? frostLatticeOf(double inCopyPixels) {
  if (inCopyPixels <= 0) return null;
  return switch (latticePairsOf(inCopyPixels)) {
    null => null,
    latticeSquarePairs => FrostLattice.square,
    _ => FrostLattice.axes,
  };
}

/// The variance, in a copy's pixels squared, of the box a pixel of a copy
/// averages where it holds [share] device pixels along each side: none for
/// one.
double copyPixelBox(int share) => share > 1 ? copyPixelBoxVariance : 0;

/// The variance, in a copy's pixels squared, a bilinear read of blur level
/// [k] of a copy at [share] holds: the box a copy pixel averages
/// ([copyPixelBox]), the tent the level averages its cells by, reaching
/// [levelReach] of them, and the tent of the read, 4^k / [levelSpanScale]
/// together; level 0 is the copy itself. A level past [coarseSourceLevel]
/// averages that level, so it carries [levelSourceTent] too.
double levelVariance(int k, {required int share}) {
  final box = copyPixelBox(share);
  if (k == 0) return box + bilinearTapVariance;
  final source = k > coarseSourceLevel ? levelSourceTent : 0.0;
  return box + source + (1 << 2 * k) / levelSpanScale;
}

/// The deepest blur level whose read blurs by at most [variance], in a
/// copy's pixels squared: the inverse of [levelVariance], 0 below level 1,
/// as copy_levels.glsl takes it for every fragment.
int levelBelow(double variance, {required int share}) {
  final span = levelSpanScale * (variance - copyPixelBox(share));
  final level = span >= levelSpanKnee
      ? span - levelSourceSpan
      : min<double>(span, levelSpanKnee - levelSourceSpan - 1);
  return level < 4 ? 0 : (log(level) / ln2 / 2).floor();
}

const int _sourceCell = 1 << coarseSourceLevel;

// The cells a fill's window takes past those its reads weigh along each
// side: a read's place among the cells, worked out in the shader's floats,
// may round across a cell's middle.
const int _fillCellSlack = 1;

/// A rect of a fill level's cells (`LevelStrip.fillCellsReading`): the first
/// and the last column and row, counted from its first cell, its ring at -1
/// and at one past its last cell.
typedef FillCells = ({int left, int top, int right, int bottom});

/// The cells of a copy's fill levels its levels pass draws
/// (`CopyLevelPasses.of`): of the fill level, then of a scroll edge's; null
/// for all of them.
typedef FillDraws = ({FillCells? fill, FillCells? bandFill});

/// Every cell of a copy's fill levels.
const FillDraws allFillCells = (fill: null, bandFill: null);

/// The side of a copy its [LevelStrip] lies at.
enum StripSide {
  /// Under the copy, from its left edge.
  below,

  /// Over the copy, from its left edge.
  above,

  /// Right of the copy, from its top edge.
  right,

  /// Left of the copy, from its top edge.
  left,
}

/// Where the levels of a copy lie: one row of cells beside the copy in its
/// texture, which copy_levels.frag writes and the final shader reads
/// (copy_levels.glsl).
///
/// Blur level k averages 2^k x 2^k of the copy's pixels, and the fill level
/// a cell of its own stride, each by a tent reaching [levelReach] of its
/// strides either side, on a grid anchored at the screen: a copy that moves
/// with its glass averages the same pixels into a cell, and its blur stays
/// put. Cells counted from the copy's corner part the page another way at
/// each step of the copy, and the glass flickers in patches as it moves.
/// The levels up to [coarseSourceLevel] average the copy, the coarser ones
/// and the fill levels average that one, so the levels take two passes at
/// most. A level's cells over the copy number one more along each side than
/// the copy spans, as the screen's grid falls anywhere.
///
/// The row holds the fill level first, then a scroll edge's fill level, then
/// the blur levels from the finest ([first]) to the coarsest ([last]), each
/// inside a ring of [levelRing] texels that repeats its edge, then the rows
/// of the fill levels read as rows ([fillRows]).
@immutable
final class LevelStrip {
  /// The strip of a copy of [copy] pixels, its top left at [grid] on the
  /// screen's grid of its pixels, each pixel [share] device pixels along each
  /// side on a screen of [devicePixelRatio], for glass blurring it from
  /// [levels], or for a scroll edge's band that reads [band] of it, at
  /// [side] of the copy.
  factory LevelStrip(
    CopyLevels levels, {
    required double devicePixelRatio,
    required int share,
    required Size copy,
    required Offset grid,
    Rect? band,
    StripSide side = StripSide.below,
  }) {
    final pixels = devicePixelRatio / share;
    final (:first, :last, :blurs) = _choose(
      levels,
      pixels: pixels,
      share: share,
    );
    final source = blurs ? levelSourceTent : unreadSourceTent;
    final fillStride = _fillStride(
      levels.fill * pixels,
      share: share,
      source: source,
    );
    final bandFillStride = _fillStride(
      levels.bandFill * pixels,
      share: share,
      source: source,
    );
    final cell = 1 << last;
    final width = (copy.width / cell).ceil() * cell;
    int cells(int stride) => stride > 0 ? (width / stride).ceil() + 1 : 0;
    final whole = Offset.zero & copy;
    final within = switch (band?.intersect(whole)) {
      final band? => Rect.fromLTRB(
        band.left.ceilToDouble(),
        band.top.ceilToDouble(),
        band.right.floorToDouble(),
        band.bottom.floorToDouble(),
      ),
      null => null,
    };
    return LevelStrip._(
      first: first,
      last: last,
      blurs: blurs,
      fillStride: fillStride,
      bandFillStride: bandFillStride,
      width: width,
      height: (copy.height / cell).ceil() * cell,
      fillCells: cells(fillStride),
      bandFillCells: cells(bandFillStride),
      copy: copy,
      grid: grid,
      band: within == null || within == whole ? null : within,
      covers:
          bandFillStride > 0 ||
          switch (levels.margin) {
            final margin? => margin < levels.reach,
            null => false,
          },
      side: side,
    );
  }

  const LevelStrip._({
    required this.first,
    required this.last,
    required this.blurs,
    required this.fillStride,
    required this.bandFillStride,
    required this.width,
    required this.height,
    required this.fillCells,
    required this.bandFillCells,
    required this.copy,
    required this.grid,
    required this.band,
    required this.covers,
    required this.side,
  });

  // The levels a copy at [share] carries for glass blurring it from
  // [levels] at [pixels] copy pixels a logical pixel: the blur levels from
  // first to last, which take in the level the others average, and whether
  // the glass reads them.
  //
  // The glass reads the two levels whose blur brackets its own, so the least
  // blur picks the finest and the most the coarsest; level 0 is the copy
  // itself.
  static ({int first, int last, bool blurs}) _choose(
    CopyLevels levels, {
    required double pixels,
    required int share,
  }) {
    final least = levels.least * pixels;
    final most = levels.most * pixels;
    final blurs = most > 0;
    final finest = blurs
        ? min(max(1, levelBelow(least * least, share: share)), levelMostDeep)
        : coarseSourceLevel;
    final coarsest = blurs
        ? min(
            max(finest, levelBelow(most * most, share: share) + 1),
            levelMostDeep,
          )
        : coarseSourceLevel;
    return (
      first: min(finest, coarseSourceLevel),
      last: max(coarsest, coarseSourceLevel),
      blurs: blurs,
    );
  }

  // The stride, in copy pixels, of a fill level that blurs a copy at
  // [share] by [sigma] copy pixels, 0 for none: whole cells of
  // [coarseSourceLevel], which it averages, its tent of variance [source].
  static int _fillStride(
    double sigma, {
    required int share,
    required double source,
  }) {
    if (sigma <= 0) return 0;
    final across = sqrt(
      max(
        levelSpanScale * (sigma * sigma - copyPixelBox(share) - source),
        0,
      ),
    );
    return _sourceCell *
        (across / _sourceCell).round().clamp(
          1,
          (levelMostPairs - 1) ~/ levelReach,
        );
  }

  /// The finest blur level the strip holds.
  final int first;

  /// The coarsest blur level the strip holds.
  final int last;

  /// Whether the glass reads the blur levels, where level 2 may lie in the
  /// strip only for the fill level to average.
  final bool blurs;

  /// How many of their strides the tents of the blur levels reach:
  /// [levelReach] where the glass reads them, [unreadLevelReach] where
  /// level 2 lies in the strip only for the fill levels.
  int get reach => blurs ? levelReach : unreadLevelReach;

  /// The fill level's stride in copy pixels, 0 for none: whole cells of
  /// [coarseSourceLevel], which it averages.
  final int fillStride;

  /// The stride of a scroll edge's fill level, as [fillStride].
  final int bandFillStride;

  /// The copy's width rounded up to whole cells of [last].
  final int width;

  /// The copy's height rounded up to whole cells of [last].
  final int height;

  /// The fill level's cells across, its ring aside.
  final int fillCells;

  /// The scroll edge's fill level's cells across, its ring aside.
  final int bandFillCells;

  /// The copy's size in its pixels.
  final Size copy;

  /// Where the copy's top left lies on the screen's grid of its pixels.
  final Offset grid;

  /// The part of the copy, in its pixels from its top left, the levels
  /// average: a scroll edge's band, as iOS 27's blur and fill read nothing
  /// past the band, where the copy holds more of the screen (glass over the
  /// band that shares it reads past the band, from the copy itself); null
  /// for all the copy holds. Its whole pixels: a pixel the band's edge
  /// splits holds what lies past it too.
  final Rect? band;

  /// Whether the coarser levels and the fill levels weigh each pixel by how
  /// much of it lies inside the copy (copy_levels_cover.frag): where the
  /// copy holds less than the blur reaches ([CopyLevels.margin]), its edge
  /// cuts cells glass reads, which would step as the glass moves, and where
  /// a scroll edge fills, whose fill reads nothing past its copy, as iOS 27's
  /// reads nothing past the band. Elsewhere they weigh the edge's pixels
  /// again for what lies past it, which costs a tab bar drag 2.7 % less GPU
  /// time on the Pixel 6a.
  final bool covers;

  /// The side of the copy the strip lies at.
  final StripSide side;

  /// This strip of a copy whose top left lies at [grid] on the screen's grid.
  LevelStrip withGrid(Offset grid) => grid == this.grid
      ? this
      : LevelStrip._(
          first: first,
          last: last,
          blurs: blurs,
          fillStride: fillStride,
          bandFillStride: bandFillStride,
          width: width,
          height: height,
          fillCells: fillCells,
          bandFillCells: bandFillCells,
          copy: copy,
          grid: grid,
          band: band,
          covers: covers,
          side: side,
        );

  /// The columns the fill level takes, its ring included.
  int get fillColumns => fillStride > 0 ? fillCells + 2 * levelRing : 0;

  /// The columns the scroll edge's fill level takes, its ring included.
  int get bandFillColumns =>
      bandFillStride > 0 ? bandFillCells + 2 * levelRing : 0;

  /// The pairs of [coarseSourceLevel]'s pixels the tent of a fill level of
  /// [stride] reads for each of its cells, as copy_levels.frag's second
  /// pass reads them: its middles fall on the level's pixels or between
  /// them, so a side holds as many pairs as the tent reaches pixels.
  static int pairsOf(int stride) {
    final side = levelReach * stride ~/ _sourceCell;
    return side * side;
  }

  /// Whether the fill level is read as rows: a pass between the two writes,
  /// for each of its cell columns and each row of [coarseSourceLevel], that
  /// row's average under the tent across, and the second pass averages them
  /// down the column ([PlanPolicy.fillRowPairs]). The same sum, regrouped.
  ///
  /// NEAR: the rows are held in the layer's format, 8 bits a channel, so a
  /// fill cell may round half a level more. On the host, over noise of 3 x 3
  /// pixel blocks, a fill cell read as rows lies at most 1 level from the
  /// cell read whole; over text and colored rows, a scroll edge and the
  /// glass over it at most 1.
  bool get fillRows => _readsAsRows(fillStride);

  /// Whether the scroll edge's fill level is read as rows, as [fillRows].
  bool get bandFillRows => _readsAsRows(bandFillStride);

  static bool _readsAsRows(int stride) =>
      stride > 0 && pairsOf(stride) >= PlanPolicy.fillRowPairs;

  /// The columns the fill level's rows take, its ring included: none where
  /// it is read whole.
  int get fillRowColumns => fillRows ? fillColumns : 0;

  /// The columns the scroll edge's fill level's rows take, as
  /// [fillRowColumns].
  int get bandFillRowColumns => bandFillRows ? bandFillColumns : 0;

  /// The column, from the strip's left, the fill levels' rows start at, ring
  /// included: past the coarsest level. Their rows lie on
  /// [coarseSourceLevel]'s, ring included.
  int get rowsAt => columnOf(last + 1) - levelRing;

  /// The column, from the strip's left, the cells of blur level [k] start
  /// at, past its ring: the fill levels' columns, then each finer level's
  /// cells inside their ring.
  int columnOf(int k) =>
      fillColumns +
      bandFillColumns +
      (width >> (first - 1)) -
      (width >> (k - 1)) +
      (1 + 2 * levelRing) * (k - first) +
      levelRing;

  /// The row, from the copy's top, the strip starts at.
  double get top => switch (side) {
    StripSide.below => copy.height,
    StripSide.above => -rows.toDouble(),
    StripSide.right || StripSide.left => 0,
  };

  /// The column, from the copy's left, the strip starts at.
  double get left => switch (side) {
    StripSide.right => copy.width,
    StripSide.left => -columns.toDouble(),
    StripSide.below || StripSide.above => 0,
  };

  /// The row, from the copy's top, every level's cells start at, past their
  /// ring.
  double get cellsTop => top + levelRing;

  /// Where the fill level's cells start, from the copy's top left, past
  /// their ring: the fill level comes first in the row.
  Offset get fillCellsAt => Offset(left + levelRing, cellsTop);

  /// Where the scroll edge's fill level's cells start, as [fillCellsAt]:
  /// right after the fill level.
  Offset get bandFillCellsAt =>
      Offset(left + fillColumns + levelRing, cellsTop);

  /// The fill level's cells along each side, its ring aside; with [band], the
  /// scroll edge's fill level's.
  (int, int) fillCellsOf({bool band = false}) {
    final stride = band ? bandFillStride : fillStride;
    if (stride <= 0) return (0, 0);
    return (band ? bandFillCells : fillCells, (height / stride).ceil() + 1);
  }

  /// The cells of the fill level, with [band] the scroll edge's, that reads
  /// of the copy inside [reads], in its pixels from its top left, take; null
  /// for all of them, as where [reads] holds none of the copy.
  ///
  /// A read of the copy at a pixel p lies at q = (p + grid) / stride -
  /// floor(grid / stride) among the cells and weighs the cells at
  /// floor(q - 0.5) and the one after: those of [reads]' corners, and one
  /// more along each side than they reach for the reads' rounding. Cells
  /// that reach a first or last cell take the ring past it too.
  FillCells? fillCellsReading(Rect reads, {bool band = false}) {
    final stride = band ? bandFillStride : fillStride;
    final within = reads.intersect(Offset.zero & copy);
    if (stride <= 0 || within.isEmpty) return null;
    final (across, down) = fillCellsOf(band: band);
    (int, int) span(double from, double to, double grid, int cells) {
      final zero = (grid / stride).floor();
      int cell(double at) => ((at + grid) / stride - zero - 0.5).floor();
      final first = cell(from) - _fillCellSlack;
      final last = cell(to) + 1 + _fillCellSlack;
      return (
        first <= 0 ? -levelRing : first,
        last >= cells - 1 ? cells - 1 + levelRing : last,
      );
    }

    final (left, right) = span(within.left, within.right, grid.dx, across);
    final (top, bottom) = span(within.top, within.bottom, grid.dy, down);
    final all =
        left == -levelRing &&
        top == -levelRing &&
        right == across - 1 + levelRing &&
        bottom == down - 1 + levelRing;
    return all ? null : (left: left, top: top, right: right, bottom: bottom);
  }

  /// The cells of blur level [k] along each side, their ring aside.
  Size cellsOf(int k) =>
      Size(((width >> k) + 1).toDouble(), ((height >> k) + 1).toDouble());

  /// The strip's width in pixels.
  int get across => rowsAt + fillRowColumns + bandFillRowColumns;

  /// The strip's height in pixels: the finest level's cells and its ring.
  int get down => (height >> first) + 1 + 2 * levelRing;

  /// The rows a layer keeps beside the copy for the strip.
  int get rows => down + ImpellerLayers.spare;

  /// The columns a layer keeps beside the copy for the strip.
  int get columns => across + ImpellerLayers.spare;

  /// The size of what the copy and its strip take from the copy's top left:
  /// the copy alone, where the strip lies over it or left of it.
  Size get size => switch (side) {
    StripSide.below => Size(
      max(copy.width, across.toDouble()),
      copy.height + rows,
    ),
    StripSide.above => Size(max(copy.width, across.toDouble()), copy.height),
    StripSide.right => Size(
      copy.width + columns,
      max(copy.height, rows.toDouble()),
    ),
    StripSide.left => Size(copy.width, max(copy.height, rows.toDouble())),
  };

  /// The passes that draw the levels: one for the levels up to
  /// [coarseSourceLevel], one for the coarser ones and the fill levels, and
  /// one between for the rows of the fill levels read as rows.
  int get passes => fillRows || bandFillRows
      ? 3
      : last > coarseSourceLevel || fillStride > 0 || bandFillStride > 0
      ? 2
      : 1;

  /// The [passes] an image of the copy spares as the image rent weighs them
  /// (`PlanPolicy.imageRent`): all but the one that writes the rows, which
  /// with the second pass it lightens costs less than the second pass that
  /// read the fill whole.
  int get sparedPasses => fillRows || bandFillRows ? passes - 1 : passes;

  @override
  bool operator ==(Object other) =>
      other is LevelStrip &&
      other.first == first &&
      other.last == last &&
      other.blurs == blurs &&
      other.fillStride == fillStride &&
      other.bandFillStride == bandFillStride &&
      other.width == width &&
      other.height == height &&
      other.copy == copy &&
      other.grid == grid &&
      other.band == band &&
      other.covers == covers &&
      other.side == side;

  @override
  int get hashCode => Object.hash(
    first,
    last,
    blurs,
    fillStride,
    bandFillStride,
    width,
    height,
    copy,
    grid,
    band,
    covers,
    side,
  );
}

/// Where the pixels of one read's copy lie: on which grid, at which boxes and
/// with which frost, in the frame and inside the copies that hold it.
@immutable
final class ReadLayout {
  const ReadLayout._({
    required this.view,
    required this.share,
    required this.reads,
    required this.copyBox,
    required this.layer,
    required this.clip,
    required this.bound,
    required this.bakedFrost,
    required this.frostLeftOut,
    required this.filter,
    required this.levels,
    required this.levelSide,
    required this.band,
    required this.imageGrid,
    required this.imageFilterBlurs,
    required this.halvings,
    this.room,
    this.imageBox,
    this.imageBlursInPlace = false,
    this.rode = Offset.zero,
  });

  /// The layout of a read asking [reads] of a copy of [askedShare] device
  /// pixels a pixel at [devicePixelRatio], led under [clip], on [screen]
  /// (logical pixels).
  ///
  /// A copy that holds a filter that counts the screen's pixels lies at them
  /// ([atScreen]). [shaderFrost] is the frost, in logical
  /// pixels, of the frost filter or fake glass that leads the read, where no
  /// glass reads its copy. An image of a copy that Impeller blurs
  /// by [imageBlur] logical pixels, null for none, lies on the grid its blur
  /// samples ([imageGrid]). A scroll edge's fill reads nothing of the copy
  /// past [band], its band on the screen, where the read holds one.
  factory ReadLayout.resolve({
    required double devicePixelRatio,
    required int askedShare,
    required bool atScreen,
    required Rect reads,
    required Rect screen,
    required Rect? clip,
    required bool nestsGlass,
    required double shaderFrost,
    required double frostLeftOut,
    required ImageReadLook? filter,
    required double? imageBlur,
    CopyLevels? levels,
    Rect? band,
  }) {
    assert(
      askedShare == 1 ||
          askedShare == 2 ||
          askedShare == 4 ||
          askedShare == 8 ||
          askedShare == 16,
      'A copy holds one, two, four, eight or sixteen device pixels along '
      'each side.',
    );
    assert(
      frostLeftOut <= 0 || (levels?.blurs ?? true),
      'Glass is left a frost only where it blurs as wide.',
    );
    final drawn = levels?.adding(frostLeftOut);
    final view = ViewPixels(devicePixelRatio);
    final share = atScreen ? 1 : askedShare;
    final imageSigma = (imageBlur ?? 0) * devicePixelRatio / share;
    final copyBox = view
        .cover(reads, share: share)
        .intersect(view.cover(screen));
    final cut = clip?.intersect(screen);
    final bound = cut ?? screen;
    final layer = switch (cut) {
      null => copyBox.outTo(share),
      // A smaller copy lies in its layer's corner, which a layer grown past
      // the clip leaves outside it, and Impeller draws none of the copy there
      // (host test): the layer starts inside the clip. NEAR: glass reads what
      // lies past the clip mirrored at it, as where a clip leaves no room to
      // grow, but where Impeller blurs the copy in place, which holds some of
      // it in the room it leaves in its layer (`CornerPlace.lead`).
      _ when share > 1 => view.cover(
        view.logical(copyBox).intersect(cut),
        share: share,
      ),
      _ => ImpellerLayers.layerIn(copyBox, cut, view),
    };
    final (withLevels, levelSide) = drawn == null || share > 1
        ? (layer, StripSide.below)
        : _withLevels(layer, copyBox, bound, drawn, view);
    return ReadLayout._(
      view: view,
      share: share,
      reads: reads.intersect(screen),
      copyBox: copyBox,
      layer: withLevels,
      clip: cut,
      bound: bound,
      bakedFrost: _bakedFrost(share: share, shaderFrost: shaderFrost),
      frostLeftOut: frostLeftOut,
      filter: filter,
      levels: drawn,
      levelSide: levelSide,
      band: band,
      imageGrid: share * ImpellerBlur.share(imageSigma),
      imageFilterBlurs:
          imageBlur != null && ImpellerBlur.imageFilterMatches(imageSigma),
      halvings: nestsGlass ? 0 : _halvingsOf(share),
    );
  }

  /// The most a copy of [reads] on [screen] holds, in logical pixels, however
  /// they lie on its grid of [askedShare] device pixels a pixel or fewer.
  static Rect mostHeldOf(
    Rect reads,
    Rect screen, {
    required double devicePixelRatio,
    required int askedShare,
  }) => reads.inflate(askedShare / devicePixelRatio).intersect(screen);

  // How many times a copy of [share] device pixels a pixel is halved after
  // it is drawn at no more than [ImpellerLayers.mostDrawnShare].
  static int _halvingsOf(int share) {
    var halvings = 0;
    while (share >> halvings > ImpellerLayers.mostDrawnShare) {
      halvings++;
    }
    return halvings;
  }

  // A copy at the screen's pixels fills its layer, which grows by the room
  // its levels lie in ([LevelStrip]): down, past its [bound], cut to a clip
  // first where it must, while Impeller still draws it whole. Where it would
  // not, as near the bottom of a clip, the layer grows to whichever side
  // takes the fewest pixels, and into the bound, empty, until what lies past
  // the bound is little enough of it to stay, with all of the copy where it
  // can. Where the bound leaves no room at any side, it holds none: Impeller
  // would cut the levels off at the bound, so the copy carries none
  // ([CornerPlace.levels]), and under a clip it would start the layer's
  // fragments at the clip's pixel instead of the layer's own, a column aside
  // (read_source_fuzz_test). NEAR: as where a clip leaves no room to grow,
  // its glass reads the copy mirrored at the clip.
  static (DeviceBox, StripSide) _withLevels(
    DeviceBox layer,
    DeviceBox copyBox,
    Rect bound,
    CopyLevels levels,
    ViewPixels view,
  ) {
    // [from], which holds the copy or the part of it inside the bound, grown
    // by the strip at [side]. It grows past the cut there, so it holds all of
    // the copy to that side.
    DeviceBox grown(DeviceBox from, StripSide side) {
      final held = from
          .intersect(copyBox)
          .holding(
            switch (side) {
                  StripSide.below => Offset(from.left, copyBox.bottom - 1),
                  StripSide.above => Offset(from.left, copyBox.top),
                  StripSide.right => Offset(copyBox.right - 1, from.top),
                  StripSide.left => Offset(copyBox.left, from.top),
                } &
                const Size(1, 1),
          );
      final strip = LevelStrip(
        levels,
        devicePixelRatio: view.devicePixelRatio,
        share: 1,
        copy: held.size,
        grid: held.topLeft,
        side: side,
      );
      return from.holding(
        held.topLeft.translate(strip.left, strip.top) &
            Size(strip.columns.toDouble(), strip.rows.toDouble()),
      );
    }

    final cuts = [
      layer,
      view.cover(view.logical(copyBox).intersect(bound)),
    ];
    for (final from in cuts) {
      final box = grown(from, StripSide.below);
      if (ImpellerLayers.keepsWholeOn(box, bound, view)) {
        return (box, StripSide.below);
      }
    }
    for (final from in cuts) {
      (DeviceBox, StripSide)? least;
      var pixels = double.infinity;
      for (final side in StripSide.values) {
        final box = grown(from, side);
        final inside = ImpellerLayers.layerIn(box, bound, view);
        final area = inside.width * inside.height;
        if (area < pixels && encloses(inside.rect, box.rect)) {
          least = (inside, side);
          pixels = area;
        }
      }
      if (least != null) return least;
    }
    return (layer, StripSide.below);
  }

  /// The screen's pixels the copy is laid out on.
  final ViewPixels view;

  /// How many device pixels along each side one pixel of the copy holds, on
  /// a grid anchored at the screen's origin.
  ///
  /// Equal shares draw the same pixels for the same content, which is what an
  /// image, a held layer or a filter keyed by one needs to stay valid.
  final int share;

  /// What the read asks of the copy, on the screen, in logical pixels.
  final Rect reads;

  /// What the copy holds: [reads] grown to whole pixels of the copy, and cut
  /// at the screen's edge, which need not lie on them.
  final DeviceBox copyBox;

  /// The layer the copy is drawn in: [copyBox] grown to whole pixels of the
  /// copy, grown where a clip would cut the layer, or the part of it inside a
  /// clip that leaves no room to grow or that cuts a copy smaller than the
  /// screen; and beside a copy at the screen's pixels the room its [levels]
  /// lie in ([levelSide]).
  final DeviceBox layer;

  /// The clip around the read's lead, on the screen, in logical pixels.
  final Rect? clip;

  /// What Impeller cuts the copy's layer at, on the screen, in logical
  /// pixels: the [clip], or where there is none the screen, which bounds a
  /// layer as a clip does (`Canvas::GetLocalCoverageLimit`). Level rows the
  /// layout put past a screen of 190 rows a copy filled, 100 of them, were
  /// cut off, and glass read the copy's last row in their place.
  final Rect bound;

  /// The frost the copy holds drawn in the frame, in logical pixels (see
  /// [_bakedFrost]).
  final double bakedFrost;

  /// The widest frost of a band left out of the copy under glass that
  /// frosts as wide, which the glass adds to its own, in logical pixels: the
  /// sigma of the Gaussian it comes to, as glass's blur counts it.
  final double frostLeftOut;

  /// Equal while the image read filter the copy is drawn through draws alike,
  /// null for none.
  final ImageReadLook? filter;

  /// What the glass reading the copy blurs it by, the frost [frostLeftOut]
  /// added, or null where it reads it as it is: the blur the levels it
  /// carries beside it are laid out for.
  final CopyLevels? levels;

  /// The side of the copy its levels lie at in the frame: below it where it
  /// is smaller than the screen, in its layer's spare corner, as in an image.
  final StripSide levelSide;

  /// The band, on the screen in logical pixels, of the scroll edge the read
  /// holds, past which its fill reads nothing, or null for none.
  final Rect? band;

  /// How many device pixels along each side a cell of the grid holds that an
  /// image of the read starts on and spans whole cells of: the copy's pixels,
  /// or for an image Impeller blurs, the cells its blur averages the image
  /// into first.
  ///
  /// Impeller averages an image it blurs into cells from the image's corner
  /// and pads an image of a part of a cell symmetrically, so the cells move
  /// with the image's corner and with its size. An image that grows by a
  /// pixel of the copy as its glass moves then blurs the same page another
  /// way each frame: the glass blinks a level all over (a lens carried over
  /// text at 2.625 dpr, host). On the grid, the cells lie on the screen. An
  /// image cut by the screen's edge keeps that edge, and its cells their
  /// place.
  final int imageGrid;

  /// Whether an image of the read is blurred by an image filter over a
  /// layer it shares with the images blurred alike, where that draws as a
  /// backdrop filter of its own does ([ImpellerBlur.imageFilterMatches]);
  /// false for an image not blurred.
  final bool imageFilterBlurs;

  /// How many times the copy's content is halved to the copy's pixels after
  /// it is drawn at twice as many each time
  /// ([ImpellerLayers.mostDrawnShare]): each halving a layer the copy is
  /// drawn through, a pass of the frame. None for a copy that holds glass,
  /// whose layers are laid out at the copy's own pixels.
  final int halvings;

  /// The room an image of the read takes, as the plan chose it, in logical
  /// pixels, or null for a copy drawn in the frame.
  final Rect? room;

  /// What an image of the read holds: [room] grown to whole pixels of the
  /// copy and cut at the edge of the screen or of the ground its glass lies
  /// on.
  final DeviceBox? imageBox;

  /// Whether an image of the read blurs the copy where it lies, as Impeller
  /// blurs the copy in the frame where its layer has no room for its levels
  /// (`CornerPlace.blursInPlace`), instead of drawing its levels.
  final bool imageBlursInPlace;

  /// The copy's pixels per logical pixel.
  double get pixels => view.devicePixelRatio / share;

  /// [copyBox] in logical pixels.
  Rect get copyBounds => view.logical(copyBox);

  /// [layer] in logical pixels.
  Rect get layerRect => view.logical(layer);

  /// [imageBox] in logical pixels.
  Rect? get imageRect => switch (imageBox) {
    final box? => view.logical(box),
    null => null,
  };

  /// How far, in whole device pixels, the copy moved with all it shows since
  /// its pixels were laid on the screen's: the grids they and their levels
  /// lie on moved as far.
  final Offset rode;

  /// This layout moved by [by], whole device pixels, with all it shows: the
  /// same pixels as far aside.
  ReadLayout movedBy(Offset by) {
    if (by == Offset.zero) return this;
    final logical = by / view.devicePixelRatio;
    return ReadLayout._(
      view: view,
      share: share,
      reads: reads.shift(logical),
      copyBox: copyBox.movedBy(by),
      layer: layer.movedBy(by),
      clip: clip?.shift(logical),
      bound: bound.shift(logical),
      bakedFrost: bakedFrost,
      frostLeftOut: frostLeftOut,
      filter: filter,
      levels: levels,
      levelSide: levelSide,
      band: band?.shift(logical),
      imageGrid: imageGrid,
      imageFilterBlurs: imageFilterBlurs,
      halvings: halvings,
      room: room?.shift(logical),
      imageBox: imageBox?.movedBy(by),
      imageBlursInPlace: imageBlursInPlace,
      rode: rode + by,
    );
  }

  /// This layout for an image of [room], cut at [edge], which holds no more
  /// of the screen than [held] (device pixels, `CornerPlace.held`), or
  /// all of [room] for null, and blurs the copy where it lies where
  /// [blursInPlace] ([imageBlursInPlace]). Its pixels lie where those of an
  /// image do that [rode] since it was drawn.
  ReadLayout withRoom(
    Rect room,
    Rect edge, {
    required Rect? held,
    required bool blursInPlace,
    Offset rode = Offset.zero,
  }) => ReadLayout._(
    view: view,
    share: share,
    reads: reads,
    copyBox: copyBox,
    layer: layer,
    clip: clip,
    bound: bound,
    bakedFrost: bakedFrost,
    frostLeftOut: frostLeftOut,
    filter: filter,
    levels: levels,
    levelSide: levelSide,
    band: band,
    imageGrid: imageGrid,
    imageFilterBlurs: imageFilterBlurs,
    halvings: halvings,
    room: room,
    imageBox: _imageOf(room, edge, held, rode),
    imageBlursInPlace: blursInPlace,
    rode: rode,
  );

  // An image holds what a copy in the frame holds: where the copy's layer
  // cuts it ([held]), the image is cut too. A clip that starts the layer
  // inside the copy left glass in the frame reading the copy mirrored at the
  // clip, while the levels of an image held what lay past it: 22 levels off
  // over a saturated band above a sheet (clipped_image_read_test).
  DeviceBox _imageOf(Rect room, Rect edge, Rect? held, Offset rode) {
    DeviceBox boxOf(Rect cut) => view
        .cover(cut.shift(-rode / view.devicePixelRatio), share: imageGrid)
        .movedBy(rode)
        .intersect(view.cover(edge));
    if (held == null) return boxOf(room);
    final copy = copyBox;
    final pixels = view.devicePixelRatio;
    final cut = Rect.fromLTRB(
      held.left > copy.left ? max(room.left, held.left / pixels) : room.left,
      held.top > copy.top ? max(room.top, held.top / pixels) : room.top,
      held.right < copy.right
          ? min(room.right, held.right / pixels)
          : room.right,
      held.bottom < copy.bottom
          ? min(room.bottom, held.bottom / pixels)
          : room.bottom,
    );
    return boxOf(cut);
  }

  /// The sigma, in device pixels, the shaders' taps frost a copy whose
  /// pixels hold [share] device pixels by for Impeller's blur by [sigma]
  /// screen logical pixels. The copy's own pixels already blur by what they
  /// hold, which a frost holding glass that a filter draws, at the screen's
  /// pixels whatever was asked, holds less of. NEAR there: the taps lie up to
  /// 14 of its pixels apart, past the 3.5 a shader-frosted copy keeps to.
  double residualAt(int share, double sigma) => sigma > 0
      ? _frostResidual(sigma * view.devicePixelRatio, share: share)
      : 0;

  /// The frost, in logical pixels, drawn into the copy at its own pixels in a
  /// target whose pixels hold [targetShare] device pixels each: [bakedFrost]
  /// in the frame, whose device pixels the frost's taps are spaced in, none
  /// inside a coarser copy.
  double bakedIn(int targetShare) => targetShare > 1 ? 0 : bakedFrost;

  /// The filtered layers that frost the copy in place in a target whose pixels
  /// hold [targetShare] device pixels each, each a pass of the frame: none for
  /// no frost, the [FrostLattice.passes] of one drawn over every pixel, and
  /// one for sparse taps.
  int frostLayersIn(int targetShare) {
    final baked = bakedIn(targetShare);
    if (baked <= 0) return 0;
    final inCopyPixels = residualAt(share, frostFor(baked)) / share;
    if (inCopyPixels <= 0) return 0;
    return frostLatticeOf(inCopyPixels)?.passes ?? 1;
  }

  /// The frost, in logical pixels as Impeller's blur is asked, that stands
  /// for [sigma] over what the copy left out.
  double frostFor(double sigma) => sigma > 0
      ? blurAdding(sigma, frostLeftOut / ImpellerBlur.deliveredFraction)
      : sigma;

  /// The part of [layer] to draw inside a copy that holds this read's glass
  /// and [held] of the screen (`CornerPlace.heldInFrame`), in logical
  /// pixels.
  ///
  /// A smaller copy starts inside what the copy nesting it holds, cut by
  /// [clip], as [layer] does inside a clip: it lies in its layer's corner,
  /// which the cut would leave outside, and on Metal the glass over it then
  /// reads black (iPhone 16 Pro, a sheet moving over glass; Vulkan does not
  /// show it). NEAR: glass reads what lies past the cut mirrored at it, under
  /// the frost of the read holding it.
  Rect nestedIn(Rect held) {
    final clip = this.clip;
    final inside = clip == null ? held : held.intersect(clip);
    return share == 1 && ImpellerLayers.keepsWholeOn(layer, inside, view)
        ? layerRect
        : inside;
  }

  /// Whether a copy at this layout draws what one at [other] draws over
  /// the same backdrop: the same frost held and left out, through the same
  /// image read filter, with the same levels beside it, halved alike.
  bool drawsLike(ReadLayout other) =>
      bakedFrost == other.bakedFrost &&
      frostLeftOut == other.frostLeftOut &&
      filter == other.filter &&
      levels == other.levels &&
      halvings == other.halvings;

  /// Whether an image drawn at this layout still holds what a read at [next]
  /// asks, over the same content: it draws alike, and holds all that an image
  /// of what [next] reads would, cut at [edge] and to [held] as in
  /// [withRoom].
  bool holdsReadsOf(ReadLayout next, Rect edge, {required Rect? held}) {
    final box = imageBox;
    return box != null &&
        share == next.share &&
        view == next.view &&
        drawsLike(next) &&
        encloses(box.rect, next._imageOf(next.reads, edge, held, rode).rect);
  }

  /// Whether an image drawn at this layout serves a read at [next], whose
  /// copy in the frame holds [held] of the screen and blurs where it lies
  /// where [blursInPlace]: it draws alike on the same pixels, its room holds
  /// all [next] reads, or [reads] where given, and it holds what an image
  /// bought at [next], cut at [edge], would.
  bool servesAsImage(
    ReadLayout next,
    Rect edge, {
    required Rect? held,
    required bool blursInPlace,
    Rect? reads,
  }) {
    final room = this.room;
    return room != null &&
        share == next.share &&
        view == next.view &&
        imageBlursInPlace == blursInPlace &&
        drawsLike(next) &&
        encloses(room, reads ?? next.reads) &&
        imageBox == next._imageOf(room, edge, held, rode);
  }
}
