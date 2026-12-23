import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/composer/copy_frost.dart';
import 'package:liquid_glass_renderer/src/composer/copy_levels.dart';
import 'package:liquid_glass_renderer/src/composer/copy_read.dart';
import 'package:liquid_glass_renderer/src/composer/group_atlas.dart';
import 'package:liquid_glass_renderer/src/composer/rig_fill.dart';
import 'package:liquid_glass_renderer/src/composer/scene_out.dart';
import 'package:liquid_glass_renderer/src/composer/site.dart';
import 'package:liquid_glass_renderer/src/composer/tracked_plan_site.dart';
import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/glass_work.dart';
import 'package:liquid_glass_renderer/src/painting/impeller_blur.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_cause.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';
import 'package:liquid_glass_renderer/src/painting/rect_scaling.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/impeller.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:liquid_glass_renderer/src/plan/work.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/filter_pass_transform.dart';
import 'package:liquid_glass_renderer/src/rendering/held_filters.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/shading.dart';

/// A [RenderLiquidGlassLayer] as the frame's composer draws it: the site the
/// plan asks, and the glass drawn over a copy of what lies under it, or as
/// the first glass of a read that holds other glass and bands.
///
/// It reads the glass through [ComposedGlassLayer] and lives as long as the
/// glass, which disposes it.
@internal
final class GlassPlanSite extends TrackedPlanSite {
  GlassPlanSite._(this.glass) : super(glass);

  /// The plan site of [glass], made the first time the composer meets it.
  factory GlassPlanSite.of(RenderLiquidGlassLayer glass) {
    if (glass.attachment case final GlassPlanSite site) return site;
    final site = GlassPlanSite._(glass);
    glass.attachment = site;
    return site;
  }

  /// The glass.
  final RenderLiquidGlassLayer glass;

  late final GlassPainter _painter = GlassPainter(this);

  late final RigFill _rigFill = RigFill(glass.rig);

  _Frame? _frame;

  // Kept while the glass rests, so its ask stays equal with no new role.
  PainterRole? _role;

  ImageCopy? _debugImageCopy;
  Rect? _debugImageRect;

  PainterRole _roleAt(Matrix4 screen) {
    final storage = screen.storage;
    final x = storage[12];
    final y = storage[13];
    final held = _role;
    if (held != null &&
        held.originOnScreen.dx == x &&
        held.originOnScreen.dy == y) {
      return held;
    }
    return _role = PainterRole(_painter, originOnScreen: Offset(x, y));
  }

  _Frame? get _drawingFrame {
    final frame = _frame;
    assert(
      frame != null,
      'The glass was planned to draw a read without an ask this frame.',
    );
    return frame;
  }

  // Whether the shader blurs the copy it draws over from the levels beside
  // it. Where a policy turns it off, or the glass parts colors by
  // dispersion, which reads three points of the copy, Impeller blurs the
  // copy instead.
  bool get _blursCopies =>
      glassPolicy.shaderBlurs && glass.settings.lens.dispersion == 0;

  // What the glass blurs a copy by at [scale] times its logical pixels, on
  // a screen of [dpr]: the levels its read lays out, or null for none, and
  // what its shader blurs by from them.
  //
  // NEAR: the levels span the ramp's inner two stops, so the outer point of
  // the rim blurs no further than they reach, and not at all where the glass
  // blurs nothing inside: a level pass for each control would buy a 1 pt
  // band.
  ({CopyLevels? levels, GlassBlur blur}) _copyBlurAt(double dpr, double scale) {
    final key = (glass.blurRecipes, dpr, scale);
    final held = _heldCopyBlur;
    if (held != null && held.key == key) return held.blur;
    final (:blur, :fill) = glass.blurRecipes;
    double sigma(double strength) => blur.radius * strength * blur.unit * scale;
    final stops = blur.stops;
    final deep = sigma(stops[0].strength);
    final rim = sigma(stops[1].strength);
    final fills =
        fill.radius > 0 &&
        (fill.lighten > 0 || fill.darken > 0 || fill.cover > 0);
    final levels = CopyLevels(
      least: min(deep, rim),
      most: max(deep, rim),
      fill: fills ? fill.radius * fill.unit * scale : 0,
      margin: switch (blur.margin) {
        final margin? => margin * scale,
        null => null,
      },
    );
    final drawn = (
      levels: levels.blurs || levels.fills ? levels : null,
      blur: GlassBlur(
        sigmas: [for (final stop in stops) sigma(stop.strength) * dpr],
        depths: [for (final stop in stops.skip(1)) stop.depth * dpr],
        fillMix: [
          clampDouble(fill.lighten, 0, 1),
          clampDouble(fill.darken, 0, 1),
          clampDouble(fill.cover, 0, 1),
        ],
      ),
    );
    _heldCopyBlur = (key: key, blur: drawn);
    return drawn;
  }

