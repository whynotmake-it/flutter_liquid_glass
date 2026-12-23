import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_cause.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/scenery.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';

/// Where a read's backdrop comes from.
sealed class ReadSource {
  const ReadSource();
}

/// The copy's layers added again inside the read's filter: one pass.
final class SceneRead extends ReadSource {
  /// Creates the source, which buys its image after [wait] frames held
  /// still, where it may buy one.
  const SceneRead({this.wait});

  /// The frames it holds still before it buys its image, or null where it
  /// may not buy one.
  final int? wait;
}

/// An image: none in the frame's scene. A new one costs its own submit.
final class ImageRead extends ReadSource {
  /// Creates the source.
  const ImageRead({required this.held});

  /// Whether the image of an earlier frame still holds.
  final bool held;
}

/// A backdrop filter: the frame goes offscreen, and splits once per read.
final class BackdropRead extends ReadSource {
  /// Creates the source, read for [cause], in backdrop [group] where it
  /// shares one.
  const BackdropRead({required this.cause, this.group});

  /// Why the read takes the backdrop.
  final LiquidGlassBackdropCause cause;

  /// The group of backdrop reads that share one copy of the backdrop, taken
  /// at the first of them, or null for a read on its own.
  final int? group;
}

/// One backdrop and all the glass drawn from it.
final class GlassRead {
  /// Opens a read at [lead].
  GlassRead(this.lead)
    : footprint = lead.ask.reads,
      drawn = lead.ask.drawn,
      askedShare = lead.ask.look.need.share,
      shapes = lead.ask.look.shapes,
      glows = lead.ask.glows {
    members.add(lead);
  }

  /// The shapes in its members' shared atlas.
  int shapes;

  /// The glowing shapes its members' shaders light.
  int glows;

  /// The first member in paint order; the filter draws at its place.
  final SiteFacts lead;

  /// The order its copy replays up to: nothing from there to its [lead]
  /// reaches what it reads ([SiteFacts.copyFloor]).
  int get stop => lead.copyFloor + 1;

  /// Everything drawn from this read, in paint order.
  final List<SiteFacts> members = [];

  /// The sites drawn from this read, its band left out, in paint order.
  Iterable<SiteFacts> get glassMembers =>
      lead.isBand ? members.skip(1) : members;

  /// The glass that draws the band leading this read, in the band's place.
  SiteFacts? get bandPainter =>
      lead.isBand && members.length > 1 ? members[1] : null;

  /// What it is read for, part by part ([SiteAsk.partReads]).
  List<Rect> get partReads => [
    for (final site in members) ...site.ask.partReads,
  ];

  /// Whether anything drawn from it reads in [rect].
  bool readsIn(Rect rect) => members.any((site) => site.ask.readsIn(rect));

  /// Whether its [footprint] may hold what nothing drawn from it reads:
  /// between two of its [partReads].
  bool get hasGaps => members.length > 1 || lead.ask.parts.length > 1;

  /// Whether its copy leaves out what lies in [rect]: it lies in the
  /// [footprint] and in none of its [partReads]. Drawn, it would show in no
  /// glass but tint all of it, whose fill averages the whole copy.
  bool leavesOut(Rect rect) =>
      hasGaps && meets(footprint, rect) && !readsIn(rect);

  /// Where on the screen its glass reads the fill of its copy: what its
  /// glass members read, refracted reads included.
  Rect get fillReads => _readsOf(glassMembers);

  /// Where on the screen the fill of the scroll edge leading it is read:
  /// where the band draws, and where its glass reads, which draws the band
  /// under it or fills from the band's fill.
  Rect get bandFillReads {
    final glass = fillReads;
    if (!lead.isBand) return glass;
    final band = lead.ask.drawn;
    return glass.isEmpty ? band : band.expandToInclude(glass);
  }

  static Rect _readsOf(Iterable<SiteFacts> sites) {
    Rect? union;
    for (final site in sites) {
      final reads = site.ask.reads;
      union = union?.expandToInclude(reads) ?? reads;
    }
    return union ?? Rect.zero;
  }

  /// What this read holds of what lies under it.
  Rect footprint;

  /// What its filter draws over.
  Rect drawn;

  /// The most device pixels along each side one pixel of its copy can stand
  /// for, for every member.
  int askedShare;

  /// Where the backdrop comes from.
  ReadSource source = const SceneRead();

  /// What its read is left: the least any glass drawn from it is
  /// ([ShownFate.limit]).
  ReadLimit limit = ReadLimit.none;

