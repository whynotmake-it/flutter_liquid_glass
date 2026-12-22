import 'dart:math';
import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/rect_scaling.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/impeller.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:meta/meta.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// How `backdrop_frost.frag` reads a copy, in the texture's pixels.
@internal
@immutable
final class FrostSampling {
  /// Creates the sampling.
  const FrostSampling({
    required this.size,
    required this.bounds,
    required this.frost,
    required this.texelsPerFragment,
    required this.shown,
    this.dissolve = FrostDissolve.none,
    this.origin = Offset.zero,
  });

  /// uSize: the size of the texture the shader reads, in its pixels.
  final Size size;

  /// uBounds: the copy in the texture, in the copy's pixels, half a pixel
  /// in from its edge.
  final Rect bounds;

  /// uFrost: the sigma, in the copy's pixels, the taps frost it by.
  final double frost;

  /// uScale: the copy's pixels per fragment.
  final double texelsPerFragment;

  /// uShown: the fragments the frost covers.
  final Rect shown;

  /// uDissolve: the fragment rows between which the frost dissolves.
  final FrostDissolve dissolve;

  /// uOrigin: where the shader's first fragment lies in the fragments the
  /// engine counts: the fragments [shown] and [dissolve] count start there.
  final Offset origin;

  @override
  bool operator ==(Object other) =>
      other is FrostSampling &&
      other.size == size &&
      other.bounds == bounds &&
      other.frost == frost &&
      other.texelsPerFragment == texelsPerFragment &&
      other.shown == shown &&
      other.dissolve == dissolve &&
      other.origin == origin;

  @override
  int get hashCode => Object.hash(
    size,
    bounds,
    frost,
    texelsPerFragment,
    shown,
    dissolve,
    origin,
  );
}

/// One read's copy laid out in one texture: where the copy lies in it, which
/// fragments of a draw over it read which of its pixels, and what frost the
/// reads still add.
///
/// A fragment of glass over the copy stands for a device pixel of the screen
/// counted from [zero], or for a pixel of a coarser target ([CornerPlace]), and
/// reads the texture's pixel `fragment / fragmentsPerTexel`, the copy's own
/// pixels starting at [at]. So `zero + at * fragmentsPerTexel` is where the
/// copy's top left lies on the screen, in device pixels, in both layouts.
@internal
@immutable
sealed class CopyPlace {
  const CopyPlace._(this.layout);

  /// Where the read's pixels lie.
  final ReadLayout layout;

  /// How many device pixels along each side one of the copy's pixels holds
  /// in this texture.
  int get share;

  /// The screen's device pixels per logical pixel.
  double get devicePixelRatio => layout.view.devicePixelRatio;

  /// Where fragment zero of a draw over the texture lies on the screen, in
  /// device pixels.
  Offset get zero;

  /// How many fragments of a draw over the texture along each side one of
  /// its pixels holds.
  int get fragmentsPerTexel;

  /// Where the copy's top left lies in the texture, in its pixels.
  Offset get at;

  /// The copy's pixels per logical pixel.
  double get pixels => devicePixelRatio / share;

  /// [device], a point of the screen in device pixels, counted in the copy's
  /// pixels.
  Offset _onScreen(Offset device) => Offset(
    (device.dx / share).roundToDouble(),
    (device.dy / share).roundToDouble(),
  );

  /// The part of the screen the copy's content is replayed from.
  DeviceBox get replayed;

  /// Where the copy's levels lie beside it, from [levelAt], or null where
  /// it carries none.
  LevelStrip? get levels;

  /// Where the copy's top left lies in the texture its levels lie in, in its
  /// pixels: where its strip of levels starts from.
  Offset get levelAt;

  /// Whether Impeller blurs the copy where it lies, by the most its glass
  /// blurs it, in place of its levels.
  bool get blursInPlace;

  /// Whether the glass shows the copy blurred or filled from its levels, or
  /// blurred where it lies for want of room for them.
  bool get blursOrFills => switch (levels) {
    final strip? => strip.blurs || strip.fillStride > 0,
    null => layout.levels?.blurs ?? false,
  };

  LevelStrip _stripOf(
    CopyLevels levels,
    Size copy, {
    StripSide side = StripSide.below,
  }) {
    final grid = _onScreen(zero - layout.rode) + levelAt;
    return LevelStrip(
      levels,
      devicePixelRatio: devicePixelRatio,
      share: share,
      copy: copy,
      grid: grid,
      band: switch (layout.band) {
        final band? => _inCopy(band, grid),
        null => null,
      },
      side: side,
    );
  }