  ({Object key, ({CopyLevels? levels, GlassBlur blur}) blur})? _heldCopyBlur;

  // The need of glass that blurs a copy from [levels] on a screen of [dpr],
  // or null where Impeller blurs it instead, or until the levels' program
  // loads.
  CopyNeed? _levelledNeed(CopyLevels? levels, double dpr) {
    if (levels == null || !_blursCopies || !CopyLevelPasses.ready) return null;
    return CopyNeed.levelled(
      levels,
      devicePixelRatio: dpr,
      maxShare: glassPolicy.maxCopyShare,
      fittedBlur: glass.settings.blur == null,
      captureShare: glass.blurRecipes.blur.captureShare,
    );
  }

  @override
  SiteAsk askAttached(ViewPixels view) {
    final (answer, frame) = _answer(view);
    _frame = frame;
    return answer;
  }

  (SiteAsk, _Frame?) _answer(ViewPixels view) {
    final glass = this.glass;
    final settings = glass.settings;
    final bounds = glass.filterMaterialBounds;
    if (!glass.rig.hasSlot || bounds == null || glass.drawableEmpty) {
      return (SiteAsk.none, null);
    }
    final appearances = glass.appearances;
    final hasGeometry = glass.shapes.count != 0 && glass.geometry != null;
    var noJoin = glass.field != null || appearances is! OneAppearance
        ? NoJoin.field
        : settings.lens.drawnShrink != 0 ||
              settings.lens.drawnPull != 0 ||
              glass.aberrates
        ? NoJoin.ownCenter
        : glass.glassShadowsFade
        ? NoJoin.fadingShadows
        : !hasGeometry
        ? NoJoin.noGeometry
        : null;
    final dpr = view.devicePixelRatio;
    final screen = filterPassTransform(
      glass,
      passOrigin: Offset.zero,
      translation: glass.compositorTranslation,
    );
    // A scale along the axes scales the filter's blur and reach on the
    // screen, along each axis on its own, as Impeller scales the backdrop
    // filter's blur. Impeller blurs a scaled canvas with other taps than the
    // same blur unscaled: NEAR, at most 5 channel levels apart in the host
    // test of glass scaled 1.2 under a blur of 8 px, and only while the glass
    // is scaled.
    final storage = screen.storage;
    final stretch = max(storage[0].abs(), storage[5].abs());
    // What the shader paints: the material, not the rect it is drawn in.
    final drawn = MatrixUtils.transformRect(screen, bounds);
    final shifted = drawn.inflate(
      (_shiftReach(settings, bounds) + 1) * stretch,
    );
    final blurSigma = glass.blurSigma;
    double backdropBlurReach(double sigma) =>
        sigma > 0 ? ImpellerBlur.reach(sigma, dpr, stretch: stretch) : 0;
    final paints = glass.paints;
    final census = glass.census;
    final place = ScreenPlace.of(screen);
    if (place is Turned) {
      final answer = SiteAsk(
        drawn: drawn,
        reads: shifted.inflate(backdropBlurReach(blurSigma)),
        look: FilterLook(
          key: null,
          need: const PlainNeed(),
          glass: GlassLook(census: census),
        ),
        role: _roleAt(screen),
        noJoin: noJoin,
        groupsBackdrop: hasGeometry,
        backdropOnly: LiquidGlassBackdropCause.turned,
        paints: paints,
        glows: glass.glows.count,
      );
      return (answer, null);
    }
    final (scaleX, scaleY) = place is Scaled ? (place.x, place.y) : (1.0, 1.0);
    if (place is Scaled) noJoin ??= NoJoin.scaled;
    final logical = MatrixUtils.transformRect(screen, glass.filterClip!);
    // The shader blurs round, by the mean of the glass's two scales.
    final (:levels, :blur) = _copyBlurAt(dpr, sqrt(scaleX * scaleY));
    final levelled = _levelledNeed(levels, dpr);
    final sigma = levelled == null ? blurSigma : 0.0;
    final blurX = sigma * scaleX;
    final blurY = sigma * scaleY;
    final need =
        levelled ??
        CopyNeed.blurred(
          min(blurX, blurY),
          devicePixelRatio: dpr,
          maxShare: glassPolicy.maxCopyShare,
        );
    final appearance = appearances.face;
    final answer = SiteAsk(
      drawn: drawn,
      reads: shifted.inflate(
        levelled == null ? backdropBlurReach(sigma) : need.reachAt(dpr),
      ),
      seenPast: sigma > 0 || settings.lens.dispersion != 0
          ? null
          : levels != null && levels.blurs
          ? _blurSeenPast(min(blur.sigmas[2] / dpr, levels.most))
          : need.share / dpr,
      clip: switch (glass.retainedClipBounds) {
        final clip? => MatrixUtils.transformRect(
          screen,
          clip.shift(-glass.compositorTranslation),
        ),
        null => null,
      },
      look: FilterLook(
        key: (
          settings,
          appearance.colorModel,
          appearance.visibility,
          dpr,
          need.levels,
          need.share,
        ),
        need: need,
        imageRead: sigma > 0 ? BlurredImage(blurX, blurY) : null,
        glass: GlassLook(
          drawsBand:
              glass.bandVariant != null &&
              sigma == 0 &&
              !(levels?.blurs ?? false),
          tint: appearance.tint,
          census: census,
        ),
      ),
      role: _roleAt(screen),
      noJoin: noJoin,
      groupsBackdrop: hasGeometry,
      paints: paints,
      glows: glass.glows.count,
      parts: [
        for (final part in glass.materialParts)
          MatrixUtils.transformRect(screen, part),
      ],
    );
    return (answer, (screen: screen, logical: logical, blur: blur));
  }