  /// The members over a texture, whose [ShownFate.limit] is
  /// [ReadLimit.sceneOnly].
  final List<SiteFacts> overTexture = [];

  /// Whether some of its glass lies over a texture and some does not: what
  /// does not parts from it once it stands.
  bool get partsFromTexture =>
      !lead.isBand &&
      overTexture.isNotEmpty &&
      overTexture.length < members.length;

  /// Earlier reads whose glass lies in [footprint]: each is drawn again inside
  /// this read, so nesting doubles a read's passes.
  final List<GlassRead> nested = [];

  /// Whether its copy holds a filter that counts the screen's pixels
  /// ([SiteAsk.countsScreen]), however deep, so the copy lies at them. Any
  /// other glass or filter it holds draws a fragment for each of the copy's
  /// own pixels.
  ///
  /// NEAR, judged by eye on the iPhone 16 Pro over the gallery's controls and
  /// cards under the tab bar: the held glass's bevel squeezes what it refracts
  /// past what one fragment per copy pixel resolves, and the copy's blur
  /// hides it. Against the glass nested at the screen's pixels under
  /// Impeller's blur (host, dpr 2 and 3, clear glass nested): 5 to 13 levels
  /// off under a blur of 12 and 20 logical pixels, 40 to 51 under 6; drawn at
  /// the screen's pixels and as a picture, 4 to 35. It saves 12 % of the
  /// fragment work of a scroll with glass under the tab bar on the Pixel 6a.
  /// Glass that blurs its own copy is drawn at its own grid and halved into
  /// the coarser one (`CornerPlace.nestedIn`).
  bool holdsScreenPixels = false;

  /// How deep it nests reads: zero over pictures alone, else one more than
  /// the deepest read it nests.
  int nesting = 0;

  /// The ground its glass lies on, which hides all that lies below it: its
  /// copy starts there. Null where it lies on none, or on none it can tell.
  PlanGround? ground;

  /// How many reads of the frame before it [ground] hides, whose glass its
  /// copy leaves out: the lowest ones, so the count tells which.
  int hiddenBelow = 0;

  /// Where what an image of it may hold ends, in logical pixels: at the
  /// screen's edge, or, for glass that moves onto the screen or off it, at
  /// its [ground]'s, past which the glass shows something else.
  Rect edge = Rect.zero;

  /// The frost of the band its copy leaves out ([ReadLayout.frostLeftOut]).
  double frostLeftOut = 0;

  /// How far, in whole device pixels, all it shows moved since the last
  /// frame: zero where it stands as it was, null where it shows something
  /// else.
  Offset? movedBy = Offset.zero;

  /// Where its copy's pixels lie, for a read that takes a copy (not a
  /// [BackdropRead]).
  late ReadLayout layout;

  /// Where its filter takes the geometry of the glass it draws from.
  GeometryKind geometryKind = const OwnAtlas();

  /// What the glass of [glassMembers] is, in paint order.
  List<ShapeCensus> get glass => [
    for (final member in glassMembers)
      if (member.ask.look.glass case final glass?) glass.census,
  ];

  /// The least blur the shader of the glass it leads draws over all of the
  /// copy it shows, in logical pixels: 0 under a band.
  double get leadShaderBlur => lead.isBand ? 0 : lead.ask.look.need.leastBlur;

  /// Whether what it holds differs from the last frame, or lies elsewhere in
  /// the frame's scene.
  bool changed = false;

  /// The read whose image it draws from, an [ImageRead] over the same layers
  /// whose image holds this one's too, or null where it reads its own.
  GlassRead? imageOf;

  /// Whether the glass drawn from it cuts its filter's quad to itself
  /// ([PlanPolicy.clipDeadRatio]).
  bool clipsToGlass = false;

  /// Whether every glass drawn from it blurs what it shows by [flatBlur]
  /// or more, so its copy leaves out what that blur hides: a blur of what
  /// lies under it.
  bool get flat => members.every((site) => site.ask.look.blurSigma >= flatBlur);

  /// The least blur, a sigma in logical pixels, that hides what a flat copy
  /// leaves out: under [minBlurSigma], so all glass that blurs reads a flat
  /// copy. Clear glass shows what lies under it, and reads it whole.
  static const double flatBlur = 2;

  /// The passes its copy takes for what lies under it on the screen
  /// (`PlanScenery.passesUnder`).
  int passesUnder = 0;

  /// The passes of the frame this read issues: none for an
  /// image, else [scenePasses].
  int get passes => source is ImageRead ? 0 : scenePasses;