  // [screen], in logical pixels, in the pixels of a copy whose top left lay
  // at [grid] on the screen's grid of them before it [ReadLayout.rode].
  Rect _inCopy(Rect screen, Offset grid) {
    final from = grid + layout.rode / share.toDouble();
    return Rect.fromLTRB(
      screen.left * pixels - from.dx,
      screen.top * pixels - from.dy,
      screen.right * pixels - from.dx,
      screen.bottom * pixels - from.dy,
    );
  }

  /// The cells of the copy's fill levels that glass reading its fill inside
  /// [fillReads] and a scroll edge's fill read inside [bandFillReads], each
  /// on the screen in logical pixels, take ([LevelStrip.fillCellsReading]).
  FillDraws fillDrawsFor({
    required Rect fillReads,
    required Rect bandFillReads,
  }) {
    final strip = levels;
    if (strip == null) return allFillCells;
    return (
      fill: strip.fillCellsReading(_inCopy(fillReads, strip.grid)),
      bandFill: strip.fillCellsReading(
        _inCopy(bandFillReads, strip.grid),
        band: true,
      ),
    );
  }

  /// The sigma, in device pixels, the shaders' taps frost the copy by for
  /// Impeller's blur by [frost] logical pixels of glass.
  double residual(double frost) =>
      layout.residualAt(share, layout.frostFor(frost));

  /// The sigma, in device pixels, taps still frost the copy that has [baked]
  /// drawn into it by for Impeller's blur by [frost] (both logical pixels):
  /// none where the copy has that frost baked in.
  double tapFrost(double frost, {required double baked}) {
    assert(
      baked == 0 || frost == baked,
      'A copy with a frost baked in is read for that frost.',
    );
    return frost == baked ? 0 : residual(frost);
  }

  /// The fragments of a draw over the texture that [shown] (screen logical
  /// pixels) covers, or null where none of it lies in the texture.
  Rect? fragmentsOf(Rect shown);

  /// The frost, in logical pixels, drawn into the copy where it lies
  /// ([ReadLayout.bakedIn]).
  double get baked;

  // What a filter over the copy where it lies reads: the size of its input
  // and the rect of it the copy fills, in the copy's own pixels.
  (Size, Rect) get _inPlaceInput;

  /// How `backdrop_frost.frag` frosts the copy in place by [baked], at its
  /// own pixels.
  FrostSampling get inPlace {
    final (size, rect) = _inPlaceInput;
    return FrostSampling(
      size: size,
      bounds: rect.deflate(0.5),
      frost: residual(baked) / fragmentsPerTexel,
      texelsPerFragment: 1,
      shown: Offset.zero & size,
    );
  }

  // The texture's pixels one device pixel of the screen spans as the copy is
  // drawn, before the halvings take it back.
  double get _perFragment => (1 << layout.halvings) / fragmentsPerTexel;

  /// Whether text drawn into the copy lies on the quarter of the texture's
  /// pixel it falls on ([deviceToCopy]): the copy is coarser than the
  /// screen.
  bool get quartersText => _perFragment < 1;

  /// From the coordinates of a form's root, the screen's device pixels, to
  /// the copy drawn with its top left at [origin] of the texture: one scale,
  /// and the layers' own transforms after it. Under a coarser copy the scale
  /// carries [ImpellerLayers.glyphSkew]. A copy its layout halves
  /// ([ReadLayout.halvings]) is drawn twice as large for each halving, which
  /// the layers it is drawn through take back about [origin].
  ///
  /// NEAR: under such a transform Impeller draws a glyph at its place from
  /// the atlas entry of its quarter of a pixel, which holds the glyph that
  /// quarter along already. Text in a copy lies right of where the screen has
  /// it by the quarter of the copy's pixel it falls on, three quarters at
  /// most: 0, 1, 2 and 3 device pixels in a copy of four a side (host, dpr
  /// 3). Shapes and images lie within 0.2 device pixels. Text scrolled up or
  /// down keeps its quarter and moves evenly; text carried sideways under
  /// frosted glass steps back three quarters of a copy's pixel each pixel of
  /// the copy it travels.
  Matrix4 deviceToCopy(Offset origin) {
    final perFragment = _perFragment;
    final skew = quartersText ? ImpellerLayers.glyphSkew : 0.0;
    final left = replayed.left;
    final top = replayed.top;
    final matrix = Matrix4.zero();
    final storage = matrix.storage;
    storage[0] = perFragment;
    storage[1] = perFragment * skew;
    storage[5] = perFragment;
    storage[10] = 1;
    storage[12] = origin.dx - perFragment * left;
    storage[13] = origin.dy - perFragment * top - perFragment * skew * left;
    storage[15] = 1;
    return matrix;
  }
}