  // Where the origin of the canvas the glass paints in lies on the screen,
  // with the glass's origin at [origin].
  Offset _canvasOnScreen(Offset origin) => origin - glass.filterPaintOffset;

  // Where the origin of the encoded shapes lies on the screen, in device
  // pixels, with the glass's origin at [origin].
  Offset _shapesOnScreen(Offset origin) =>
      (origin + glass.encodedShift) * glass.devicePixelRatio;

  PictureLayer? get _shadowsUnder =>
      glass.shadowsUnderGlass ? glass.glassShadowPicture : null;

  // The shadows this glass, drawn in another glass's read, casts under it:
  // its fate laid them under already.
  ui.Picture? _shadowUnderRead() {
    assert(
      glass.shadowsUnderGlass,
      "Glass in another glass's read lays its shadows under before any read "
      'is drawn.',
    );
    return glass.glassShadowPicture?.picture;
  }

  @override
  void beginAttached(SiteFate fate) {
    final glass = this.glass;
    if (!kReleaseMode) {
      _debugImageCopy = null;
      _debugImageRect = null;
    }
    final drawsOwnGeometry = switch (fate) {
      HiddenFate() => false,
      LeadFate(:final read) ||
      FollowFate(:final read) => read.geometryKind is! SharedAtlas,
    };
    if (drawsOwnGeometry) glass.placeAtlas();
    final rig = glass.rig;
    if (!rig.hasSlot) {
      _rigFill.hide();
      glass.placeShadows(under: false);
      return;
    }
    switch (fate) {
      case HiddenFate():
        _rigFill.hide();
        glass.placeShadows(under: false);
      case LeadFate(:final read) when read.source is! BackdropRead:
        _painter.beginRead(read);
        glass.placeShadows(under: !glass.glassShadowsFade);
      case LeadFate():
        break;
      case FollowFate(:final read):
        // The glass over a band draws it, in the band's place.
        if (read.bandPainter?.ask.role
            case PainterRole(painter: GlassPainter(:final owner))
            when identical(owner, this)) {
          _painter.beginRead(read);
        }
        _rigFill.hide();
        // Another layer draws this glass. Its shadows lie under that layer's
        // filter, or, over a band, stay cut outside the glass: a band's bar
        // spends next to nothing on them.
        if (_bandOf(read) == null) {
          glass.placeShadows(under: true);
          glass.glassShadowPicture?.remove();
        } else {
          glass.placeShadows(under: false);
        }
    }
  }