  /// Its copy as the frame lays it out, which an image of it holds alike, or
  /// null for a read that only ever reads an image.
  CornerPlace? get inFrame => _inFrameAt(layout);

  CornerPlace? _inFrameAt(ReadLayout layout) =>
      lead.ask.look.imageOnly ? null : CornerPlace.inFrame(layout);

  /// What its copy laid out at [layout] in the frame holds of the screen, in
  /// device pixels, or null for a read that only ever reads an image.
  Rect? heldAt(ReadLayout layout) => _inFrameAt(layout)?.held;

  /// Whether it reads an image in every frame it can: its lead reads no
  /// scene, or its copy in the frame has no room for its fill
  /// ([CornerPlace.losesFill]).
  bool get readsNoScene => lead.readsNoScene || (inFrame?.losesFill ?? false);

  /// Whether an image of it blurs its copy where it lies
  /// ([ReadLayout.imageBlursInPlace]), as its copy in the frame does.
  bool get imageBlursInPlace => blursInPlaceAt(layout);

  /// [imageBlursInPlace] for an image laid out at [layout].
  bool blursInPlaceAt(ReadLayout layout) => switch (_inFrameAt(layout)) {
    final place? => place.blursInPlace && !place.losesFill,
    null => false,
  };

  /// The passes it issues drawn in the scene: its filter's layer, the layers
  /// its copy passes through where it lies ([CornerPlace.passes]), what its
  /// copy draws apart of the screen, and all of that again for each read it
  /// holds that is no image, where its copy holds some of it.
  int get scenePasses => source is BackdropRead
      ? 1
      : _drawnIn(CornerPlace.inFrame(layout), (place) => place.passes);

  /// The [scenePasses] an image of the read spares as the image rent weighs
  /// them ([CornerPlace.sparedPasses]).
  int get sparedPasses => source is BackdropRead
      ? 1
      : _drawnIn(CornerPlace.inFrame(layout), (place) => place.sparedPasses);

  int _drawnIn(CornerPlace place, int Function(CornerPlace) passesOf) {
    var total = 1 + passesUnder + passesOf(place);
    for (final inner in nested) {
      if (inner.source is ImageRead) continue;
      if (CornerPlace.nestedIn(inner.layout, place) case final held?) {
        total += inner._drawnIn(held, passesOf);
      }
    }
    return total;
  }
}

/// What a site does this frame.
sealed class SiteFate {
  const SiteFate();
}

/// Idle, or on no pixel of the screen inside its clips.
final class HiddenFate extends SiteFate {
  /// Creates the fate.
  const HiddenFate();
}

/// A site that draws: in a read it leads or follows.
sealed class ShownFate extends SiteFate {
  const ShownFate(this.read, {required this.under, required this.limit});

  /// The read it draws in.
  final GlassRead read;

  /// What the layers under the site left its read.
  final ReadLimit under;

  /// What is left of [under] on the site's place on the screen, whether
  /// glass reads copies, and the glass it sees.
  final ReadLimit limit;
}

/// Draws [read]'s filter at its own place.
final class LeadFate extends ShownFate {
  /// Creates the fate.
  const LeadFate(super.read, {required super.under, required super.limit});
}

/// Another site's filter draws this glass.
final class FollowFate extends ShownFate {
  /// Creates the fate.
  const FollowFate(super.read, {required super.under, required super.limit});
}

/// One frame's plan. Every route the frame takes is a value in here.
final class GlassPlan {
  /// Creates a plan.
  GlassPlan(
    this.reads,
    this.fates, {
    required this.basis,
    required this.issuedPasses,
    required this.dueAt,
    required this.notes,
  });

  /// The frame's reads in paint order.
  final List<GlassRead> reads;

  /// Parallel to the sites of the frame the plan was compiled for.
  final List<SiteFate> fates;

  /// What the plan was compiled under.
  final PlanBasis basis;

  /// Targets the frame issues, nested replays counted.
  final int issuedPasses;

  /// The first frame a read that holds still can buy its image, if none
  /// changes before it.
  final int dueAt;

  /// Why the frame is what it is; empty unless asked for.
  final List<String> notes;

  /// Whether frames that change nothing would draw its glass from less:
  /// within [PlanPolicy.stepFrames] of them a read holds still long enough
  /// for its image, or glass that stands parts from glass over a texture.
  bool get settles => reads.any(
    (read) => switch (read.source) {
      _ when read.partsFromTexture => true,
      SceneRead(:final wait?) => wait <= PlanPolicy.stepFrames,
      _ => false,
    },
  );
}
