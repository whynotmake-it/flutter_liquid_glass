import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/glass_press_motion.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassFrame;
export 'package:apple_liquid_glass/motion/animation.dart'
    show MatchPolicy, MotionTraits, RectAnimation, RectVelocity, Spring;
export 'package:liquid_glass_renderer/painting.dart'
    show
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape;

/// How a glass island comes and goes when no island hands it its
/// identity.
///
/// SwiftUI: `GlassEffectTransition`.
enum GlassIslandTransition() {
  /// Grows out of the nearest island within its container's spacing, from
  /// a fifth of its size at that island's center as it stood before the
  /// change, an island leaving in the same change included, and shrinks
  /// back into one as it leaves, as iOS morphs glass by its id; an island
  /// with no id or no neighbour that near materializes instead.
  matched,

  /// Fades in with its glass and content while it settles from up to 16
  /// points larger on each axis and sharpens from a blur, apart from its
  /// neighbours until it is fully there, and fades out growing and
  /// blurring as it leaves.
  materialize,

  /// Appears and leaves at once.
  identity,
}

/// How iOS 27 glass looks as it comes and goes: grown out of a neighbour or
/// materialized from nothing.
@immutable
final class const GlassIslandAppearance({
  /// The part of the smaller of its size and a neighbour's, on each axis,
  /// that an island grows out of the neighbour from, and shrinks into one
  /// to; at 1 the island slides at its own size. iOS 27's is 0.2 (islands
  /// passport, per-change resolution, start rect; measured on the iOS 27.2
  /// simulator).
  final double partnerScale = 0.2,

  /// How much larger a materializing body starts on each axis, as a part
  /// of its extent, at most [reach] points. iOS 27's is 0.2 (islands
  /// passport, materialize; measured on the iOS 27.2 simulator).
  final double growth = 0.2,

  /// The most a materializing body starts larger on each axis, in points.
  /// iOS 27's is 16 (islands passport, materialize; measured on the iOS
  /// 27.2 simulator).
  final double reach = 16,

  /// Whether glass growing out of a neighbour, or shrinking into one, fades
  /// with it.
  final bool fadesMatches = true,

  /// The blur over a materializing body and its content as it starts, in
  /// points, falling to none as it comes fully in (islands passport,
  /// materialize: gaussian blur 10 (1 - p) over glass and content, iOS 27.2
  /// simulator). The radius stands as a sigma, as Core Animation's blur
  /// radius acts as a standard deviation (menu-button passport, fusion:
  /// the best fit 1.0 times).
  final double blur = 10,
}) {
  /// Creates an appearance.
  this;

  /// iOS 27's.
  static const standard = GlassIslandAppearance();

  /// iOS 27's under Reduce Motion: an island slides at full size and
  /// opaque from its neighbour and materializes by its opacity alone, with
  /// no scale and no blur (islands passport, materialize, Reduce Motion;
  /// measured on the iOS 27.2 simulator). That the sliding island stays
  /// opaque is not recorded.
  static const reduced = GlassIslandAppearance(
    partnerScale: 1,
    growth: 0,
    reach: 0,
    fadesMatches: false,
    blur: 0,
  );

  /// The appearance under [traits]: [reduced] under Reduce Motion, which
  /// Prefer Cross-Fade Transitions requires.
  GlassIslandAppearance under(MotionTraits traits) =>
      traits.reduceMotion ? reduced : this;

  /// Where an island laid out at [rest] grows out of the neighbour at
  /// [partner] from: [partnerScale] of the smaller of the two sizes on each
  /// axis, about the center of a rect that size inside the neighbour at its
  /// corner facing the island, its far edge on an axis where the two stand
  /// level, so a neighbour of the island's size starts it at its center
  /// (islands passport, start rect, iOS 27.2 simulator: 60 x 40 to the right
  /// of a 140 x 120 neighbour at [10, 377] starts at 12 x 8 about
  /// (120, 477); above one at [131, 467] about (241, 487)). An island inside
  /// the neighbour, as one that leaves a union or joins one is, grows out of
  /// its own center (islands passport, split and merge: an 80 x 50 island
  /// split off a 170 x 50 union starts at 16 x 10 about its own center).
  Rect grownFrom(Rect rest, Rect partner) {
    final width = math.min(rest.width, partner.width);
    final height = math.min(rest.height, partner.height);
    double facing(double at, double start, double end, double extent) =>
        at < (start + end) / 2 ? start + extent / 2 : end - extent / 2;
    const slack = 1e-6;
    final inside =
        rest.left >= partner.left - slack &&
        rest.top >= partner.top - slack &&
        rest.right <= partner.right + slack &&
        rest.bottom <= partner.bottom + slack;
    final center = inside
        ? rest.center
        : Offset(
            facing(rest.center.dx, partner.left, partner.right, width),
            facing(rest.center.dy, partner.top, partner.bottom, height),
          );
    return partnerScale >= 1
        ? Rect.fromCenter(
            center: center,
            width: rest.width,
            height: rest.height,
          )
        : Rect.fromCenter(
            center: center,
            width: width * partnerScale,
            height: height * partnerScale,
          );
  }

  /// The scale a materializing body of [extent] points draws at, at
  /// [presence]: 1 + min(growth x extent, reach) / extent at 0, falling to
  /// 1 at 1.
  double materializeScale(double extent, double presence) {
    if (extent <= 0) return 1;
    final grown = math.min(growth * extent, reach);
    return 1 + (1 - presence.clamp(0.0, 1.0)) * grown / extent;
  }

  /// The blur over a materializing body at [presence]: [blur] at 0,
  /// falling to none at 1.
  double materializeBlur(double presence) =>
      blur * (1 - presence.clamp(0.0, 1.0));

  /// This appearance for content of the size [box] that comes and goes in
  /// glass that stays: it fades, under Reduce Motion too, and scales from
  /// [partnerScale] where it is as wide as it is tall, as a bar's item does.
  ///
  /// NEAR: a bar scales each of its items about its own center (bars passport,
  /// item transitions), and longer content, which is one piece here, shrinks
  /// by as many points as an item of its height, not into its center.
  GlassIslandAppearance ofContent(Size box) => GlassIslandAppearance(
    partnerScale: box.longestSide <= 0
        ? partnerScale
        : 1 - (1 - partnerScale) * box.shortestSide / box.longestSide,
    growth: growth,
    reach: reach,
    blur: blur,
  );

  // The content of a body laid out at [box] that grows out of a neighbour,
  // or shrinks into one, at [presence]: from [partnerScale] of its size
  // about the body's center, which carries it from the neighbour, blurred
  // by [blur], in place once the body is fully there.
  static GlassFrame _matchedContent(
    GlassIslandAppearance appearance,
    Size box,
    double presence, {
    required LiquidShape shape,
  }) {
    if (presence >= 1) return GlassFrame(shape: shape);
    final rest = Offset.zero & box;
    return GlassMemberContentMotion.contentFrame(
      rest,
      appearance.grownFrom(rest, rest),
      presence,
      shape: shape,
      blur: appearance.blur,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassIslandAppearance &&
      other.partnerScale == partnerScale &&
      other.growth == growth &&
      other.reach == reach &&
      other.fadesMatches == fadesMatches &&
      other.blur == blur;

  @override
  int get hashCode =>
      Object.hash(partnerScale, growth, reach, fadesMatches, blur);

  @override
  String toString() =>
      'GlassIslandAppearance(partnerScale: $partnerScale, growth: $growth, '
      'reach: $reach, fadesMatches: $fadesMatches, blur: $blur)';
}

/// The springs of iOS 27's glass container law, one per host variant.
@internal
abstract final class GlassContainerTuning() {
  /// The default container's, which app islands take: response 0.5,
  /// damping 0.7; critically damped at the same response under Reduce
  /// Motion (islands passport, timing; measured on the iOS 27.2 simulator).
  static const standard = Spring.response(
    0.5,
    dampingRatio: 0.7,
    reduced: Spring.response(0.5),
  );

  /// The toolbar variant's, which glass bars run: response 0.416, damping
  /// 0.75; critically damped at the same response under Reduce Motion
  /// (islands passport, timing; measured on the iOS 27.2 simulator).
  static const toolbar = Spring.response(
    0.416,
    dampingRatio: 0.75,
    reduced: Spring.response(0.416),
  );

  /// The search variant's, which the search field runs: response 0.25,
  /// damping 0.9; critically damped at the same response under Reduce
  /// Motion (islands passport, timing; measured on the iOS 27.2 simulator).
  static const search = Spring.response(
    0.25,
    dampingRatio: 0.9,
    reduced: Spring.response(0.25),
  );
}

/// The animation a glass container runs as its islands come, go and
/// change: the default container an app takes, the variants iOS 27 runs for
/// glass bars and the search field, or an app's own.
///
/// UIKit: the toolbar and search variants its bars' and search field's
/// glass containers run. SwiftUI: the default animation of a
/// `GlassEffectContainer` ([standard]).
///
/// A variant sets the spring the islands move on, how long an island growing
/// out of a partner holds its appearance ([stagger]), how the partner swells
/// and is pushed ([partner]), and how islands grow, materialize and fade
/// ([appearance]) (islands passport, one API and timing; measured on the iOS
/// 27.2 simulator).
///
/// ```dart
/// GlassContainer(
///   variant: GlassContainerVariant.toolbar,
///   spacing: 12,
///   child: Row(children: items),
/// )
/// ```
///
/// See also:
///
///  * `GlassContainer.variant`, the variant a container runs by default.
///  * `GlassContainerChange.variant`, the variant one change asks for.
@immutable
final class const GlassContainerVariant({
  /// The spring the islands move on. The named variants' are critically
  /// damped at the same response under Reduce Motion ([Spring.reduced]),
  /// as UIKit's are.
  required final Spring spring,

  /// The shortest hold of an island growing out of a partner, in seconds
  /// ([stagger]).
  final double minHold = 0.1,

  /// The most the island's offset from its partner adds to the hold, in
  /// seconds ([stagger]).
  final double maxHold = 0.2,

  /// The hold the island's offset adds for each container diagonal it
  /// spans, in seconds ([stagger]).
  final double holdFactor = 0.4,

  /// How the partner of an island that grows out of it or shrinks into it
  /// swells and is pushed.
  final GlassPartnerMotionStyle partner = GlassPartnerMotionStyle.standard,

  /// How islands grow out of a partner, materialize and fade.
  final GlassIslandAppearance appearance = GlassIslandAppearance.standard,

  /// A name for the variant in debug output.
  final String? debugLabel,
}) {
  /// Creates a variant of the container law.
  this : assert(minHold >= 0 && maxHold >= 0 && holdFactor >= 0, 'Holds wait.');

  /// The default container's, which app islands take: response 0.5,
  /// damping 0.7, a hold of 0.1 + min(0.2, 0.4 r), r the island's offset
  /// from its partner over the container's diagonal.
  static const standard = GlassContainerVariant(
    spring: GlassContainerTuning.standard,
    debugLabel: 'standard',
  );

  /// The toolbar's, which glass bars and their items run: response 0.416,
  /// damping 0.75, a hold of 0.083 + min(0.166, 0.33 r) (islands passport,
  /// timing; measured on the iOS 27.2 simulator), and a quicker swell and
  /// push of the partner ([GlassPartnerMotionStyle.toolbar]).
  static const toolbar = GlassContainerVariant(
    spring: GlassContainerTuning.toolbar,
    minHold: 0.083,
    maxHold: 0.166,
    holdFactor: 0.33,
    partner: GlassPartnerMotionStyle.toolbar,
    debugLabel: 'toolbar',
  );

  /// The search field's: response 0.25, damping 0.9 (islands passport,
  /// timing; measured on the iOS 27.2 simulator), a swell of at most 10
  /// points ([GlassPartnerMotionStyle.search]), and the default's hold,
  /// whose source for the search variant is not recorded (NEAR).
  static const search = GlassContainerVariant(
    spring: GlassContainerTuning.search,
    partner: GlassPartnerMotionStyle.search,
    debugLabel: 'search',
  );

  /// How an island's identity flies to its new place under this variant:
  /// on [spring].
  MatchPolicy get matchPolicy =>
      MatchPolicy(animation: RectAnimation.all(spring));

  /// How long an island growing out of a partner under this variant's
  /// animation holds its appearance, in seconds, for its [offset] from the
  /// partner ([GlassIslandLaw.matchOffset]) in a [container] of that size:
  /// [minHold] + min([maxHold], [holdFactor] r), r = |offset| / |container|
  /// (islands passport, timing; iOS 27.2 simulator: 0.185 s at an offset
  /// of 110 points, 0.267 s at (200, 300) on a 402 x 874 screen, the
  /// formula's 0.146 / 0.249 and a frame or two of the timer).
  double stagger(Offset offset, Size container) {
    final extent = math.sqrt(
      container.width * container.width + container.height * container.height,
    );
    final r = extent <= 0 ? 0.0 : offset.distance / extent;
    return minHold + math.min(maxHold, holdFactor * r);
  }

  @override
  bool operator ==(Object other) =>
      other is GlassContainerVariant &&
      other.spring == spring &&
      other.minHold == minHold &&
      other.maxHold == maxHold &&
      other.holdFactor == holdFactor &&
      other.partner == partner &&
      other.appearance == appearance;

  @override
  int get hashCode => Object.hash(
    spring,
    minHold,
    maxHold,
    holdFactor,
    partner,
    appearance,
  );

  @override
  String toString() => debugLabel != null
      ? 'GlassContainerVariant.$debugLabel'
      : 'GlassContainerVariant(spring: $spring, minHold: $minHold, '
            'maxHold: $maxHold, holdFactor: $holdFactor)';
}

/// How a body growing out of a neighbour stands and moves when it turns to
/// leave, or a body shrinking into one when its island comes back: the
/// turn picks it up from there with its velocity (islands passport,
/// interruption, iOS 27.2 simulator: a match turned after its hold keeps
/// the velocity of its center and its opacity).
@immutable
final class const GlassIslandMomentum({
  /// How present the body is, 0 gone to 1 fully there.
  required final double presence,

  /// How fast [presence] changes, per second.
  final double presenceVelocity = 0,

  /// How fast the body's rect moves, in points per second.
  final RectVelocity velocity = RectVelocity.zero,
}) {
  /// Creates a momentum.
  this;

  /// This momentum of a body in a container that shows with [opacity].
  GlassIslandMomentum under(double opacity) => opacity >= 1
      ? this
      : GlassIslandMomentum(
          presence: presence * opacity,
          presenceVelocity: presenceVelocity * opacity,
          velocity: velocity,
        );

  @override
  bool operator ==(Object other) =>
      other is GlassIslandMomentum &&
      other.presence == presence &&
      other.presenceVelocity == presenceVelocity &&
      other.velocity == velocity;

  @override
  int get hashCode => Object.hash(presence, presenceVelocity, velocity);

  @override
  String toString() =>
      'GlassIslandMomentum(presence: $presence, '
      'presenceVelocity: $presenceVelocity, velocity: $velocity)';
}

/// What an island does as it comes in or leaves, as [GlassIslandLaw]
/// decides it.
sealed class const GlassIslandPlan();

/// The island's identity lives on in another island of the container,
/// which it moves to: nothing leaves.
final class const GlassIslandStays() extends GlassIslandPlan {
  /// Creates the plan.
  this;
}

/// The island appears or leaves at once.
final class const GlassIslandCut() extends GlassIslandPlan {
  /// Creates the plan.
  this;
}

/// The island materializes in, or out, where it is.
final class const GlassIslandMaterializes() extends GlassIslandPlan {
  /// Creates the plan.
  this;
}

/// The island grows out of a neighbour, or shrinks into one.
final class const GlassIslandMatches(
  /// Where the body starts as it comes in, or ends as it leaves.
  final Rect partnerEnd, {

  /// The neighbour, as the law read it, or null where the plan names none.
  final Rect? partner,

  /// How long an island coming in holds its appearance (its opacity and
  /// its tint) while its shape already moves, in seconds.
  final double delay = 0,
}) extends GlassIslandPlan {
  /// Creates the plan with the rect at the neighbour's end.
  this;
}

/// How iOS 27 decides, for each island on its own, what it does as it
/// comes in or leaves when no island hands it its identity.
///
/// In order: an island leaving whose identity another island of the
/// container holds stays in it, unless Prefer Cross-Fade Transitions
/// refused that match; a change without animation, or an island whose
/// transition is [GlassIslandTransition.identity], cuts; an island with no
/// id, or one that asks to materialize, materializes; under Prefer
/// Cross-Fade Transitions a match is refused and the island materializes;
/// otherwise it matches the nearest island whose edge is within the
/// container's spacing (the gap included, never for a spacing of 0) and
/// that is not a third or less of its area, reached directly or through
/// islands that come in or leave with it, and materializes when none is.
abstract final class GlassIslandLaw() {
  /// How many times its area an island must be to pass over a neighbour
  /// as its partner: a 180 x 120 island ignores a 60 x 40 one (islands
  /// passport, partner rule; a big partner for a small island is fine).
  static const double partnerAreaRatio = 3;

  /// What an island laid out at [rest] does as it comes in, beside
  /// [others] in its container: the other islands where they stood before
  /// the change and the islands that left in it, as iOS reads a partner
  /// (islands passport: a partner as it was before the transaction; a
  /// removed and an inserted island with different ids cross-morph). The
  /// islands that come in with it, where they come to rest ([joining]),
  /// are never its partner, but it reaches one through them ([partnerOf]).
  ///
  /// An island that grows out of a partner starts as [variant]'s
  /// appearance has it. Where the change runs the container's own animation
  /// ([staggers]), it holds its appearance for as long as [variant] has it
  /// for its offset from the partner ([matchOffset]) in a [container] of
  /// that size, unless the partner left in the same change (one of
  /// [changing]) or Reduce Motion is on.
  static GlassIslandPlan insertion(
    Rect rest, {
    required GlassIslandTransition transition,
    required bool hasId,
    required Iterable<Rect> others,
    required double spacing,
    required bool animates,
    required MotionTraits traits,
    Iterable<Rect> joining = const [],
    Iterable<Rect> changing = const [],
    bool staggers = false,
    Size container = Size.zero,
    GlassContainerVariant variant = GlassContainerVariant.standard,
  }) {
    final plan = _plan(
      rest,
      transition: transition,
      hasId: hasId,
      others: others,
      bridges: joining,
      spacing: spacing,
      animates: animates,
      traits: traits,
      appearance: variant.appearance,
    );
    if (plan is! GlassIslandMatches ||
        !staggers ||
        traits.reduceMotion ||
        changing.contains(plan.partner)) {
      return plan;
    }
    return GlassIslandMatches(
      plan.partnerEnd,
      partner: plan.partner,
      delay: variant.stagger(matchOffset(rest, plan.partner!), container),
    );
  }

  /// What an island last presented at [presented] does as it leaves,
  /// beside [others] in its container, the islands there after the change;
  /// [reused] when another island of the container holds its identity now.
  /// The islands that leave with it, where they were last presented
  /// ([leaving]), are never its partner, but it reaches one through them
  /// ([partnerOf]). One that shrinks into a partner ends as [variant]'s
  /// appearance has it.
  static GlassIslandPlan removal(
    Rect presented, {
    required GlassIslandTransition transition,
    required bool hasId,
    required Iterable<Rect> others,
    required double spacing,
    required bool animates,
    required MotionTraits traits,
    Iterable<Rect> leaving = const [],
    bool reused = false,
    GlassContainerVariant variant = GlassContainerVariant.standard,
  }) => reused && !traits.prefersCrossFade
      ? const GlassIslandStays()
      : _plan(
          presented,
          transition: transition,
          hasId: hasId,
          others: others,
          bridges: leaving,
          spacing: spacing,
          animates: animates,
          traits: traits,
          appearance: variant.appearance,
        );

  static GlassIslandPlan _plan(
    Rect rect, {
    required GlassIslandTransition transition,
    required bool hasId,
    required Iterable<Rect> others,
    required Iterable<Rect> bridges,
    required double spacing,
    required bool animates,
    required MotionTraits traits,
    required GlassIslandAppearance appearance,
  }) {
    if (!animates || transition == GlassIslandTransition.identity) {
      return const GlassIslandCut();
    }
    if (!hasId ||
        transition == GlassIslandTransition.materialize ||
        traits.prefersCrossFade) {
      return const GlassIslandMaterializes();
    }
    final partner = partnerOf(
      rect,
      others,
      spacing: spacing,
      bridges: bridges,
    );
    if (partner == null) return const GlassIslandMaterializes();
    return GlassIslandMatches(
      appearance.under(traits).grownFrom(rect, partner),
      partner: partner,
    );
  }

  /// The island of [others] nearest [rect] whose edge is within [spacing]
  /// of its edge, or null for none: of two as near, the earlier in
  /// [others], as iOS takes the leading one. A spacing of 0 has none, and
  /// an island of [others] [partnerAreaRatio] times smaller than [rect] or
  /// less is passed over (islands passport, partner rule, iOS 27.2
  /// simulator: spacing 40 takes a gap of 39, not 41).
  ///
  /// With none near, [rect] reaches one through [bridges], the islands
  /// that come in or leave with it, each within [spacing] of the one before
  /// by the same rule: the nearest of [others] to the islands one step
  /// further out, step by step. A bridge is never the partner itself, and a
  /// partner serves every island that reaches it (islands passport, N to 1,
  /// iOS 27.2 simulator: B 30 points beside A and C 30 beyond B, 140 from
  /// A, come in together, and both grow out of A and shrink back into it).
  static Rect? partnerOf(
    Rect rect,
    Iterable<Rect> others, {
    required double spacing,
    Iterable<Rect> bridges = const [],
  }) {
    if (spacing <= 0) return null;
    final unreached = bridges.toList();
    var reached = [rect];
    while (reached.isNotEmpty) {
      Rect? best;
      var nearest = double.infinity;
      for (final from in reached) {
        for (final other in others) {
          final gap = _gapWithin(from, other, spacing);
          if (gap != null && gap < nearest - 1e-6) {
            nearest = gap;
            best = other;
          }
        }
      }
      if (best != null) return best;
      final next = [
        for (final bridge in unreached)
          if (reached.any((from) => _gapWithin(from, bridge, spacing) != null))
            bridge,
      ];
      unreached.removeWhere(next.contains);
      reached = next;
    }
    return null;
  }

  // The gap from [rect]'s edge to [other]'s where [other] may partner it:
  // within [spacing], and not [partnerAreaRatio] times smaller or less.
  static double? _gapWithin(Rect rect, Rect other, double spacing) {
    final otherArea = other.width * other.height;
    if (otherArea <= 0 ||
        rect.width * rect.height >= partnerAreaRatio * otherArea) {
      return null;
    }
    final dx = math.max(
      0,
      math.max(other.left - rect.right, rect.left - other.right),
    );
    final dy = math.max(
      0,
      math.max(other.top - rect.bottom, rect.top - other.bottom),
    );
    final gap = math.sqrt(dx * dx + dy * dy);
    return gap <= spacing + 1e-6 ? gap : null;
  }

  /// Which bodies of a container go on as which of the container that takes
  /// its slot: for each of [from] that does, the index of the one of [to] it
  /// turns into, where they stand and come to rest.
  ///
  /// The two with the nearest centers go together first, one to one, so the
  /// glass that stays keeps its place and the rest comes out of it or goes
  /// into it (bars passport, the birth and death law: a toolbar's group goes
  /// on as the one whose center lies nearest). Two bodies never trade sides:
  /// one that would have to pass another to reach its place stays unpaired.
  /// Only two [alike] go together. [given] holds pairs settled before, which
  /// count as the first.
  static Map<int, int> successors(
    List<Rect> from,
    List<Rect> to, {
    Map<int, int> given = const {},
    bool Function(int from, int to)? alike,
  }) {
    final pairs = {...given};
    final taken = pairs.values.toSet();
    final ways = [
      for (var i = 0; i < from.length; i++)
        for (var j = 0; j < to.length; j++)
          if (alike?.call(i, j) ?? true)
            (i, j, (to[j].center - from[i].center).distanceSquared),
    ];
    ways.sort((a, b) {
      final nearer = a.$3.compareTo(b.$3);
      if (nearer != 0) return nearer;
      return a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2);
    });
    bool trades(int i, int j) => pairs.entries.any((pair) {
      final before = from[i].center - from[pair.key].center;
      final after = to[j].center - to[pair.value].center;
      return before.dx * after.dx + before.dy * after.dy < 0;
    });
    for (final (i, j, _) in ways) {
      if (pairs.containsKey(i) || taken.contains(j) || trades(i, j)) continue;
      pairs[i] = j;
      taken.add(j);
    }
    return pairs;
  }

  /// The offset of an island at [rect] from its [partner] that its hold grows
  /// with under a [GlassContainerVariant]: from the partner's center to its own
  /// while the two lie apart, none once they overlap (islands passport, timing;
  /// measured in SwiftUI 27.2: an insert's geometry is the difference of the
  /// centers for disjoint rects and zero for overlapping ones).
  static Offset matchOffset(Rect rect, Rect partner) =>
      rect.overlaps(partner) ? Offset.zero : rect.center - partner.center;

  /// Where the one body of a union whose first island has [shape] is drawn
  /// over its islands' [bounds]: the bounds, in that shape with its corner
  /// curve, a capsule rounding by half the bounds' height; an oval as a
  /// circle of the bounds' shorter side about their center, which leaves
  /// the rest of the islands uncovered (islands passport, union, iOS 27.2
  /// simulator: a circle first over 170 x 50 draws a circle of 50).
  static Rect unionRect(LiquidShape shape, Rect bounds) => shape is LiquidOval
      ? Rect.fromCenter(
          center: bounds.center,
          width: bounds.shortestSide,
          height: bounds.shortestSide,
        )
      : bounds;

  /// The point of a [partner] its swell holds still, as a part of its size
  /// on each axis, for the islands at [centers] that grew out of it or
  /// shrank into it in one change: the edge away from a single island, so
  /// the partner swells toward it (0 where it lies on the far side of the
  /// partner's center, 1 on the near side, 0.5 level with it), and the
  /// center for two or more (islands passport, partner pulse and kick, iOS
  /// 27.2 simulator).
  static Offset pulseAnchor(Rect partner, List<Offset> centers) {
    if (centers.length != 1) return const Offset(0.5, 0.5);
    double away(double at, double center) => (at - center).abs() < 1e-6
        ? 0.5
        : at > center
        ? 0
        : 1;
    final at = centers.single;
    return Offset(
      away(at.dx, partner.center.dx),
      away(at.dy, partner.center.dy),
    );
  }

  /// How far a [partner] is pushed toward the islands at [centers] that
  /// grew out of it in one change: the mean of their offsets from its
  /// center over [factor], none for two on opposite sides alike (islands
  /// passport, partner pulse and kick, iOS 27.2 simulator: (110, 0) and
  /// (0, 80) push it by (55, 40) / 6).
  static Offset kickOf(Rect partner, List<Offset> centers, double factor) {
    if (centers.isEmpty) return Offset.zero;
    var sum = Offset.zero;
    for (final center in centers) {
      sum += center - partner.center;
    }
    return sum / (centers.length * factor);
  }
}

/// The glass of one island: where its body is drawn while its identity
/// flies or layout moves it, its presence while it comes in, the body it
/// leaves with while its presence owner keeps it built, and the press of a
/// touch on an interactive island.
final class GlassIslandMotion({
  required var LiquidShape _shape,
  super.clock,
}) extends Motion {
  /// Creates the motion of an island of [shape], fully present.
  this {
    own(_presence);
  }

  /// The outline of the glass.
  LiquidShape get shape => _shape;
  set shape(LiquidShape value) {
    if (value == _shape) return;
    _shape = value;
    changed();
  }

  /// The island's laid out size, which a materializing body grows from.
  Size size = Size.zero;

  // Where the identity's flight draws the body, or null at rest.
  Rect? _flown;

  // Until when a body growing out of a neighbour holds its appearance.
  double _holdUntil = double.negativeInfinity;

  // Where the body grows from as it splits off a union, or slides from as
  // layout moves its box.
  late final MotionRect _grown = own(MotionRect(Rect.zero));
  bool _growing = false;

  // The body it draws once it turned to leave, in place of its own.
  late final GlassIslandLeaveMotion _leaving = own(GlassIslandLeaveMotion());
  bool _left = false;

  Rect? get _placed {
    if (_flown != null || !_growing) return _flown;
    final t = now;
    if (_grown.settledAt(t)) return null;
    return _grown.valueAt(t);
  }

  // Owned as the motion is made: a read (a leave asking for its momentum as
  // the tree comes down) never adds a part.
  final MotionValue<double> _presence = MotionValue<double>(
    1,
    converter: MotionConverter.opacity,
  );

  // How a materializing body grows, or null for a body that only fades.
  GlassIslandAppearance? _materializing;

  // How the content on a body growing out of a neighbour grows with its
  // presence, or null for content that only fades with the body.
  GlassIslandAppearance? _matching;

  // Whether a materializing body draws apart, until it first comes fully
  // in: a spring that overshoots dips under full presence once more, and
  // the body stays fused through it.
  bool _apart = false;

  /// The press of a touch on the island, drawn on its body ([frame]) once
  /// a host feeds it touches.
  late final GlassPressMotion press = own(GlassPressMotion());

  late final GlassPartnerMotion _partner = own(GlassPartnerMotion());

  late final _BodyTint _tint = own(_BodyTint());
  late final _BodyShape _outline = own(_BodyShape());

  /// The outline the body draws while it turns from another island's into its
  /// own ([goOn]), or null once it is its own ([shape]).
  LiquidShape? get turningShape => _outline.turningAt(now);

  LiquidShape get _drawnShape => turningShape ?? _shape;

  /// The body as it draws now, pressed, or as it leaves once it turned to
  /// leave ([leave]).
  GlassFrame get frame =>
      _left ? _leaving.frame : press.pressing(_partner.reacting(_body));

  // The content of a member of a union as it joins or leaves the union.
  late final GlassMemberContentMotion _content = own(
    GlassMemberContentMotion(),
  );

  /// Where a member of a union draws its content, which has no body of its
  /// own: where layout's move has it, as it joins or leaves the union
  /// ([showContent], [leaveContent]), unseen once it left with nothing to
  /// draw.
  GlassFrame get contentFrame {
    if (_left && !_content.leaves) {
      return const GlassFrame(rect: Rect.zero, opacity: 0);
    }
    final placed = _placed;
    if (_content.isIdle) return GlassFrame(shape: _shape, rect: placed);
    return _content.frameIn(placed ?? Offset.zero & size, shape: _shape);
  }

  /// Shows the content of a member of a union at [t] from [from], in its
  /// box, as it joins the union: it grows from there into its box on
  /// [animation] after [delay] seconds, fading in when [fades] and sharpening
  /// from a blur of [blur] points (islands passport, timing: what a match
  /// holds is its appearance, opacity, blur 10 to 0 and content scale 0.2
  /// to 1). Content still leaving turns back from where it stands, its
  /// speed kept, with no delay, as does content that left in the glass of
  /// another container of the slot, which stands at [start].
  void showContent(
    double t, {
    required Rect from,
    required MotionAnimation animation,
    bool fades = true,
    double blur = 0,
    double delay = 0,
    GlassIslandMomentum? start,
  }) {
    _content.show(
      t,
      from: from,
      animation: animation,
      fades: fades,
      blur: blur,
      delay: delay,
      start: start,
    );
  }

  /// Takes the content of a member of a union away at [t] as the island
  /// leaves, its body drawn by the union: it shrinks from its box into [to]
  /// on [animation] after [delay] seconds, fading out when [fades] and blurring
  /// to [blur] points, while the island's presence owner keeps it built
  /// ([leaves]).
  void leaveContent(
    double t, {
    required Rect to,
    required MotionAnimation animation,
    bool fades = true,
    double blur = 0,
    double delay = 0,
  }) {
    _left = true;
    _leaving.stop();
    _content.leave(
      t,
      to: to,
      animation: animation,
      fades: fades,
      blur: blur,
      delay: delay,
    );
  }

  /// Where an island with a body of its own draws its content on that body
  /// ([frame]), in its laid out box: as a body growing out of a neighbour
  /// or shrinking into one ([fadeIn], [leave]) has it, scaled about the
  /// body's center from the appearance's partner scale of its size and
  /// blurred by the appearance's blur, both by the body's presence, and in
  /// place otherwise. Its opacity is the body's own, but in glass that goes
  /// on from another island's ([goOn]), where the content alone comes in.
  GlassFrame get bodyContent {
    if (_left) return _leaving.contentIn(size);
    if (!_content.isIdle) {
      return _content.frameIn(Offset.zero & size, shape: _shape);
    }
    final appearance = _matching;
    if (appearance == null) return GlassFrame(shape: _shape);
    return GlassIslandAppearance._matchedContent(
      appearance,
      size,
      _presence.valueAt(now),
      shape: _shape,
    );
  }

  /// Whether the identity's flight draws the body now ([place]).
  bool get flies => _flown != null;

  GlassFrame get _body {
    final t = now;
    final p = _presence.valueAt(t);
    final mixing = _tint.mixesAt(t);
    final tint = _tint.drawnAt(t);
    if (p >= 1) {
      _apart = false;
      return GlassFrame(
        shape: _drawnShape,
        rect: _placed,
        tint: mixing ? tint : null,
      );
    }
    final extent = _placed?.size ?? size;
    final appearance = _materializing;
    return GlassFrame(
      shape: _drawnShape,
      rect: _placed,
      opacity: p,
      tint: appearingTint(tint, p, materializing: appearance != null),
      scaleX: appearance?.materializeScale(extent.width, p) ?? 1,
      scaleY: appearance?.materializeScale(extent.height, p) ?? 1,
      apart: _apart,
      blur: _apart ? appearance?.materializeBlur(p) ?? 0 : 0,
    );
  }

  /// [tint] as a body [presence] of the way in draws it: by presence^2 of
  /// its alpha where the body materializes, by presence where it grows out
  /// of a neighbour, both under the body's own opacity (islands passport,
  /// materialize, tint: a = p^2 in, (1 - p)^2 out, p on a match insert, iOS
  /// 27.2 simulator).
  static Color? appearingTint(
    Color? tint,
    double presence, {
    required bool materializing,
  }) {
    if (tint == null) return null;
    final p = presence.clamp(0.0, 1.0);
    return tint.withValues(alpha: tint.a * (materializing ? p * p : p));
  }

  /// The island's glass has [tint], resolved for its context, as of [t]: on
  /// [animation] the body mixes to it from the tint it draws, frame by frame,
  /// a tint coming or going by its alpha alone (islands passport,
  /// materialize, tint to tint); with no animation, or an immediate one, it
  /// takes it at once, as when the glass turns clear or regular in the same
  /// change.
  ///
  /// With a [delay] in seconds the body keeps the tint it draws that long
  /// first.
  ///
  /// NEAR: the mix runs straight through the colors' channels, where iOS
  /// mixes them in a perceptual space.
  void tintTo(
    double t,
    Color? tint, {
    MotionAnimation? animation,
    double delay = 0,
  }) => _tint.to(t, tint, animation: animation, delay: delay);

  /// Reacts at [t] as the partner of the islands that grew out of it or
  /// shrank into it in one change, laid out at [box] with its body at [body]
  /// there, or over all of it when null: it swells about [anchor]
  /// ([GlassIslandLaw.pulseAnchor]) and is pushed by [kick]
  /// ([GlassIslandLaw.kickOf]) and back, as [variant] has it, [delay]
  /// seconds later, on top of a reaction still under way, drawn on its body
  /// ([frame]).
  void react(
    double t, {
    required Size box,
    required Offset anchor,
    Rect? body,
    Offset kick = Offset.zero,
    GlassContainerVariant variant = GlassContainerVariant.standard,
    double delay = 0,
  }) => _partner.react(
    t,
    box: box,
    body: body == null ? GlassBodyPart.whole : GlassBodyPart.of(body, box),
    anchor: anchor,
    kick: kick,
    style: variant.partner,
    delay: delay,
  );

  /// Draws the body at [rect] in the island's box, or over the box when
  /// null: where its identity's flight is.
  void place(Rect? rect) {
    if (rect == _flown) return;
    if (rect != null) _growing = false;
    _flown = rect;
    changed();
  }

  /// Draws the body from [from] in its box at [t], growing into the box on
  /// [animation] after [delay] seconds: an island split off a union grows out
  /// of it this way, with no flight of its identity.
  void growFrom(
    double t,
    Rect from,
    RectAnimation animation, {
    double delay = 0,
  }) {
    _growing = true;
    _grown.snap(t, from);
    _grown.retarget(t, Offset.zero & size, animation: animation, delay: delay);
  }

  /// Slides the body at [t] as layout moved the island's box from [from] to
  /// [to], both in one space: it starts where it was drawn in the box at
  /// [from], its speed kept, and moves into the box on [animation] after
  /// [delay] seconds, with no swell and no hold (islands passport: an
  /// island present before and after a change just moves). With no
  /// [animation] it stands in the box at once.
  void slide(
    double t, {
    required Rect from,
    required Rect to,
    RectAnimation? animation,
    double delay = 0,
  }) {
    final moving = _growing && !_grown.settledAt(t);
    final drawn = (moving ? _grown.valueAt(t) : Offset.zero & from.size).shift(
      from.topLeft - to.topLeft,
    );
    size = to.size;
    if (animation == null) {
      _growing = false;
      changed();
      return;
    }
    _growing = true;
    if (moving) {
      _grown.shift(drawn.shift(to.topLeft - from.topLeft), drawn);
    } else {
      _grown.snap(t, drawn);
    }
    _grown.retarget(t, Offset.zero & size, animation: animation, delay: delay);
  }

  /// Where the body is drawn in the island's box before any swell, press or
  /// materializing scale, or null where it fills the box.
  Rect? get placed => _placed;

  /// Turns the body to leave at [t] from [from], in the island's box, as
  /// [plan] says, on [animation] after [delay] seconds, looking as
  /// [appearance] has it, its tint [tint] and picking up [momentum] as
  /// [GlassIslandLeaveMotion.leave] does: what [frame] draws from then on,
  /// while the island's presence owner keeps it built, with its content
  /// live on it.
  void leave(
    double t, {
    required Rect from,
    required GlassIslandPlan plan,
    required RectAnimation animation,
    required GlassIslandAppearance appearance,
    Color? tint,
    GlassIslandMomentum? momentum,
    double delay = 0,
  }) {
    _left = true;
    _growing = false;
    _leaving.leave(
      t,
      from: from,
      plan: plan,
      shape: _shape,
      animation: animation,
      appearance: appearance,
      tint: tint,
      momentum: momentum,
      delay: delay,
    );
  }

  /// Draws nothing from now on, as an island that leaves with no body of its
  /// own does: a member of a union whose body takes the change.
  void vanish() {
    _left = true;
    _growing = false;
    _leaving.stop();
    _content.cut();
    changed();
  }

  /// Whether the body turned to leave and still draws, or the content of a
  /// member of a union still leaves ([leaveContent]).
  bool get leaves => _left && (_leaving.isActive || _content.leaves);

  /// Hides the leaving body once it rests, as of [t].
  void hideLeaveAtRest(double t) => _leaving.hideAtRest(t);

  /// Comes back at [t] while it leaves, its box moved by [offset] since it
  /// turned to leave, on [animation] after [delay] seconds: a body shrinking
  /// into a neighbour grows again from where it is, keeping its presence and
  /// its speed, with no hold; one materializing out materializes in from its
  /// own start, as [appearance] has it (islands passport, interruption).
  /// With no [animation], or once its leave has ended, it stands in its box
  /// at once.
  ///
  /// Returns whether the body grows again out of the neighbour it shrank
  /// into, which then reacts as to an island coming in.
  bool comeBack(
    double t, {
    required GlassIslandAppearance appearance,
    Offset offset = Offset.zero,
    RectAnimation? animation,
    double delay = 0,
  }) {
    if (!_left) return false;
    _left = false;
    _content.comeBack(t, animation?.center, delay: delay);
    final active = _leaving.isActive;
    final momentum = _leaving.momentumAt(t);
    final rect = _leaving.rectAt(t).shift(offset);
    _leaving.stop();
    _growing = false;
    if (!active || animation == null) {
      _materializing = null;
      _apart = false;
      _holdUntil = t;
      _presence.snap(t, 1);
      changed();
      return false;
    }
    if (momentum == null) {
      materialize(t, animation.center, appearance: appearance, delay: delay);
      return false;
    }
    _growing = true;
    _grown.snap(t, rect);
    _grown.setVelocity(t, momentum.velocity);
    _grown.retarget(t, Offset.zero & size, animation: animation, delay: delay);
    fadeInFrom(
      t,
      animation.center,
      momentum,
      appearance: appearance,
      delay: delay,
    );
    return true;
  }

  /// Materializes the body from nothing at [t] on [animation], [delay]
  /// seconds later, settling from larger as [appearance] has it, apart from
  /// its neighbours until it is fully there (islands passport, materialize:
  /// drawn as its own group while p < 1, then joins).
  void materialize(
    double t,
    MotionAnimation animation, {
    required GlassIslandAppearance appearance,
    double delay = 0,
  }) {
    _materializing = appearance;
    _matching = null;
    _apart = true;
    _appear(t, animation, delay: delay);
  }

  /// Fades the body in at [t] on [animation], at its size, after [delay]
  /// seconds: while its flight grows it out of a neighbour, fused with it.
  /// Its content ([bodyContent]) grows with it from [appearance]'s partner
  /// scale of its size and sharpens from its blur (iOS 27's appearance
  /// unless given), held with its presence
  /// (islands passport, timing: what a match holds is its appearance,
  /// opacity, blur 10 to 0 and content scale 0.2 to 1, while its shape
  /// grows from the first frame).
  void fadeIn(
    double t,
    MotionAnimation animation, {
    GlassIslandAppearance appearance = GlassIslandAppearance.standard,
    double delay = 0,
  }) {
    _materializing = null;
    _matching = appearance;
    _apart = false;
    _appear(t, animation, delay: delay);
  }

  void _appear(double t, MotionAnimation animation, {double delay = 0}) {
    _holdUntil = t + delay;
    _presence.snap(t, 0);
    _presence.animate(t, 1, animation: animation, delay: delay);
  }

  /// Whether a body growing out of a neighbour still holds its appearance
  /// at [t]: turned to leave now, it leaves from its full size and
  /// presence (islands passport, interruption, iOS 27.2 simulator: a match
  /// turned inside its hold snaps to its full target state, then shrinks
  /// back).
  bool holdsAt(double t) => t < _holdUntil;

  /// How the body comes in at [t], as a leave picks it up, its rect moving
  /// at [velocity], the velocity of its identity's flight; or null where
  /// its leave starts over: while it holds its appearance ([holdsAt]) or
  /// materializes, a materialize turning back from its own start (islands
  /// passport, interruption).
  GlassIslandMomentum? momentumAt(
    double t, {
    RectVelocity velocity = RectVelocity.zero,
  }) {
    if (holdsAt(t) || _materializing != null) return null;
    return GlassIslandMomentum(
      presence: _presence.valueAt(t),
      presenceVelocity: _presence.velocityAt(t),
      velocity: velocity,
    );
  }

  /// Fades the body in at [t] on [animation] from where [momentum] has it,
  /// with no hold but [delay] seconds: an island back while its body still
  /// shrank into a neighbour grows again from there (islands passport,
  /// interruption), its content with it as [appearance] has it ([fadeIn]).
  void fadeInFrom(
    double t,
    MotionAnimation animation,
    GlassIslandMomentum momentum, {
    GlassIslandAppearance appearance = GlassIslandAppearance.standard,
    double delay = 0,
  }) {
    _materializing = null;
    _matching = appearance;
    _holdUntil = t;
    _presence.setPresentation(
      t,
      momentum.presence,
      velocity: momentum.presenceVelocity,
    );
    _presence.animate(t, 1, animation: animation, delay: delay);
  }
}

/// Package-internal members of [GlassIslandMotion]: its glass going on as
/// another island's.
@internal
extension GlassIslandMotionInternal on GlassIslandMotion {
  /// The glass as another island's goes on from it at [t], its rect moving at
  /// [velocity]; or null where there is none to go on from: before a body
  /// growing out of a neighbour shows, while one materializes, and once it
  /// left.
  GlassHandOver? handOverAt(
    double t, {
    RectVelocity velocity = RectVelocity.zero,
  }) {
    final presence = _presence.valueAt(t);
    if (_left || holdsAt(t) || _materializing != null && presence < 1) {
      return null;
    }
    return GlassHandOver(
      momentum: GlassIslandMomentum(
        presence: presence,
        presenceVelocity: _presence.velocityAt(t),
        velocity: velocity,
      ),
      shape: _drawnShape,
      size: _placed?.size ?? size,
      tint: _tint.drawnAt(t),
      partner: _partner,
      press: press,
    );
  }

  /// How present the content is in the glass at [t].
  GlassIslandMomentum contentMomentumAt(double t) => _content.momentumAt(t);

  /// Goes on at [t] from [glass], another island's, which its identity's
  /// flight brings from where that stood, taking [part] of its box: the body
  /// keeps that glass's presence, swell and press, and turns on [animation]
  /// after [delay] seconds from its outline and tint into its own, while its
  /// content comes in alone as [appearance] has it, or back from where
  /// [content] has it (bars passport, item transitions: the capsule that
  /// stays only takes its new frame, its items scale from 0.2, sharpen from a
  /// blur of 10 and fade in).
  void goOn(
    double t,
    MotionAnimation animation, {
    required GlassHandOver glass,
    GlassBodyPart part = GlassBodyPart.whole,
    GlassIslandMomentum? content,
    GlassIslandAppearance appearance = GlassIslandAppearance.standard,
    double delay = 0,
  }) {
    _materializing = null;
    _matching = null;
    _apart = false;
    _holdUntil = t;
    _presence.setPresentation(
      t,
      glass.momentum.presence,
      velocity: glass.momentum.presenceVelocity,
    );
    _presence.animate(t, 1, animation: animation, delay: delay);
    _partner.takeOver(glass.partner, box: size, body: part);
    press.takeOver(t, glass.press);
    _outline.turn(
      t,
      from: (glass.shape, glass.size),
      to: (_shape, size),
      animation: animation,
      delay: delay,
    );
    final own = _tint.current;
    _tint
      ..to(t, glass.tint)
      ..to(t, own, animation: animation, delay: delay);
    if (content != null && content.presence >= 1) return;
    final box = Offset.zero & size;
    _content.show(
      t,
      from: appearance.ofContent(size).grownFrom(box, box),
      animation: animation,
      blur: appearance.blur,
      delay: delay,
      start: content ?? const GlassIslandMomentum(presence: 0),
    );
  }
}

/// The glass of an island that left with no island taking its identity:
/// its container shrinks it into a neighbour, or materializes it out, then
/// keeps it unseen.
final class GlassIslandLeaveMotion({super.clock}) extends Motion {
  /// Creates the motion, unseen.
  this;

  late final MotionRect _rect = own(MotionRect(Rect.zero));

  late final MotionValue<double> _presence = own(
    MotionValue<double>(0, converter: MotionConverter.opacity),
  );

  LiquidShape _shape = LiquidRoundedSuperellipse.capsule;
  Color? _tint;
  GlassIslandAppearance? _materializing;
  // How the content on a body shrinking into a neighbour shrinks with its
  // presence.
  GlassIslandAppearance? _matching;
  bool _active = false;
  bool _faded = false;
  // The size the body rested at as it turned to leave.
  Size _resting = Size.zero;
  // Where the body was as it turned to leave.
  Rect _from = Rect.zero;

  /// Whether a leaving body draws now.
  bool get isActive => _active;

  /// Moves the body by [offset] at once, where it heads included, keeping
  /// its speed, as the space its rect is kept in moves under it: a glass
  /// container that grew or shrank around it.
  void carry(Offset offset) {
    _from = _from.shift(offset);
    _rect.shift(_rect.target, _rect.target.shift(offset));
  }

  /// The body as it draws now: unseen while nothing leaves, and apart from
  /// its neighbours while it materializes out.
  GlassFrame get frame {
    if (!_active) return const GlassFrame(rect: Rect.zero, opacity: 0);
    final t = now;
    final rect = _rect.valueAt(t);
    final p = _presence.valueAt(t);
    final appearance = _materializing;
    return GlassFrame(
      shape: _shape,
      rect: rect,
      restingSize: _resting,
      opacity: _faded ? 0 : p,
      tint: p >= 1
          ? null
          : GlassIslandMotion.appearingTint(
              _tint,
              p,
              materializing: appearance != null,
            ),
      scaleX: appearance?.materializeScale(rect.width, p) ?? 1,
      scaleY: appearance?.materializeScale(rect.height, p) ?? 1,
      apart: appearance != null,
      blur: appearance?.materializeBlur(p) ?? 0,
    );
  }

  /// The content on the body as it draws now, in a box of [box] laid out at
  /// the body's size: as the content of an island coming in grows
  /// ([GlassIslandMotion.bodyContent]), backwards, while it shrinks into a
  /// neighbour (islands passport: removal reverses into the survivor), and
  /// in place otherwise.
  GlassFrame contentIn(Size box) {
    final appearance = _matching;
    if (!_active || appearance == null) return GlassFrame(shape: _shape);
    return GlassIslandAppearance._matchedContent(
      appearance,
      box,
      _presence.valueAt(now),
      shape: _shape,
    );
  }

  /// The content that stands in its place while the body leaves, as it draws
  /// now, in a box of its size at the body's center, which the body scales
  /// with it: its box [stood] this far from the top left of the body as that
  /// turned to leave. It blurs as content the body carries does
  /// ([contentIn]).
  GlassFrame standingContentIn(Rect stood) {
    final GlassFrame(:rect, :scaleX, :scaleY) = frame;
    if (!_active || rect == null) return GlassFrame(shape: _shape);
    final away = _from.topLeft + stood.center - rect.center;
    return GlassFrame(
      shape: _shape,
      rect: away.scale(1 / scaleX, 1 / scaleY) & stood.size,
      scaleX: 1 / scaleX,
      scaleY: 1 / scaleY,
      contentBlur: contentIn(stood.size).contentBlur,
    );
  }

  /// Where content that [stood] this far from the top left of the body as
  /// that turned to leave stands from the body's top left at [t].
  Rect stoodAt(double t, Rect stood) =>
      stood.shift(_from.topLeft - _rect.valueAt(t).topLeft);

  /// Starts a body of [shape] and [tint], resolved, leaving at [t] from
  /// [from] as [plan] says, on [animation], looking as [appearance] has it,
  /// standing at [from] for [delay] seconds first. A body that shrinks into
  /// a neighbour picks up the [momentum] of the island that turned to leave,
  /// if any. The body rests at [resting], the size of [from] when null.
  void leave(
    double t, {
    required Rect from,
    required GlassIslandPlan plan,
    required LiquidShape shape,
    required RectAnimation animation,
    required GlassIslandAppearance appearance,
    Color? tint,
    GlassIslandMomentum? momentum,
    Size? resting,
    double delay = 0,
  }) {
    _shape = shape;
    _tint = tint;
    _faded = false;
    _resting = resting ?? from.size;
    _from = from;
    _rect.snap(t, from);
    _presence.snap(t, 1);
    switch (plan) {
      case GlassIslandStays() || GlassIslandCut():
        _active = false;
        changed();
        return;
      case GlassIslandMaterializes():
        _materializing = appearance;
        _matching = null;
        _presence.animate(t, 0, animation: animation.center, delay: delay);
      case GlassIslandMatches(:final partnerEnd):
        _materializing = null;
        _matching = appearance;
        _rect.retarget(t, partnerEnd, animation: animation, delay: delay);
        if (momentum != null) {
          _rect.setVelocity(t, momentum.velocity);
          _presence.setPresentation(
            t,
            momentum.presence,
            velocity: momentum.presenceVelocity,
          );
        }
        if (appearance.fadesMatches) {
          _presence.animate(t, 0, animation: animation.center, delay: delay);
        }
    }
    _active = true;
    changed();
  }

  /// How the body shrinks into a neighbour at [t], as its island coming
  /// back picks it up, or null where it materializes out or draws nothing:
  /// a materialize does not turn back (islands passport, interruption).
  GlassIslandMomentum? momentumAt(double t) =>
      !_active || _materializing != null
      ? null
      : GlassIslandMomentum(
          presence: _presence.valueAt(t),
          presenceVelocity: _presence.velocityAt(t),
          velocity: _rect.velocityAt(t),
        );

  /// Where the body is drawn at [t], before any scale.
  Rect rectAt(double t) => _rect.valueAt(t);

  /// Hides the body once it rests, as of [t]. From the frame its presence,
  /// headed for nothing, has reached it, the body draws unseen: a presence
  /// that springs past nothing comes back for a few thousandths, a ghost
  /// the glass around it would still fuse with.
  void hideAtRest(double t) {
    if (!_active) return;
    if (!_faded && _presence.target <= 0 && _presence.valueAt(t) <= 0) {
      _faded = true;
      changed();
    }
    if (settledAt(t)) stop();
  }

  /// Hides the body now, its springs stopped where they stand.
  void stop() {
    if (!_active) return;
    _active = false;
    final t = now;
    if (!settledAt(t)) {
      _rect.snap(t, _rect.valueAt(t));
      _presence.snap(t, _presence.valueAt(t));
    }
    changed();
  }
}

/// The content of a member of a union of islands, which has no glass of its
/// own, as it joins the union or leaves it: from a rect in its box it grows
/// into the box, fading in and sharpening, or shrinks back into the rect.
@internal
final class GlassMemberContentMotion({super.clock}) extends Motion {
  /// Creates the motion, its content in place.
  this;

  late final MotionValue<double> _presence = own(
    MotionValue<double>(1, converter: MotionConverter.opacity),
  );

  // Where the content stands at no presence, in its box, or null while it
  // stays in place.
  Rect? _from;
  bool _fades = true;
  double _blur = 0;
  bool _leaving = false;

  /// Whether the content leaves and still draws.
  bool get leaves => _leaving && !_presence.settledAt(now);

  /// Whether the content stands in place: it neither comes nor goes.
  bool get isIdle => _from == null;

  /// Grows the content at [t] from [from] into its box on [animation] after
  /// [delay] seconds, fading in when [fades], sharpening from [blur]
  /// points. Content still on its way turns back from where it stands, its
  /// speed kept, with no delay, unless [start] says where it comes from.
  void show(
    double t, {
    required Rect from,
    required MotionAnimation animation,
    bool fades = true,
    double blur = 0,
    double delay = 0,
    GlassIslandMomentum? start,
  }) {
    if (start == null && (_leaving || !_presence.settledAt(t))) {
      _leaving = false;
      _presence.animate(t, 1, animation: animation);
      changed();
      return;
    }
    _from = from;
    _fades = fades;
    _blur = blur;
    _leaving = false;
    _presence.snap(t, start?.presence ?? 0);
    if (start != null && start.presenceVelocity != 0) {
      _presence.setVelocity(t, start.presenceVelocity);
    }
    _presence.animate(t, 1, animation: animation, delay: delay);
    changed();
  }

  /// How present the content is at [t].
  GlassIslandMomentum momentumAt(double t) => isIdle
      ? const GlassIslandMomentum(presence: 1)
      : GlassIslandMomentum(
          presence: _presence.valueAt(t),
          presenceVelocity: _presence.velocityAt(t),
        );

  /// Shrinks the content at [t] from where it stands into [to] on [animation]
  /// after [delay] seconds, fading out when [fades], blurring to [blur]
  /// points.
  void leave(
    double t, {
    required Rect to,
    required MotionAnimation animation,
    bool fades = true,
    double blur = 0,
    double delay = 0,
  }) {
    _from = to;
    _fades = fades;
    _blur = blur;
    _leaving = true;
    _presence.animate(t, 0, animation: animation, delay: delay);
    changed();
  }

  /// Turns content that leaves back at [t] on [animation], from where it
  /// stands, its speed kept, after [delay] seconds; with no [animation] it
  /// stands in place at once.
  void comeBack(double t, MotionAnimation? animation, {double delay = 0}) {
    if (!_leaving) return;
    _leaving = false;
    if (animation == null) {
      _from = null;
      _presence.snap(t, 1);
    } else {
      _presence.animate(t, 1, animation: animation, delay: delay);
    }
    changed();
  }

  /// Stops a leave where it is: the content draws nothing from now on.
  void cut() {
    if (!_leaving) return;
    _presence.snap(now, 0);
    changed();
  }

  /// The content as it draws now in a box laid out at [box], its rect in
  /// the box's own coordinates, as an island of [shape] draws it.
  GlassFrame frameIn(Rect box, {required LiquidShape shape}) {
    final from = _from;
    if (from == null) return GlassFrame(shape: shape, rect: box);
    final p = _presence.valueAt(now);
    final q = p.clamp(0.0, 1.0);
    return contentFrame(
      box,
      from.shift(box.topLeft),
      q,
      shape: shape,
      blur: _blur,
      opacity: _fades ? p : (_leaving && q <= 0 ? 0 : 1),
    );
  }

  /// Content laid out at [box] as it draws [progress] of the way from
  /// [from] into the box, as an island of [shape] draws it: moved and
  /// scaled from [from] to the box, blurred by [blur] times what is left of
  /// the way, at [opacity]. An island's content comes in and leaves by it,
  /// on a union's body and on its own.
  static GlassFrame contentFrame(
    Rect box,
    Rect from,
    double progress, {
    required LiquidShape shape,
    double blur = 0,
    double opacity = 1,
  }) {
    final q = progress.clamp(0.0, 1.0);
    final drawn = Rect.lerp(from, box, q)!;
    return GlassFrame(
      shape: shape,
      rect: Rect.fromCenter(
        center: drawn.center,
        width: box.width,
        height: box.height,
      ),
      scaleX: box.width > 0 ? drawn.width / box.width : 1,
      scaleY: box.height > 0 ? drawn.height / box.height : 1,
      opacity: opacity,
      contentBlur: blur * (1 - q),
    );
  }

  @override
  void didAdvance(double t) {
    if (_from == null ||
        _leaving ||
        _presence.target != 1 ||
        !_presence.settledAt(t)) {
      return;
    }
    _from = null;
  }
}

/// The contents of union members whose islands left with nothing to keep
/// them built, each shrinking from the box it was laid out in as a
/// [GlassMemberContentMotion] does: [T] is what the host draws of each, as
/// an image of how it last drew.
@internal
final class GlassMemberLeavesMotion<T extends Object>({
  /// Hears each content that has gone.
  required final void Function(T content) onGone,
  super.clock,
}) extends Motion {
  /// Creates the motion, with nothing leaving; [onGone] hears each content
  /// once it has gone, for its host to let it go.
  this;

  final _leaves = <(T, Rect, GlassMemberContentMotion)>[];

  /// Whether any content still leaves.
  bool get isActive => _leaves.isNotEmpty;

  /// Moves each box by [offset], as the space they are kept in moves under
  /// them.
  void carry(Offset offset) {
    if (_leaves.isEmpty) return;
    for (var i = 0; i < _leaves.length; i++) {
      final (content, box, motion) = _leaves[i];
      _leaves[i] = (content, box.shift(offset), motion);
    }
    changed();
  }

  /// Each content leaving now, the box it was laid out in, and how it draws
  /// in that box.
  List<(T, Rect, GlassFrame)> get drawn => [
    for (final (content, box, motion) in _leaves)
      (
        content,
        box,
        motion.frameIn(
          Offset.zero & box.size,
          shape: LiquidRoundedSuperellipse.capsule,
        ),
      ),
  ];

  /// Takes [content], laid out at [box], away at [t] as
  /// [GlassMemberContentMotion.leave] does, into [to] in the box.
  void leave(
    T content,
    Rect box,
    double t, {
    required Rect to,
    required MotionAnimation animation,
    bool fades = true,
    double blur = 0,
    double delay = 0,
  }) {
    final motion =
        own(
          GlassMemberContentMotion(),
        )..leave(
          t,
          to: to,
          animation: animation,
          fades: fades,
          blur: blur,
          delay: delay,
        );
    _leaves.add((content, box, motion));
    changed();
  }

  /// Lets every content go at once.
  void clear() {
    for (final (content, _, motion) in _leaves) {
      disown(motion);
      onGone(content);
    }
    _leaves.clear();
    changed();
  }

  @override
  void didAdvance(double t) {
    final gone = [
      for (final leave in _leaves)
        if (!leave.$3.leaves) leave,
    ];
    for (final leave in gone) {
      _leaves.remove(leave);
      disown(leave.$3);
      onGone(leave.$1);
    }
  }
}

/// How the partner of an island that grows out of it or shrinks into it
/// reacts in iOS 27's glass container law: a swell, and a push toward the
/// islands that come in.
///
/// Springs in SwiftUI's duration / bounce terms, here as response / damping
/// ratio = 1 - bounce.
///
/// See also:
///
///  * [GlassContainerVariant.partner], the variant that runs it.
@immutable
final class const GlassPartnerMotionStyle({
  /// The largest relative swell on an axis.
  required final double pulseMaxScale,

  /// The largest swell on an axis, in points.
  required final double pulseMaxPoints,

  /// The spring the swell rises on, from the change.
  required final Spring pulseUp,

  /// The spring the height returns on.
  required final Spring pulseHeightDown,

  /// The time from the change to the return of the height, in seconds.
  required final double pulseHeightDownDelay,

  /// The spring the width returns on.
  required final Spring pulseWidthDown,

  /// The time from the change to the return of the width, in seconds.
  required final double pulseWidthDownDelay,

  /// What the mean offset of the islands that came in is divided by for
  /// the push ([GlassIslandLaw.kickOf]).
  required final double kickFactor,

  /// The spring the push goes out on.
  required final Spring kickOut,

  /// The time from the change to the push, in seconds.
  required final double kickOutDelay,

  /// The spring the push comes back on, keeping its velocity.
  required final Spring kickBack,

  /// The time from the change to the push's return, in seconds.
  required final double kickBackDelay,
}) {
  /// Creates a partner motion style.
  this;

  /// The default container's (islands passport, partner pulse and kick;
  /// measured in SwiftUI 27.2, fitted on the iOS 27.2 simulator at rms 0.0025:
  /// an 80 x 50 partner's width reaches 1.245 at 0.17 s, 0.946 at 0.40 s and
  /// 1.012 at 0.73 s; an offset of (200, 300) pushes it 46 points at 0.23 s): a
  /// swell of min(1 + 16 / extent, 1.2) rising on 0.35 s with bounce 0.6, the
  /// height back on 0.5 s, bounce 0.5 after 0.135 s, the width on 0.5 s, bounce
  /// 0.6 after 0.17 s; a push of the mean offset / 6 out on 0.3 s, bounce 0,
  /// after 0.06 s and back on 0.6 s, bounce 0.2, after 0.18 s.
  static const standard = GlassPartnerMotionStyle(
    pulseMaxScale: 1.2,
    pulseMaxPoints: 16,
    pulseUp: Spring.response(0.35, dampingRatio: 0.4),
    pulseHeightDown: Spring.response(0.5, dampingRatio: 0.5),
    pulseHeightDownDelay: 0.135,
    pulseWidthDown: Spring.response(0.5, dampingRatio: 0.4),
    pulseWidthDownDelay: 0.17,
    kickFactor: 6,
    kickOut: Spring.response(0.3),
    kickOutDelay: 0.06,
    kickBack: Spring.response(0.6, dampingRatio: 0.8),
    kickBackDelay: 0.18,
  );

  /// The toolbar variant's (islands passport, partner pulse and kick;
  /// measured on the iOS 27.2 simulator): a swell rising on 0.292 s with
  /// bounce 0.5, the height back on 0.416 s, bounce 0.416 after 0.113 s, the
  /// width on 0.416 s, bounce 0.5 after 0.142 s; a push out on 0.25 s,
  /// bounce 0, after 0.05 s and back on 0.5 s, bounce 0.166, after 0.15 s.
  /// Its largest swell, min(1 + 16 / extent, 1.2), and its push of the mean
  /// offset / 6 are the default's, whose source for the toolbar variant is
  /// not recorded.
  static const toolbar = GlassPartnerMotionStyle(
    pulseMaxScale: 1.2,
    pulseMaxPoints: 16,
    pulseUp: Spring.response(0.292, dampingRatio: 0.5),
    pulseHeightDown: Spring.response(0.416, dampingRatio: 0.584),
    pulseHeightDownDelay: 0.113,
    pulseWidthDown: Spring.response(0.416, dampingRatio: 0.5),
    pulseWidthDownDelay: 0.142,
    kickFactor: 6,
    kickOut: Spring.response(0.25),
    kickOutDelay: 0.05,
    kickBack: Spring.response(0.5, dampingRatio: 0.834),
    kickBackDelay: 0.15,
  );

  /// The search variant's (islands passport, partner pulse and kick;
  /// measured on the iOS 27.2 simulator): a swell of at most 10 points
  /// rising on 0.1 s with bounce 0.25, the height back on 0.176 s, bounce
  /// 0.4 after 0.08 s, the width on 0.196 s, bounce 0.4 after 0.1 s. Its
  /// largest relative swell, 1.2, and its push are the default's, whose
  /// source for the search variant is not recorded.
  static const search = GlassPartnerMotionStyle(
    pulseMaxScale: 1.2,
    pulseMaxPoints: 10,
    pulseUp: Spring.response(0.1, dampingRatio: 0.75),
    pulseHeightDown: Spring.response(0.176, dampingRatio: 0.6),
    pulseHeightDownDelay: 0.08,
    pulseWidthDown: Spring.response(0.196, dampingRatio: 0.6),
    pulseWidthDownDelay: 0.1,
    kickFactor: 6,
    kickOut: Spring.response(0.3),
    kickOutDelay: 0.06,
    kickBack: Spring.response(0.6, dampingRatio: 0.8),
    kickBackDelay: 0.18,
  );

  /// The square root of the swell's peak for an [extent] in points:
  /// min(1 + [pulseMaxPoints] / extent, [pulseMaxScale]).
  double pulseRoot(double extent) => math.sqrt(
    extent <= 0
        ? pulseMaxScale
        : math.min(1 + pulseMaxPoints / extent, pulseMaxScale),
  );

  /// The swell on an axis of [extent] points, rise at [up] (0 to 1) and
  /// return at [down] (1 to 0): (1/s + up (s - 1/s)) (1/s + down (s - 1/s)),
  /// s = [pulseRoot], so 1 before and after and s^2 at the peak.
  double pulseScale(double extent, double up, double down) {
    final s = pulseRoot(extent);
    final span = s - 1 / s;
    return (1 / s + up * span) * (1 / s + down * span);
  }

  @override
  bool operator ==(Object other) =>
      other is GlassPartnerMotionStyle &&
      other.pulseMaxScale == pulseMaxScale &&
      other.pulseMaxPoints == pulseMaxPoints &&
      other.pulseUp == pulseUp &&
      other.pulseHeightDown == pulseHeightDown &&
      other.pulseHeightDownDelay == pulseHeightDownDelay &&
      other.pulseWidthDown == pulseWidthDown &&
      other.pulseWidthDownDelay == pulseWidthDownDelay &&
      other.kickFactor == kickFactor &&
      other.kickOut == kickOut &&
      other.kickOutDelay == kickOutDelay &&
      other.kickBack == kickBack &&
      other.kickBackDelay == kickBackDelay;

  @override
  int get hashCode => Object.hash(
    pulseMaxScale,
    pulseMaxPoints,
    pulseUp,
    pulseHeightDown,
    pulseHeightDownDelay,
    pulseWidthDown,
    pulseWidthDownDelay,
    kickFactor,
    kickOut,
    kickOutDelay,
    kickBack,
    kickBackDelay,
  );

  @override
  String toString() =>
      'GlassPartnerMotionStyle(pulseMaxScale: $pulseMaxScale, '
      'pulseMaxPoints: $pulseMaxPoints, pulseUp: $pulseUp, '
      'pulseHeightDown: $pulseHeightDown, '
      'pulseHeightDownDelay: $pulseHeightDownDelay, '
      'pulseWidthDown: $pulseWidthDown, '
      'pulseWidthDownDelay: $pulseWidthDownDelay, kickFactor: $kickFactor, '
      'kickOut: $kickOut, kickOutDelay: $kickOutDelay, kickBack: $kickBack, '
      'kickBackDelay: $kickBackDelay)';
}

/// The part of its box that an island's body takes, as a part of the box's
/// size on each axis: as a flight moves the box, the body moves with it.
@internal
final class const GlassBodyPart._(final Rect _part) {
  /// The part of a box of size [box] that [body], in the box's coordinates,
  /// takes.
  factory GlassBodyPart.of(Rect body, Size box) => GlassBodyPart._(
    Rect.fromLTRB(
      body.left / box.width,
      body.top / box.height,
      body.right / box.width,
      body.bottom / box.height,
    ),
  );

  /// The whole box.
  static const whole = GlassBodyPart._(Rect.fromLTWH(0, 0, 1, 1));

  /// Where the body stands in [box].
  Rect bodyIn(Rect box) => _part == whole._part
      ? box
      : Rect.fromLTRB(
          box.left + _part.left * box.width,
          box.top + _part.top * box.height,
          box.left + _part.right * box.width,
          box.top + _part.bottom * box.height,
        );

  /// The box whose body stands at [body].
  Rect boxOf(Rect body) {
    if (_part == whole._part || _part.isEmpty) return body;
    final width = body.width / _part.width;
    final height = body.height / _part.height;
    return Rect.fromLTWH(
      body.left - _part.left * width,
      body.top - _part.top * height,
      width,
      height,
    );
  }

  Offset _off(Size size) => Offset(
    (_part.center.dx - 0.5) * size.width,
    (_part.center.dy - 0.5) * size.height,
  );

  /// How the body moves in a box that moves at [box].
  RectVelocity bodyVelocity(RectVelocity box) => _part == whole._part
      ? box
      : RectVelocity(
          center: box.center + _off(box.size),
          size: Size(
            box.size.width * _part.width,
            box.size.height * _part.height,
          ),
        );

  /// How the box moves whose body moves at [body].
  RectVelocity boxVelocity(RectVelocity body) {
    if (_part == whole._part || _part.isEmpty) return body;
    final size = Size(
      body.size.width / _part.width,
      body.size.height / _part.height,
    );
    return RectVelocity(center: body.center - _off(size), size: size);
  }
}

/// The glass of a body that another goes on from: how present it is and how
/// fast it moves, the [shape] it draws at its [size], its [tint], and the
/// motions that still swell and press it, which the other takes over.
@internal
final class const GlassHandOver({
  required final GlassIslandMomentum momentum,
  required final LiquidShape shape,
  required final Size size,
  required final Color? tint,
  required final GlassPartnerMotion partner,
  required final GlassPressMotion press,
}) {
  /// This glass as it shows under an [opacity] of its own.
  GlassHandOver under(double opacity) => opacity >= 1
      ? this
      : GlassHandOver(
          momentum: momentum.under(opacity),
          shape: shape,
          size: size,
          tint: tint,
          partner: partner,
          press: press,
        );
}

/// The swells and pushes a partner island runs ([GlassPartnerMotionStyle]),
/// each change's on top of the ones still under way.
@internal
final class GlassPartnerMotion({super.clock}) extends Motion {
  /// Creates the motion, at rest.
  this;

  final _pulses = <_PartnerPulse>[];
  final _kicks = <_PartnerKick>[];
  Size _box = Size.zero;
  GlassBodyPart _body = GlassBodyPart.whole;

  /// Swells a body that takes [body] of a box laid out at [box] about
  /// [anchor] ([GlassIslandLaw.pulseAnchor]) and, unless [kick] is zero,
  /// pushes it by [kick] and back, as [style] has it, from [delay] seconds
  /// after [t].
  void react(
    double t, {
    required Size box,
    required Offset anchor,
    GlassBodyPart body = GlassBodyPart.whole,
    Offset kick = Offset.zero,
    GlassPartnerMotionStyle style = GlassPartnerMotionStyle.standard,
    double delay = 0,
  }) {
    _box = box;
    _body = body;
    final size = body.bodyIn(Offset.zero & box).size;
    final start = t + delay;
    // A progress rests within a tenth of a point of the swell it drives on
    // an axis of [extent], not within an opacity's step: a bouncy return
    // would keep the clock awake for a quarter second of swing no one sees.
    double restOn(double extent) {
      final s = style.pulseRoot(extent);
      return MotionRest.scale(extent * (s * s - 1));
    }

    MotionValue<double> progress(double value, double rest) => own(
      MotionValue<double>(
        value,
        converter: MotionConverter.opacity,
        restDistance: () => rest,
      ),
    );
    final pulse = _PartnerPulse(
      up: progress(0, math.min(restOn(size.width), restOn(size.height))),
      width: progress(1, restOn(size.width)),
      height: progress(1, restOn(size.height)),
      anchor: anchor,
      style: style,
      settlesFrom:
          start +
          math.max(style.pulseWidthDownDelay, style.pulseHeightDownDelay),
    );
    pulse.up.retarget(start, 1, spring: style.pulseUp);
    pulse.height.retarget(
      start,
      0,
      spring: style.pulseHeightDown,
      delay: style.pulseHeightDownDelay,
    );
    pulse.width.retarget(
      start,
      0,
      spring: style.pulseWidthDown,
      delay: style.pulseWidthDownDelay,
    );
    _pulses.add(pulse);
    if (kick == Offset.zero) return;
    final push = _PartnerKick(
      own(
        MotionValue<Offset>(Offset.zero),
      ),
      settlesFrom: start + style.kickBackDelay,
      back: style.kickBack,
    );
    push.offset.retarget(
      start,
      kick,
      spring: style.kickOut,
      delay: style.kickOutDelay,
    );
    _kicks.add(push);
    _returnOf(push);
  }

  void _returnOf(_PartnerKick kick) {
    kick.cancelReturn = at(kick.settlesFrom, (t) {
      kick.cancelReturn = null;
      kick.offset.retarget(t, Offset.zero, spring: kick.back);
    });
  }

  /// Takes the swells and pushes [other] still runs, which rests from then
  /// on, for a body that goes on as this one, over [body] of a box laid out
  /// at [box].
  void takeOver(
    GlassPartnerMotion other, {
    required Size box,
    GlassBodyPart body = GlassBodyPart.whole,
  }) {
    if (other._pulses.isEmpty && other._kicks.isEmpty) return;
    _box = box;
    _body = body;
    for (final pulse in other._pulses) {
      for (final part in [pulse.up, pulse.width, pulse.height]) {
        other.disown(part);
        own(part);
      }
      _pulses.add(pulse);
    }
    other._pulses.clear();
    for (final kick in other._kicks) {
      other.disown(kick.offset);
      own(kick.offset);
      _kicks.add(kick);
      if (kick.cancelReturn case final cancel?) {
        cancel();
        _returnOf(kick);
      }
    }
    other._kicks.clear();
  }

  /// [base] swollen and pushed as the partner stands now.
  GlassFrame reacting(GlassFrame base) {
    if ((_pulses.isEmpty && _kicks.isEmpty) || base.outline != null) {
      return base;
    }
    final t = now;
    final box = base.rect ?? Offset.zero & _box;
    final rect = _body.bodyIn(box);
    var center = rect.center;
    var scaleX = 1.0;
    var scaleY = 1.0;
    for (final pulse in _pulses) {
      final up = pulse.up.valueAt(t);
      final kx = pulse.style.pulseScale(
        rect.width,
        up,
        pulse.width.valueAt(t),
      );
      final ky = pulse.style.pulseScale(
        rect.height,
        up,
        pulse.height.valueAt(t),
      );
      final held = Offset(
        rect.left + pulse.anchor.dx * rect.width,
        rect.top + pulse.anchor.dy * rect.height,
      );
      center = Offset(
        held.dx + kx * (center.dx - held.dx),
        held.dy + ky * (center.dy - held.dy),
      );
      scaleX *= kx;
      scaleY *= ky;
    }
    for (final kick in _kicks) {
      center += kick.offset.valueAt(t);
    }
    if (center == rect.center && scaleX == 1 && scaleY == 1) return base;
    return base.copyWith(
      rect: box.shift(center - rect.center),
      scaleX: base.scaleX * scaleX,
      scaleY: base.scaleY * scaleY,
    );
  }

  @override
  void didAdvance(double t) {
    for (final pulse in [..._pulses]) {
      if (t < pulse.settlesFrom ||
          !pulse.up.restsAt(t) ||
          !pulse.width.restsAt(t) ||
          !pulse.height.restsAt(t)) {
        continue;
      }
      _pulses.remove(pulse);
      disown(pulse.up);
      disown(pulse.width);
      disown(pulse.height);
    }
    for (final kick in [..._kicks]) {
      if (t < kick.settlesFrom || !kick.offset.restsAt(t)) continue;
      _kicks.remove(kick);
      disown(kick.offset);
    }
  }
}

final class _PartnerPulse({
  required final MotionValue<double> up,
  required final MotionValue<double> width,
  required final MotionValue<double> height,
  required final Offset anchor,
  required final GlassPartnerMotionStyle style,
  required final double settlesFrom,
}) {}

final class _PartnerKick(
  final MotionValue<Offset> offset, {
  // When it turns back, on the spring [back].
  required final double settlesFrom,
  required final Spring back,
}) {
  // Drops the turn back until it comes.
  VoidCallback? cancelReturn;
}

/// The one body of a union of islands: its bounds, which move on a change's
/// animation as islands join or leave it, how present it is as the union
/// comes into its container whole or leaves it whole, its swell and push as
/// their partner ([GlassPartnerMotion]), and the press of a touch on an
/// interactive member.
@internal
final class GlassUnionMotion({super.clock}) extends Motion {
  /// Creates the motion, its bounds not placed yet.
  this;

  late final MotionRect _bounds = own(MotionRect(Rect.zero));
  late final GlassPartnerMotion _partner = own(GlassPartnerMotion());
  late final MotionValue<double> _presence = own(
    MotionValue<double>(1, converter: MotionConverter.opacity),
  );
  RectAnimation? _animation;
  bool _placed = false;

  // How a materializing body grows, or null for one that only fades, and
  // whether it draws apart from its neighbours, until it is fully there.
  GlassIslandAppearance? _materializing;
  bool _apart = false;
  bool _leaving = false;

  late final _BodyTint _tint = own(_BodyTint());
  late final _BodyShape _outline = own(_BodyShape());

  /// The press of a touch on an interactive member, which lifts the whole
  /// body ([frameAt]) once a member feeds it touches, its size the body's.
  late final GlassPressMotion press = own(GlassPressMotion());

  /// Where the bounds stand at [t], or null before they are placed.
  Rect? boundsAt(double t) => _placed ? _bounds.valueAt(t) : null;

  /// The body in [shape] as other glass goes on from it at [t].
  GlassHandOver handOverAt(double t, LiquidShape shape) => GlassHandOver(
    momentum: GlassIslandMomentum(
      presence: _presence.valueAt(t),
      presenceVelocity: _presence.velocityAt(t),
      velocity: _bounds.velocityAt(t),
    ),
    shape: _outline.turningAt(t) ?? shape,
    size: _bounds.valueAt(t).size,
    tint: _tint.drawnAt(t),
    partner: _partner,
    press: press,
  );

  /// Goes on at [t] from [glass], which stood at [bounds] and moved at
  /// [velocity]: the bounds are placed there, and the body keeps its swell
  /// and its press.
  void goOnFrom(
    double t,
    GlassHandOver glass, {
    required Rect bounds,
    required RectVelocity velocity,
  }) {
    _placed = true;
    _bounds
      ..snap(t, bounds)
      ..setVelocity(t, velocity);
    _partner.takeOver(glass.partner, box: bounds.size);
    press.takeOver(t, glass.press);
    _tint.to(t, glass.tint);
    changed();
  }

  /// Turns the outline and the tint of [glass], which the body goes on from
  /// ([goOnFrom]), into [shape] at [size], where the body comes to rest, and
  /// [tint], on [animation] from [t], [delay] seconds later.
  void turnInto(
    double t,
    GlassHandOver glass, {
    required LiquidShape shape,
    required Size size,
    required Color? tint,
    required MotionAnimation animation,
    double delay = 0,
  }) {
    _outline.turn(
      t,
      from: (glass.shape, glass.size),
      to: (shape, size),
      animation: animation,
      delay: delay,
    );
    _tint.to(t, tint, animation: animation, delay: delay);
  }

  /// Moves the bounds by [offset] at once, where they head included,
  /// keeping their speed, as the space they are kept in moves under them.
  void carry(Offset offset) {
    if (_placed) _bounds.shift(_bounds.target, _bounds.target.shift(offset));
  }

  /// Whether the union left its container whole and its body still draws.
  bool get leaves => _leaving && !isSettled;

  /// Moves the bounds to [bounds] at [t]: on [animation] when given, after
  /// [delay] seconds; without it at once, unless they still move on the
  /// animation of a change, which then turns toward [bounds].
  void follow(
    double t,
    Rect bounds, {
    RectAnimation? animation,
    double delay = 0,
  }) {
    if (!_placed) {
      _placed = true;
      _bounds.snap(t, bounds);
      return;
    }
    if (animation != null) {
      _animation = animation;
      _bounds.retarget(t, bounds, animation: animation, delay: delay);
      return;
    }
    if (_bounds.target == bounds) return;
    if (_bounds.settledAt(t)) {
      _bounds.snap(t, bounds);
    } else {
      _bounds.retarget(t, bounds, animation: _animation);
    }
  }

  /// Brings the body of a union that came into its container whole in at
  /// [t] over [bounds], as [plan] has it for its bounds: grown out of a
  /// neighbour from the plan's start on [animation], its appearance held for
  /// the plan's stagger, or materialized as [appearance] has it, moving
  /// from [from] where given, each [delay] seconds later (islands passport,
  /// per-change resolution: a union is one element). A plan that cuts
  /// places it at once.
  void appear(
    double t,
    Rect bounds, {
    required GlassIslandPlan plan,
    required RectAnimation animation,
    required GlassIslandAppearance appearance,
    Rect? from,
    double delay = 0,
  }) {
    _placed = true;
    _animation = animation;
    _leaving = false;
    switch (plan) {
      case GlassIslandStays() || GlassIslandCut():
        _bounds.snap(t, bounds);
        _presence.snap(t, 1);
      case GlassIslandMaterializes():
        _bounds.snap(t, from ?? bounds);
        if (from != null) {
          _bounds.retarget(t, bounds, animation: animation, delay: delay);
        }
        _materializing = appearance;
        _apart = true;
        _presence.snap(t, 0);
        _presence.animate(t, 1, animation: animation.center, delay: delay);
      case GlassIslandMatches(:final partnerEnd, delay: final hold):
        _materializing = null;
        _apart = false;
        _bounds.snap(t, partnerEnd);
        _bounds.retarget(t, bounds, animation: animation, delay: delay);
        if (appearance.fadesMatches) {
          _presence.snap(t, 0);
          _presence.animate(
            t,
            1,
            animation: animation.center,
            delay: delay + hold,
          );
        }
    }
    changed();
  }

  /// Takes the body of a union whose last members left its container away
  /// at [t], as [plan] has it for the body: shrunk into a neighbour at the
  /// plan's end on [animation], or materialized out as [appearance] has it,
  /// each [delay] seconds later; a plan that cuts hides it at once.
  void leave(
    double t, {
    required GlassIslandPlan plan,
    required RectAnimation animation,
    required GlassIslandAppearance appearance,
    double delay = 0,
  }) {
    _leaving = true;
    _animation = animation;
    switch (plan) {
      case GlassIslandStays() || GlassIslandCut():
        _presence.snap(t, 0);
      case GlassIslandMaterializes():
        _materializing = appearance;
        _apart = true;
        _presence.animate(t, 0, animation: animation.center, delay: delay);
      case GlassIslandMatches(:final partnerEnd):
        _materializing = null;
        _apart = false;
        _bounds.retarget(t, partnerEnd, animation: animation, delay: delay);
        _presence.animate(
          t,
          appearance.fadesMatches ? 0 : 1,
          animation: animation.center,
          delay: delay,
        );
    }
    changed();
  }

  /// Hides a body that leaves at once: the identity of its last member flew
  /// elsewhere, and its glass with it.
  void vanish() {
    if (!_leaving) return;
    _presence.snap(now, 0);
    changed();
  }

  /// Turns a body that leaves back at [t], as a member came back to it: one
  /// shrinking into a neighbour grows again from where it is, its speed
  /// kept, on [animation] after [delay] seconds; one materializing out
  /// materializes in from its own start (islands passport, interruption).
  /// With no [animation] it stands at once.
  void comeBack(
    double t, {
    required GlassIslandAppearance appearance,
    RectAnimation? animation,
    double delay = 0,
  }) {
    if (!_leaving) return;
    _leaving = false;
    if (animation == null) {
      _materializing = null;
      _apart = false;
      _presence.snap(t, 1);
    } else if (_materializing != null) {
      _materializing = appearance;
      _apart = true;
      _presence.snap(t, 0);
      _presence.animate(t, 1, animation: animation.center, delay: delay);
    } else {
      _presence.animate(t, 1, animation: animation.center, delay: delay);
    }
    changed();
  }

  /// The union's glass has [tint], its first member's, resolved, as of [t],
  /// which the body mixes to as [GlassIslandMotion.tintTo] has it.
  ///
  /// The body's frame carries the tint whole ([frameAt]), so the union's
  /// glass itself changes only for clear against regular, or a tint coming
  /// or going.
  void tintTo(
    double t,
    Color? tint, {
    MotionAnimation? animation,
    double delay = 0,
  }) => _tint.to(t, tint, animation: animation, delay: delay);

  /// Reacts at [t] as the partner of the islands that joined or left the
  /// union in one change ([GlassIslandMotion.react]), as [style] has it,
  /// [delay] seconds later.
  void react(
    double t, {
    required Size box,
    required Offset anchor,
    Offset kick = Offset.zero,
    GlassPartnerMotionStyle style = GlassPartnerMotionStyle.standard,
    double delay = 0,
  }) => _partner.react(
    t,
    box: box,
    anchor: anchor,
    kick: kick,
    style: style,
    delay: delay,
  );

  /// The body as it draws at [t] in [own], the shape of the union's first
  /// island ([GlassIslandLaw.unionRect]), and its tint ([tintTo]), coming in or
  /// leaving, swollen and pushed, and lifted by a press, or unseen before its
  /// bounds are placed.
  GlassFrame frameAt(double t, LiquidShape own) {
    advance(t);
    final bounds = boundsAt(t);
    if (bounds == null) return const GlassFrame(rect: Rect.zero, opacity: 0);
    final shape = _outline.turningAt(t) ?? own;
    final rect = GlassIslandLaw.unionRect(shape, bounds);
    final p = _presence.valueAt(t);
    if (p >= 1 && !_leaving) _apart = false;
    final appearance = _materializing;
    final tint = _tint.drawnAt(t);
    final body = p >= 1 && !_apart
        ? GlassFrame(
            shape: shape,
            rect: rect,
            restingSize: rect.size,
            tint: tint,
          )
        : GlassFrame(
            shape: shape,
            rect: rect,
            restingSize: rect.size,
            opacity: p,
            tint: GlassIslandMotion.appearingTint(
              tint,
              p,
              materializing: appearance != null,
            ),
            scaleX: appearance?.materializeScale(rect.width, p) ?? 1,
            scaleY: appearance?.materializeScale(rect.height, p) ?? 1,
            apart: _apart,
            blur: _apart ? appearance?.materializeBlur(p) ?? 0 : 0,
          );
    return press.pressing(_partner.reacting(body));
  }
}

// The resolved tint of a body's glass, and the two a change of it mixes
// between ([GlassIslandMotion.tintTo]).
final class _BodyTint() extends Motion {
  this;

  Color? _tint;
  Color? _from;
  Color? _to;
  late final MotionValue<double> _mix = own(
    MotionValue<double>(1, converter: MotionConverter.opacity),
  );

  Color? get current => _tint;

  bool mixesAt(double t) => !_mix.settledAt(t);

  Color? drawnAt(double t) => mixesAt(t)
      ? Color.lerp(_from, _to, _mix.valueAt(t).clamp(0.0, 1.0))
      : _tint;

  void to(
    double t,
    Color? tint, {
    MotionAnimation? animation,
    double delay = 0,
  }) {
    if (tint == _tint) return;
    final from = drawnAt(t);
    _tint = tint;
    if (animation == null ||
        animation.isImmediate ||
        (from == null && tint == null)) {
      _mix.snap(t, 1);
      changed();
      return;
    }
    _from = from ?? tint!.withValues(alpha: 0);
    _to = tint ?? from!.withValues(alpha: 0);
    _mix.snap(t, 0);
    _mix.animate(t, 1, animation: animation, delay: delay);
  }
}

/// The outline of a body that turns from another's into its own: a body round
/// at both ends stays round on its way, two shapes of one kind mix by the
/// corners they draw at their sizes, and others turn at once.
final class _BodyShape() extends Motion {
  this;

  LiquidShape? _from;
  LiquidShape? _to;
  late final MotionValue<double> _mix = own(
    MotionValue<double>(1, converter: MotionConverter.opacity),
  );

  LiquidShape? turningAt(double t) => _from == null || _mix.settledAt(t)
      ? null
      : ShapeBorder.lerp(_from, _to, _mix.valueAt(t).clamp(0.0, 1.0))
            as LiquidShape?;

  void turn(
    double t, {
    required (LiquidShape, Size) from,
    required (LiquidShape, Size) to,
    required MotionAnimation animation,
    double delay = 0,
  }) {
    final (start, end) = switch ((_cornersOf(from), _cornersOf(to))) {
      (null, null) => (_round(to.$1), _round(to.$1)),
      (null, final own?) => (_fitted(from, own), own),
      (final was?, null) => (was, _fitted(to, was)),
      (final was?, final own?) => (was, own),
    };
    final mixes = start.runtimeType == end.runtimeType;
    _from = mixes ? start : null;
    _to = mixes ? end : null;
    _mix.snap(t, 0);
    _mix.animate(t, 1, animation: animation, delay: delay);
  }

  static LiquidShape _round(LiquidShape shape) =>
      shape is LiquidRoundedRectangle
      ? const LiquidRoundedRectangle(radius: 10000)
      : LiquidRoundedSuperellipse.capsule;

  // The outline of a round [body], in the kind of [other], by the corners it
  // draws.
  static LiquidShape _fitted((LiquidShape, Size) body, LiquidShape other) {
    final radius = body.$2.shortestSide / 2;
    return other is LiquidRoundedRectangle
        ? LiquidRoundedRectangle(radius: radius)
        : LiquidRoundedSuperellipse(radius: radius);
  }

  // The outline by the corners it draws, or null for one as round as its size
  // allows.
  static LiquidShape? _cornersOf((LiquidShape, Size) body) {
    final (shape, size) = body;
    final most = size.shortestSide / 2;
    return switch (shape) {
      LiquidRoundedSuperellipse(:final topRadius, :final bottomRadius)
          when math.min(topRadius, bottomRadius) < most =>
        LiquidRoundedSuperellipse.vertical(
          top: math.min(topRadius, most),
          bottom: math.min(bottomRadius, most),
        ),
      LiquidRoundedRectangle(:final radius) when radius < most =>
        LiquidRoundedRectangle(radius: radius),
      _ => null,
    };
  }
}

/// Every motion a glass container makes, owned by one root its container
/// holds in a `MotionScope`: its leave slots', its unions' and the one of
/// the content of members that left. Each takes the motion preferences of
/// the container's place from its first command, however late its body is
/// built.
@internal
final class GlassContainerMotion({super.clock}) extends Motion {
  /// Creates the root, owning nothing yet.
  this;

  // Parts whose bodies have gone, let go at the next advance.
  final _gone = <Motion>[];

  /// Owns [motion], before its first command.
  M take<M extends Motion>(M motion) => own(motion);

  /// Lets [motion] go at the next advance.
  void letGo(Motion motion) {
    _gone.add(motion);
    changed();
  }

  @override
  void didAdvance(double t) {
    for (final motion in _gone) {
      disown(motion);
    }
    _gone.clear();
  }
}