  @override
  void showAttached(GlassRead read, ReadPixels pixels) {
    switch (pixels) {
      case BackdropPixels(:final group):
        _showBackdrop(group);
      case ScenePixels(:final corner):
        final frame = _drawingFrame;
        if (frame == null) {
          _rigFill.hide();
          return;
        }
        _painter._showScene(read, frame, corner);
      case final ImagePixels pixels:
        final frame = _drawingFrame;
        if (frame == null) {
          _rigFill.hide();
          return;
        }
        _painter._showImage(read, frame, pixels);
    }
  }

  void _showBackdrop(BackdropKey? group) {
    glass.placeShadows(under: false);
    if (glass.bindsBackdropFilter) glass.bindFilter();
    _rigFill.showBackdrop(
      group,
      work: backdropFilterWork(
        (glass.filterClip?.size ?? Size.zero) * glass.devicePixelRatio,
        blurs: glass.blurSigma > 0,
      ),
    );
  }

  @override
  Map<LiquidGlassPassKind, LiquidGlassPassWork> get standingWork =>
      _rigFill.standingWork;

  @override
  void addAttachedOutput(SceneOut out, CornerRead outer) {
    if (fate case LeadFate(:final read)) _painter.addOutput(out, outer, read);
  }

  @override
  void dispose() {
    _painter.dispose();
    _rigFill.dispose();
  }
}

typedef _Frame = ({Matrix4 screen, Rect logical, GlassBlur blur});

List<(GlassPlanSite, PainterRole, Rect)> _glassIn(GlassRead read) => [
  for (final member in read.glassMembers)
    if (member.ask.role
        case final PainterRole role &&
            PainterRole(painter: GlassPainter(:final owner)))
      (owner, role, member.ask.drawn),
];

BandLook? _bandOf(GlassRead read) => switch (read.lead.ask.role) {
  BandSiteRole(:final look) => look,
  _ => null,
};

// Whether the glass [read] holds fills of its own beside the band leading
// it, so it draws the band under itself and fills from what the band draws
// over its fill level.
bool _drawsBandUnder(GlassRead read) =>
    read.lead.isBand &&
    (read.bandPainter?.ask.look.need.levels?.fills ?? false);

// How far glass that draws [look]'s band beside it moves what it shows
// toward the band's fill, as `fillMix` takes it, or null where the band
// fills nothing or the glass draws the band under itself: the glass fills
// nothing of its own, and under it the band fills as its mask keeps the fill
// at the middle row of [glass], which [read] draws. NEAR: a soft band's mask
// falls across glass that spans part of its dissolve, which this takes at
// one row.
List<double>? _bandFillUnder(GlassRead read, BandLook? look, Rect glass) {
  if (look == null || !look.band.fill.fills || _drawsBandUnder(read)) {
    return null;
  }
  final [lighten, darken, cover, follows] = bandFillOf(look.band);
  final kept = follows > 0 ? look.dissolve.at(glass.center.dy) : 1.0;
  return [lighten * kept, darken * kept, cover * kept];
}

// The band [look] in a draw whose fragment zero lies at [origin] on the
// screen, one fragment [targetShare] device pixels: [shown] (device pixels
// from [origin]) of the band in it, blurred from the levels beside the copy
// the glass reads, which the plan lays out for the band's frost too, and
// filled from the band's fill level beside it, which [fillAt] finds.
BandUniforms _bandUniformsOf(
  BandLook look, {
  required Offset origin,
  required int targetShare,
  required Rect shown,
  required List<double> fillAt,
}) {
  final band = look.band;
  final dpr = look.devicePixelRatio;
  double row(double y) => (y * dpr - origin.dy) / targetShare;
  final fade = band.fadeColor;
  final alpha = fade.a * band.presence;
  final dissolve = look.dissolve;
  final (lineStart, lineEnd) = band.lineRows(look.shown, dpr);
  final line = band.drawnLine;
  return BandUniforms(
    laneBlock(BandLane.values, {
      BandLane.rect: [
        shown.left / targetShare,
        shown.top / targetShare,
        shown.right / targetShare,
        shown.bottom / targetShare,
      ],
      BandLane.sigma: [band.sigma * dpr],
      BandLane.fadeWhole: [row(dissolve.whole)],
      BandLane.fadeGone: [row(dissolve.gone)],
      BandLane.lighten: [band.drawnLighten],
      BandLane.fade: [fade.r * alpha, fade.g * alpha, fade.b * alpha, alpha],
      BandLane.hairlineRows: [row(lineStart), row(lineEnd)],
      BandLane.hairlineAlpha: [line.a],
      BandLane.presence: [band.presence],
      BandLane.saturation: [band.drawnSaturation],
      BandLane.hairlineColor: [line.r, line.g, line.b],
      BandLane.frostFloor: [dissolve.floor],
      BandLane.fadeFloor: [if (band.fadeDissolves) 0 else 1],
      BandLane.taper: dissolve.taper.stops,
      BandLane.fadesOut: [if (dissolve.fadesOut) 1 else 0],
      BandLane.fill: bandFillOf(band),
      BandLane.fillAt: band.fill.fills ? fillAt : const [0, 0, 0],
    }),
  );
}