/// A copy in the top-left corner of a layer of a target's pixels: the frame
/// itself, or a coarser copy that holds the read's glass. A filter on the
/// layer sees fragments of the target's pixels from the layer's corner.
///
/// NEAR: past the copy the layer is empty, and reads mirror at the copy's
/// edge.
@internal
final class CornerPlace extends CopyPlace {
  CornerPlace._(
    super.layout,
    this.cut,
    this.targetShare,
    this.under,
    this.device, {
    this.layerHalvings = 0,
    this.inset = Offset.zero,
    this.lead = Offset.zero,
  }) : super._();

  /// The copy laid out over its whole layer in the frame's scene.
  ///
  /// A copy Impeller blurs where it lies holds what lies before the layer's
  /// cut too ([lead]), in the room a coarser copy leaves in its layer, and
  /// the blur reads it there instead of the copy mirrored at the cut. Under
  /// glass blurring by 20 from a copy of 2 x 2 pixels cut by a clip, the
  /// frame stood 14 levels off the backdrop along the clip's top and left
  /// edges, now 3 (read_source_fuzz.txt, seed 42).
  factory CornerPlace.inFrame(ReadLayout layout) {
    assert(
      !layout.layer.isEmpty,
      'A read that draws holds some of the screen.',
    );
    return _inFrame[layout] ??= () {
      final place = CornerPlace._(
        layout,
        layout.layerRect,
        1,
        layout.bound,
        layout.layer,
        inset: _insetUnder(layout.clip, layout.layer, layout, 1),
      );
      if (!place.blursInPlace) return place;
      final lead = place._leadPastCut;
      return lead == Offset.zero
          ? place
          : CornerPlace._(
              layout,
              layout.layerRect,
              1,
              layout.bound,
              layout.layer,
              inset: place.inset,
              lead: lead,
            );
    }();
  }

  // The copy's pixels before the layer's cut it holds: the room it leaves in
  // its layer past the clip's width, split between what lies before the cut
  // and what lies past the clip's far edge, up to what the copy holds on
  // either side.
  Offset get _leadPastCut {
    final at = this.at;
    final footprint = _copyBoxPixels;
    final texel = fragmentsPerTexel.toDouble();
    double along(double at, double inset, double footprint, double layer) {
      final shown = layer / texel;
      final extra = layer - inset - shown;
      final before = max(inset - at, 0);
      final after = max(at + footprint - inset - shown, 0);
      return min(before, max(extra / 2, extra - after)).floorToDouble();
    }

    return Offset(
      max(along(at.dx, inset.dx, footprint.width, device.width), 0),
      max(along(at.dy, inset.dy, footprint.height, device.height), 0),
    );
  }

  // The whole pixels of the target, each [targetShare] of [device]'s, the
  // layer holds before the [clip] it is drawn under, which starts inside the
  // layer's first copy pixel (ReadLayout.layer). The engine culls a picture
  // of a copy coarser than the target that lies wholly in them, against the
  // clip, though at the copy's scale it holds the screen inside the clip:
  // the copy starts past them.
  static Offset _insetUnder(
    Rect? clip,
    DeviceBox device,
    ReadLayout layout,
    int targetShare,
  ) {
    if (clip == null || layout.share <= targetShare) return Offset.zero;
    final under = clip.scaled(layout.view.devicePixelRatio);
    double past(double edge, double start) =>
        (max(edge - start - _pixelSlack, 0) / targetShare).ceilToDouble() *
        targetShare;
    return Offset(
      past(under.left, device.left),
      past(under.top, device.top),
    );
  }

  // How far, in device pixels, a clip may lie past a pixel's edge where it
  // only rounds off it.
  static const _pixelSlack = 1e-6;

  // A plan kept over a scroll keeps its layouts, and so their places.
  static final _inFrame = Expando<CornerPlace>();