/// What draws a read whose first glass is [owner]'s, with every glass and
/// band the read holds.
@internal
final class GlassPainter implements ReadPainter {
  /// Creates the painter of [owner].
  GlassPainter(this.owner);

  /// The glass whose reads it draws.
  final GlassPlanSite owner;

  RenderLiquidGlassLayer get _glass => owner.glass;

  GroupAtlas? _groupAtlas;

  GlassDraw? _debugDraw;

  static const int _leadAndHeldReads = 2;
  final _inSceneFilters = HeldFilters<GlassDraw>(_leadAndHeldReads);

  /// Gathers the shapes of every glass [read] holds into one atlas, where
  /// the read draws them all from one.
  void beginRead(GlassRead read) {
    if (read.geometryKind is! SharedAtlas) return;
    final members = _glassIn(read);
    final (first, _, _) = members.first;
    (_groupAtlas ??= GroupAtlas(_glass.newGeometryRenderer())).gather(
      [
        for (final (site, role, drawn) in members)
          (
            shapes: site.glass.shapes,
            onScreen: site._shapesOnScreen(role.originOnScreen),
            drawn: drawn,
            appearance: site.glass.appearances.face,
          ),
      ],
      first.glass.need,
    );
  }

  // From the screen, as [drawn] says where an image serves the read, to the
  // glass's coordinates, and where in them the copy may be read.
  (Matrix4, Rect?) _readMapping(
    GlassRead read,
    _Frame frame,
    ScreenAsDrawn? drawn,
  ) {
    final now = switch (read.geometryKind) {
      SharedAtlas() => _groupAtlas?.origin,
      ComputedShape() || OwnAtlas() => null,
    };
    if (now == null) {
      return (
        Matrix4.inverted(frame.screen),
        switch (_glass.backdropBounds) {
          final bounds? when drawn != null => steadyRect(bounds),
          final bounds => bounds,
        },
      );
    }
    final origin = drawn == null ? now : steadyOffset(now - drawn.rode);
    final footprint = drawn?.rect(read.footprint) ?? read.footprint;
    return (
      Matrix4.translationValues(-origin.dx, -origin.dy, 0),
      footprint.shift(-origin),
    );
  }

  GlassDraw _readDraw(GlassRead read, _Frame frame, PlacedCopy copy) {
    final glass = _glass;
    final drawn = switch (copy) {
      final ImageCopy image => image.screenOf(read),
      CornerRead() => null,
    };
    Rect placed(Rect now) => drawn?.rect(now) ?? now;
    final look = switch (_bandOf(read)) {
      final now? => drawn?.band(now) ?? now,
      null => null,
    };
    final (:reading, :zero, :covers) = copy.glassReading(
      frame.blur,
      bandFill: _bandFillUnder(
        read,
        look,
        placed(
          read.glassMembers
              .map((site) => site.ask.drawn)
              .reduce((a, b) => a.expandToInclude(b)),
        ),
      ),
    );
    final kind = read.geometryKind;
    assert(
      kind is SharedAtlas ||
          (kind is ComputedShape) == (glass.geometry is ComputedGeometry),
      'A read of one glass draws the geometry that glass encoded.',
    );
    final group = kind is SharedAtlas ? _groupAtlas! : null;
    final (binding, groupTints) = switch (group) {
      null => (glass.ownBinding, false),
      GroupAtlas(:final lease!, :final bounds) => (
        glass.bindingOf(AtlasGeometry(lease), bounds: bounds),
        lease.looks.isNotEmpty,
      ),
    };
    final (screenToGlass, backdropBounds) = _readMapping(read, frame, drawn);
    final mirror = switch (covers ?? read.inFrame?.covers) {
      final now? => placed(now),
      null => null,
    };
    final within = mirror == null
        ? null
        : MatrixUtils.transformRect(screenToGlass, mirror);
    final draw = glass.drawOver(
      binding,
      mapping: MatteMapping.of(
        screenToGlass,
        devicePixelRatio: glass.devicePixelRatio,
        origin: zero,
        targetShare: reading.targetShare.toDouble(),
        backdropBounds: within == null
            ? backdropBounds
            : backdropBounds?.intersect(within) ?? within,
      ),
      reading: reading,
      band: look == null
          ? null
          : _bandUniformsOf(
              look,
              origin: zero,
              targetShare: reading.targetShare,
              shown: copy.place.fragmentsOf(look.shown) ?? Rect.zero,
              fillAt: bandFillLanes(
                copy.place.levels,
                at: copy.place.levelAt,
              ),
            ),
      bandUnder: look != null && _drawsBandUnder(read),
      faded: copy.place.blursOrFills,
      groupTints: groupTints,
      glows: group == null ? null : _glowsIn(read, group),
    );
    if (!kReleaseMode) _debugDraw = draw;
    return draw;
  }

  // The glows of every glass [read] holds, each in the matte of [group]'s
  // atlas, whose origin lies at the group's on the screen.
  DrawnGlows _glowsIn(GlassRead read, GroupAtlas group) {
    var glows = DrawnGlows.none;
    for (final (site, role, _) in _glassIn(read)) {
      final glass = site.glass;
      glows = glows.followedBy(
        glass.glows.translated(
          (role.originOnScreen - group.origin) * glass.devicePixelRatio,
        ),
      );
    }
    return glows;
  }

  static final ui.ImageFilter _drawsNothing = ui.ImageFilter.matrix(
    Matrix4.identity().storage,
  );

  static const Object _noImageKey = Object();

  @override
  ui.ImageFilter readFilter(GlassRead read, CornerRead corner) {
    final frame = owner._drawingFrame;
    return frame == null ? _drawsNothing : _readFilter(read, frame, corner);
  }

  ui.ImageFilter _readFilter(GlassRead read, _Frame frame, CornerRead corner) {
    final draw = _readDraw(read, frame, corner);
    return _inSceneFilters.of(draw, () => _glass.shading.filter(draw));
  }

  // The glass over an image paints the whole of the copy, which stays while
  // the image is held. Painted over its own frame, the rect grows and shrinks
  // as the glass's shapes come and go, and a Pixel 6a reads the image a
  // fraction of a pixel aside for each size: an island far from one that
  // grew in stood 1.28 levels off on average, 21 at most, until the next.
  (GlassDraw, Rect) _imageDraw(GlassRead read, _Frame frame, ImageCopy copy) =>
      (_readDraw(read, frame, copy), copy.rect.scaled(_glass.devicePixelRatio));

  // The glass's [frame] as it lay when [copy], which [read] shows, was drawn.
  static _Frame _asDrawn(_Frame frame, GlassRead read, ImageCopy copy) => (
    screen: copy.screenOf(read).transform(frame.screen),
    logical: frame.logical,
    blur: frame.blur,
  );

  @override
  Object imageKey(GlassRead read, ImageCopy copy) {
    final frame = owner._drawingFrame;
    return frame == null
        ? _noImageKey
        : _imageDraw(read, _asDrawn(frame, read, copy), copy);
  }

  @override
  ui.Picture recordImage(
    GlassRead read,
    ImageCopy copy,
    Matrix4 screenToCanvas,
  ) {
    final frame = owner._drawingFrame;
    if (!kReleaseMode) GlassWork.pictures++;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..transform(screenToCanvas.storage);
    if (frame != null) {
      final (draw, device) = _imageDraw(
        read,
        _asDrawn(frame, read, copy),
        copy,
      );
      _glass.shading.paintRect(canvas, device, draw);
    }
    return recorder.endRecording();
  }

  Matrix4 _screenToCanvas(_Frame frame) {
    final glass = _glass;
    final canvasToScreen = frame.screen.clone()
      ..multiply(
        Matrix4.translationValues(
          -glass.filterPaintOffset.dx,
          -glass.filterPaintOffset.dy,
          0,
        ),
      );
    return Matrix4.tryInvert(canvasToScreen)!..multiply(
      Matrix4.diagonal3Values(
        1 / glass.devicePixelRatio,
        1 / glass.devicePixelRatio,
        1,
      ),
    );
  }