  /// The copy of [layout] where it lies inside the copy at [outer], which
  /// holds its glass, or null where none of it does.
  ///
  /// [outer] is the copy where it is drawn, not where it lies in the frame:
  /// a copy held by another in turn holds no more of the screen than that one
  /// does, at its pixels or coarser. Placed against the whole of the copy
  /// around it, the sheet under a menu under a lens lay 164 levels off its
  /// backdrop in the lens (nested_deep_test).
  ///
  /// It is drawn at the outer copy's pixels. Glass that blurs its own copy
  /// from its levels and is finer than the outer copy is drawn at its own
  /// pixels instead, its layer halved into the outer copy's
  /// ([layerHalvings]), as an image of its copy shows it there: at the outer
  /// copy's pixels its blur spans fewer of them than its levels need
  /// (`CopyNeed.levelled`). Under a sheet's blur of 20 points, glass
  /// blurring by 2 lay 16 to 21 levels off its image that way, and the sheet
  /// stepped by as much whenever the glass switched between its image and
  /// the scene (nested_share_switch_test).
  ///
  /// A copy drawn at its own pixels fills its layer, with no room for what
  /// the glass reads past its clip, nor always for its levels: a button near
  /// the edge of the card that clips it showed the sheet over it without its
  /// fill, 25 levels off its image. There the layer is drawn at twice those
  /// pixels, and the copy lies in its corner as it does in the frame
  /// (filled_glass_under_clip_test).
  static CornerPlace? nestedIn(ReadLayout layout, CornerPlace outer) {
    final held = outer.heldInFrame;
    final cut = layout.nestedIn(held).intersect(layout.layerRect);
    if (cut.isEmpty) return null;
    final under = layout.clip?.intersect(held) ?? held;
    final device = layout.view.cover(
      cut,
      share: max(layout.share, outer.share),
    );
    CornerPlace at(int targetShare) => CornerPlace._(
      layout,
      cut,
      targetShare,
      under,
      device,
      layerHalvings: (outer.share ~/ targetShare).bitLength - 1,
      inset: _insetUnder(under, device, layout, targetShare),
    );
    if (layout.levels == null) return at(outer.share);
    final finest = outer.targetShare;
    final place = at(max(min(layout.share, outer.share), finest));
    final roomier = max(
      min(place.targetShare, max(layout.share ~/ 2, 1)),
      finest,
    );
    final holdsAll =
        place.levels != null &&
        encloses(layout.layer.rect, layout.copyBox.rect);
    return holdsAll || roomier == place.targetShare ? place : at(roomier);
  }

  /// The part of the copy's layer read, in the screen's logical pixels.
  final Rect cut;

  /// How many device pixels one pixel of the target the layer is drawn into
  /// stands for.
  final int targetShare;

  /// How many times the layer is halved into the copy that holds its glass,
  /// coarser than the layer's own pixels: a pass each.
  final int layerHalvings;

  /// The pixels of the layer, from its top left, the copy leaves empty
  /// before it starts: what they hold of the screen lies outside the layer.
  final Offset inset;

  /// How many of the copy's pixels it holds before the layer's top left,
  /// from [inset] on: Impeller cut the layer there, at the clip.
  final Offset lead;

  /// What cuts the layer, in the screen's logical pixels: the clip it is
  /// drawn under, or the screen ([ReadLayout.bound]).
  final Rect under;

  /// The layer, in the screen's device pixels, on the copy's pixels in the
  /// target: a layer off the target's pixels starts its fragments at the
  /// pixel it is rounded out to.
  final DeviceBox device;

  @override
  int get share => max(layout.share, targetShare);

  @override
  Offset get zero =>
      device.topLeft - (inset + lead) * fragmentsPerTexel.toDouble();

  /// Where the fragments a shader over the layer counts from [zero] start,
  /// in the fragments the engine counts from the layer's top left.
  Offset get fragmentOrigin => (zero - device.topLeft) / targetShare.toDouble();

  @override
  int get fragmentsPerTexel => share ~/ targetShare;

  @override
  DeviceBox get replayed => layout.copyBox;

  @override
  Offset get at => Offset(
    (layout.copyBox.left - zero.dx) / fragmentsPerTexel,
    (layout.copyBox.top - zero.dy) / fragmentsPerTexel,
  );

  Size get _copyBoxPixels => layout.copyBox.size / fragmentsPerTexel.toDouble();

  /// The screen rect (logical pixels) the copy covers, past which the read
  /// holds nothing.
  Rect get covers => layout.view.logical(device).intersect(layout.copyBounds);

  @override
  Rect? fragmentsOf(Rect shown) {
    final drawn = shown.intersect(cut);
    return drawn.isEmpty ? null : fragmentsAcross(drawn);
  }

  /// [shown] (screen logical pixels) in the fragments of a draw over the
  /// layer, whole: past the part of it the layer holds too.
  Rect fragmentsAcross(Rect shown) =>
      shown.scaled(devicePixelRatio).shift(-zero);

  /// The part of the layer the copy's own pixels fill, in the layer's own
  /// pixels.
  Size get copySize {
    final at = this.at;
    final footprint = _copyBoxPixels;
    return Size(
      min(
        (max(at.dx, inset.dx) + footprint.width).ceilToDouble(),
        device.width,
      ),
      min(
        (max(at.dy, inset.dy) + footprint.height).ceilToDouble(),
        device.height,
      ),
    );
  }

  /// The part of the screen [copyRect] holds, in device pixels.
  Rect get held {
    final rect = copyRect;
    final texel = fragmentsPerTexel.toDouble();
    final zero = this.zero;
    return Rect.fromLTRB(
      zero.dx + rect.left * texel,
      zero.dy + rect.top * texel,
      zero.dx + rect.right * texel,
      zero.dy + rect.bottom * texel,
    );
  }

  /// What the copy holds of the screen in the frame, in logical pixels:
  /// [held], cut to the clip where Impeller cuts the layer to it.
  ///
  /// The layers drawn in the copy are cut there too. Placed against the
  /// copy's whole box instead, glass reaching past it had its layer cut
  /// where the plan kept it whole, and started at the cut instead of its own
  /// pixels: a pill under glass under a clip bulged through the glass's rim,
  /// 59 levels off its backdrop, 31 under a copy of 2 x 2 pixels
  /// (clipped_image_read_test).
  Rect get heldInFrame {
    final layout = this.layout;
    final view = layout.view;
    final inCopy = held
        .scaled(1 / view.devicePixelRatio)
        .intersect(layout.copyBounds);
    return ImpellerLayers.keepsWholeOn(device, under, view)
        ? inCopy
        : inCopy.intersect(under);
  }

  /// The rect the copy fills in the layer, in the layer's own pixels.
  Rect get copyRect {
    final at = this.at;
    final size = copySize;
    final footprint = _copyBoxPixels;
    return Rect.fromLTRB(
      max(at.dx, inset.dx),
      max(at.dy, inset.dy),
      min(at.dx + footprint.width, size.width),
      min(at.dy + footprint.height, size.height),
    );
  }

  @override
  double get baked => layout.bakedIn(targetShare);

  @override
  (Size, Rect) get _inPlaceInput => (copySize, copyRect);

  /// How `backdrop_frost.frag` reads the layer, [size] of it, to cover
  /// [shown] (screen logical pixels) pixel by pixel, frosted by [tap]
  /// device pixels, or null where none of [shown] lies in it.
  ///
  /// [dissolve] is in the screen's logical rows.
  FrostSampling? frostSampling(
    Rect shown,
    double tap, {
    required Size size,
    FrostDissolve dissolve = FrostDissolve.none,
  }) {
    final fragments = fragmentsOf(shown);
    if (fragments == null) return null;
    final at = this.at;
    final footprint = _copyBoxPixels;
    final end = (device.rect.bottomRight - zero) / fragmentsPerTexel.toDouble();
    return FrostSampling(
      size: size,
      bounds: Rect.fromLTRB(
        max(at.dx, inset.dx) + 0.5,
        max(at.dy, inset.dy) + 0.5,
        min(at.dx + footprint.width, end.dx) - 0.5,
        min(at.dy + footprint.height, end.dy) - 0.5,
      ),
      frost: tap / fragmentsPerTexel,
      texelsPerFragment: 1 / fragmentsPerTexel,
      shown: fragments,
      dissolve: dissolve.mapped(0, devicePixelRatio).mapped(-zero.dy, 1),
      origin: fragmentOrigin,
    );
  }