  List<(ui.Picture, Offset)> _shadowsOfOthers(GlassRead read, _Frame frame) {
    if (_bandOf(read) != null) return const [];
    final storage = frame.screen.storage;
    final canvas = owner._canvasOnScreen(Offset(storage[12], storage[13]));
    return [
      for (final (other, role, _) in _glassIn(read))
        if (!identical(other, owner))
          if (other._shadowUnderRead() case final picture?)
            (picture, other._canvasOnScreen(role.originOnScreen) - canvas),
    ];
  }

  // The hard edge around the glass of a read the plan cuts to its glass
  // (GlassRead.clipsToGlass), in the screen's device pixels.
  //
  // A pixel at two corners keeps the edge's bounds at the layer's: Impeller
  // would cut the layer, and the fragment coordinates the glass reads start
  // at the cut (see [ImpellerLayers]).
  ui.Path? _clipIn(GlassRead read, Rect copyLayer) {
    if (!read.clipsToGlass) return null;
    final dpr = _glass.devicePixelRatio;
    final path = ui.Path();
    void add(Rect rect) => path.addRect(rect.scaled(dpr));
    for (final member in read.members) {
      add(member.ask.drawn.inflate(PlanPolicy.clipApron / dpr));
    }
    final (topLeft, bottomRight) = ImpellerLayers.pinsOf(copyLayer, dpr);
    add(topLeft);
    add(bottomRight);
    return path;
  }

  late CornerRead _shownCorner;
  late ui.ImageFilter _shownFilter;
  ui.Path? _shownClip;
  late Matrix4 _shownToCanvas;
  List<(ui.Picture, Offset)> _shownUnder = const [];
  Object? _shownKey;

  void _showScene(GlassRead read, _Frame frame, CornerRead corner) {
    final inPlace = corner.inPlace.filter;
    final filter = _readFilter(read, frame, corner);
    final toCanvas = _screenToCanvas(frame);
    final under = _shadowsOfOthers(read, frame);
    final copyLayer = read.layout.layerRect;
    final clip = _clipIn(read, copyLayer);
    final key = [
      filter,
      inPlace,
      toCanvas,
      copyLayer,
      if (clip != null) ...[
        for (final member in read.members) member.ask.drawn,
      ],
      for (final (picture, offset) in under) ...[picture, offset],
    ];
    final rig = owner._rigFill;
    final readLayer = rig.readLayer;
    final held = _shownKey;
    final changed =
        read.changed ||
        readLayer.parent == null ||
        held is! List<Object?> ||
        !listEquals(held, key);
    _shownCorner = corner;
    _shownFilter = filter;
    _shownClip = clip;
    _shownToCanvas = toCanvas;
    _shownUnder = under;
    _shownKey = key;
    // Shadows added beside the engine layer are not in what it retains.
    readLayer.show(_addRead, changed: changed || under.isNotEmpty);
    rig.show(
      readLayer,
      under: owner._shadowsUnder,
    );
  }

  ui.EngineLayer? _addRead(ui.SceneBuilder builder) {
    for (final (picture, offset) in _shownUnder) {
      builder.addPicture(offset, picture);
    }
    return _shownCorner.addToScene(
      builder,
      _shownFilter,
      _shownToCanvas,
      owner._rigFill.readLayer.retained,
      clip: _shownClip,
    );
  }

  // [body] over the shadows the glass of others casts [under] it.
  static ui.Picture _overShadows(
    List<(ui.Picture, Offset)> under,
    ui.Picture body,
  ) {
    if (under.isEmpty) return body;
    if (!kReleaseMode) GlassWork.pictures++;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final (shadow, offset) in under) {
      canvas
        ..save()
        ..translate(offset.dx, offset.dy)
        ..drawPicture(shadow)
        ..restore();
    }
    canvas.drawPicture(body);
    body.dispose();
    return recorder.endRecording();
  }

  void _showImage(
    GlassRead read,
    _Frame frame,
    ImagePixels pixels,
  ) {
    final ImagePixels(:copy, :finisher, :stillSince) = pixels;
    final glass = _glass;
    if (!kReleaseMode) owner._debugImageCopy = copy;
    final screen = copy.screenOf(read);
    final then = _asDrawn(frame, read, copy);
    final toCanvas = _screenToCanvas(then);
    final under = [
      for (final (picture, offset) in _shadowsOfOthers(read, frame))
        (picture, steadyOffset(offset)),
    ];
    final dpr = glass.devicePixelRatio;
    final quad = screen.rect(read.drawn);
    final bounds = MatrixUtils.transformRect(
      toCanvas,
      quad.scaled(dpr),
    ).inflate(1);
    final drawn = _imageDraw(read, then, copy);
    if (!kReleaseMode) {
      owner._debugImageRect = drawn.$2.shift(screen.pixels);
    }
    final key = (
      copy.image,
      copy.placement,
      copy.rect,
      drawn,
      toCanvas,
      Object.hashAll([
        for (final (picture, offset) in under) ...[picture, offset],
      ]),
    );
    final rig = owner._rigFill;
    final shaded = rig.imagePicture(
      key,
      bounds,
      work: {LiquidGlassPassKind.glass: passOver(drawn.$2.size)},
      () => _overShadows(under, recordImage(read, copy, toCanvas)),
    );
    final finished = rig.finished.of(
      finisher,
      key,
      stillSince: stillSince,
      device: copy.place.paintedOver(quad),
      bounds: bounds,
      draw: (canvas) => glass.shading.paintRect(canvas, drawn.$2, drawn.$1),
      show: (image) {
        final recorder = ui.PictureRecorder();
        image(Canvas(recorder)..transform(toCanvas.storage));
        return _overShadows(under, recorder.endRecording());
      },
    );
    rig.show(finished ?? shaded, under: owner._shadowsUnder);
  }

  /// Adds [read] to [out], inside a copy of what lies under glass over it.
  void addOutput(SceneOut out, CornerRead outer, GlassRead read) {
    if (owner._shadowsUnder?.picture case final shadow?) {
      out.picture(shadow);
    }
    if (read.source is ImageRead) {
      if (owner._rigFill.imageShown case final picture?) {
        out.picture(picture);
      }
      return;
    }
    final corner = outer.cornerOf(read);
    if (corner == null) return;
    final frame = owner._drawingFrame;
    if (frame == null) return;
    for (final (picture, offset) in _shadowsOfOthers(read, frame)) {
      out
        ..mark()
        ..at += offset
        ..picture(picture)
        ..leave();
    }
    final filter = _readFilter(read, frame, corner);
    out.settle();
    corner.addToScene(
      out.builder,
      filter,
      _screenToCanvas(frame),
      out.retained,
    );
  }

  /// Lets go of the shared atlas.
  void dispose() {
    _groupAtlas?.dispose();
    _groupAtlas = null;
  }
}

/// What the package and its tests read of a [RenderLiquidGlassLayer] the
/// composer draws.
@internal
extension PlannedGlassLayer on RenderLiquidGlassLayer {
  GlassPlanSite? get _site => switch (attachment) {
    final GlassPlanSite site => site,
    _ => null,
  };

  /// What the last plan has this glass do.
  SiteFate? get debugFate => _site?.fate;

  /// What the glass last drew over a copy of a read.
  GlassDraw? get debugReadDraw => _site?._painter._debugDraw;

  /// The image copy this glass reads in the last composited frame, if it
  /// reads one.
  ImageCopy? get debugImageCopy => _site?._debugImageCopy;

  /// The rect, in the screen's device pixels, the glass last painted over
  /// an image copy.
  Rect? get debugImageRect => _site?._debugImageRect;
}

// How far past glass that blurs by [sigma] at its edge what lies under it
// shows in it: the edge bends inward, so only its blur brings in what lies
// outside.
//
// NEAR: what lies farther shows by 7 levels of 255 at most, black beside glass
// over near white, in the outermost pixel of the glass and fading over the
// next few. At 40 points on its short side the glass blurs nothing and shows
// none of it. The floor is for blurs narrower than the cells of a copy.
double _blurSeenPast(double sigma) => 2.25 * max(sigma, 1.5);

// How far the refraction of glass drawn by [settings] reaches past
// [material].
double _shiftReach(GlassOptics settings, Rect material) {
  final amount = settings.drawnRefractionAmount;
  final halfMinor = min(material.width, material.height) / 2;
  final shift = min(
    amount,
    (settings.refractionFitsShape
            ? GlassShift.fittedShift
            : GlassShift.clearShift) *
        halfMinor,
  );
  final displacement =
      shift *
      (1 + settings.lens.dispersion.abs() * GlassShift.dispersionSpread);
  final backdropScale = 1 - settings.lens.drawnShrink;
  final revealed =
      (1 / backdropScale - 1) * max(material.width, material.height) / 2;
  return displacement +
      revealed +
      settings.lens.drawnPull +
      settings.lens.drawnAberration;
}