  /// Where the copy's levels lie in the layer, counted in the target's
  /// pixels, or null where it carries none.
  ///
  /// Where what the layer is drawn under would cut the levels' rows off
  /// ([under], [ImpellerLayers.keepsPinnedWhole]), as a coarser copy's
  /// footprint cuts glass it holds near its bottom, the copy carries none,
  /// nor where the footprint leaves out the side they lie at, nor where the
  /// copy holds pixels before the cut ([lead]), which it does only then.
  @override
  late final LevelStrip? levels = () {
    final levels = layout.levels;
    if (levels == null || lead != Offset.zero) return null;
    final copy = copyRect.size / targetShare.toDouble();
    final strip = _stripOf(
      levels,
      Size(copy.width.ceilToDouble(), copy.height.ceilToDouble()),
      side: layout.levelSide,
    );
    final start = levelAt.translate(strip.left, strip.top);
    return start.dx >= 0 && start.dy >= 0 && _keepsWhole(_levelSize(strip))
        ? strip
        : null;
  }();

  /// Where the layer has no room for the copy's levels.
  @override
  bool get blursInPlace => levels == null && (layout.levels?.blurs ?? false);

  /// Whether the layer has no room for the levels a fill is mixed in from:
  /// what reads the copy here shows none of it.
  bool get losesFill =>
      levels == null &&
      switch (layout.levels) {
        final wanted? => wanted.fills || wanted.bandFill > 0,
        null => false,
      };

  /// The layers the copy passes through where it lies, each a pass of the
  /// frame: the frost drawn into it at its own pixels, then its levels'
  /// passes, or the blur in their place ([ImpellerBlur.passes]), and the
  /// layers that halve it ([ReadLayout.halvings]).
  int get passes => _passesWith(levels?.passes);

  /// The [passes] an image of the copy spares as the image rent weighs them,
  /// its levels' as [LevelStrip.sparedPasses].
  int get sparedPasses => _passesWith(levels?.sparedPasses);

  int _passesWith(int? levelPasses) =>
      layout.frostLayersIn(targetShare) +
      (levelPasses ?? (blursInPlace ? ImpellerBlur.passes : 0)) +
      layout.halvings +
      layerHalvings;

  @override
  Offset get levelAt => copyRect.topLeft / targetShare.toDouble();

  /// The part of the layer, from its corner, the passes of its [levels]
  /// draw: the copy and its levels beside it, in the layer's coordinates;
  /// nothing where it carries none.
  Size get levelsSize => switch (levels) {
    final strip? => _levelSize(strip),
    null => Size.zero,
  };

  /// The layer's size in device pixels: the part of the screen it covers,
  /// and past it the room of its levels where the layer has none for them.
  Size get layerSize => _sizeWith(levelsSize);

  Size _levelSize(LevelStrip strip) {
    final at = levelAt;
    final size = strip.size;
    return Size(at.dx + size.width, at.dy + size.height) *
        targetShare.toDouble();
  }

  bool _keepsWhole(Size size) => ImpellerLayers.keepsPinnedWhole(
    device.topLeft & _sizeWith(size),
    under.scaled(devicePixelRatio),
  );

  Size _sizeWith(Size size) => Size(
    max(device.width, size.width),
    max(device.height, size.height),
  );

  /// Where the copy's top left lies in the layer's coordinates.
  Offset get copyOrigin => device.topLeft + at;

  /// The rect the copy fills at [copyOrigin], out to whole pixels of the
  /// target as an image of it is, inside [within].
  ///
  /// A copy cut at the screen's edge ends off them, and Impeller, weighing
  /// whether to draw a layer under the clip whole, rounds the layer out past
  /// it: glass held in the copy near that edge kept its levels in an image
  /// of the copy and lost them where the copy was drawn in the frame, 117
  /// levels apart (nested_level_bound_test).
  Rect copyIn(Rect within) {
    final copy = copyOrigin & _copyBoxPixels;
    final pixel = targetShare.toDouble();
    final start = device.topLeft + inset;
    return Rect.fromLTRB(
      max((copy.left / pixel).floorToDouble() * pixel, start.dx),
      max((copy.top / pixel).floorToDouble() * pixel, start.dy),
      (copy.right / pixel).ceilToDouble() * pixel,
      (copy.bottom / pixel).ceilToDouble() * pixel,
    ).intersect(within);
  }
}

/// A copy at an offset in an image of the copy's own pixels, which glass
/// stretches over the screen's.
@internal
final class ImagePlace extends CopyPlace {
  /// The copy of [layout] at [at] in an image.
  const ImagePlace(super.layout, this.at) : super._();

  /// The size of a copy of [layout], in the image's pixels.
  static (int, int) sizeOf(ReadLayout layout) =>
      layout.imageBox!.pixelsOn(layout.share);

  /// The size a copy of [layout] takes in the image with the levels it
  /// carries under it, in the image's pixels.
  static (int, int) reservedOf(ReadLayout layout) {
    final (width, height) = sizeOf(layout);
    final levels = layout.levels;
    if (levels == null || layout.imageBlursInPlace) return (width, height);
    final size = LevelStrip(
      levels,
      devicePixelRatio: layout.view.devicePixelRatio,
      share: layout.share,
      copy: Size(width.toDouble(), height.toDouble()),
      grid: Offset.zero,
    ).size;
    return (size.width.ceil(), size.height.ceil());
  }

  @override
  final Offset at;

  @override
  int get share => layout.share;

  @override
  int get fragmentsPerTexel => layout.share;

  @override
  DeviceBox get replayed => layout.imageBox!;

  /// The screen's pixels glass that draws over [drawn] (logical pixels)
  /// paints of this copy, the one its antialiased edge reaches past it
  /// included.
  DeviceBox paintedOver(Rect drawn) => layout.view
      .cover(drawn.inflate(1 / layout.view.devicePixelRatio))
      .intersect(replayed);

  /// The screen rect the copy holds, in logical pixels.
  Rect get rect => layout.imageRect!;

  @override
  Offset get zero => replayed.topLeft - at * fragmentsPerTexel.toDouble();

  @override
  Rect fragmentsOf(Rect shown) =>
      shown.intersect(rect).scaled(devicePixelRatio).shift(-zero);

  /// [shown] (screen logical pixels) in the image's pixels.
  Rect texelsOf(Rect shown) {
    final rect = this.rect;
    final pixels = this.pixels;
    return Rect.fromLTRB(
      (shown.left - rect.left) * pixels + at.dx,
      (shown.top - rect.top) * pixels + at.dy,
      (shown.right - rect.left) * pixels + at.dx,
      (shown.bottom - rect.top) * pixels + at.dy,
    );
  }

  /// How `backdrop_frost.frag` reads the image of [image] pixels to frost
  /// the copy by [tap] device pixels, drawn under a canvas that takes the
  /// screen to the image.
  ///
  /// [dissolve] is in the screen's logical rows. Where the read's copy in
  /// the frame ends at [cut] (the screen's device pixels), the frost reads
  /// the image no further, as it reads that copy.
  FrostSampling frostSampling(
    Size image,
    double tap, {
    FrostDissolve dissolve = FrostDissolve.none,
    DeviceBox? cut,
  }) {
    final rect = this.rect;
    final held = switch (cut) {
      final cut? => replayed.rect.intersect(cut.rect),
      null => replayed.rect,
    };
    final texel = fragmentsPerTexel.toDouble();
    return FrostSampling(
      size: image,
      bounds: Rect.fromPoints(
        (held.topLeft - zero) / texel,
        (held.bottomRight - zero) / texel,
      ).deflate(0.5),
      frost: tap / fragmentsPerTexel,
      texelsPerFragment: 1,
      // The rect drawn bounds the frost.
      shown: Rect.largest,
      dissolve: dissolve.mapped(-rect.top, pixels).mapped(at.dy, 1),
    );
  }

  /// The copy's size in the image, in its pixels.
  Size get size {
    final (width, height) = sizeOf(layout);
    return Size(width.toDouble(), height.toDouble());
  }

  /// Where the copy lies in the image.
  Rect get bounds => at & size;

  @override
  double get baked => layout.bakedFrost;

  @override
  (Size, Rect) get _inPlaceInput => (size, Offset.zero & size);

  @override
  LevelStrip? get levels => switch (layout.levels) {
    final levels? when !layout.imageBlursInPlace => _stripOf(levels, size),
    _ => null,
  };

  /// Where the copy in the frame does ([ReadLayout.imageBlursInPlace]).
  @override
  bool get blursInPlace =>
      layout.imageBlursInPlace && (layout.levels?.blurs ?? false);

  @override
  Offset get levelAt => at;

  /// From the screen's logical pixels to the copy's place in the image.
  Matrix4 get screenToImage {
    final rect = this.rect;
    final pixels = this.pixels;
    return Matrix4.translationValues(
      at.dx - rect.left * pixels,
      at.dy - rect.top * pixels,
      0,
    )..scaleByDouble(pixels, pixels, 1, 1);
  }
}
