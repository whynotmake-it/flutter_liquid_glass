import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/island_motion.dart'
    show GlassContainerTuning, GlassUnionMotion;
import 'package:apple_liquid_glass/src/motion_laws/search_motion.dart'
    show SearchTuning;
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/onset.dart' show springProgress;

const _rest = Rect.fromLTWH(100, 0, 80, 40);
const _neighbour = Rect.fromLTWH(0, 0, 80, 40);

GlassIslandPlan _insert({
  GlassIslandTransition transition = GlassIslandTransition.matched,
  bool hasId = true,
  Iterable<Rect> others = const [_neighbour],
  double spacing = 20,
  bool animates = true,
  MotionTraits traits = const MotionTraits(),
}) => GlassIslandLaw.insertion(
  _rest,
  transition: transition,
  hasId: hasId,
  others: others,
  spacing: spacing,
  animates: animates,
  traits: traits,
);

void main() {
  test('a materializing body starts larger by a fifth of its extent, at most '
      '16 points a side, and settles to its size', () {
    const appearance = GlassIslandAppearance.standard;
    expect(appearance.materializeScale(40, 0), 1.2);
    expect(appearance.materializeScale(200, 0), 1 + 16 / 200);
    expect(appearance.materializeScale(200, 0.5), 1 + 8 / 200);
    expect(appearance.materializeScale(200, 1), 1);
  });

  test('glass goes on as the nearest body of the container that takes its '
      'place, one to one, and never trades sides with another', () {
    Rect at(double x, [double width = 50]) =>
        Rect.fromCenter(center: Offset(x, 0), width: width, height: 50);
    expect(
      GlassIslandLaw.successors(
        [at(150, 260), at(320)],
        [at(150, 270), at(321)],
      ),
      {0: 0, 1: 1},
    );
    expect(
      GlassIslandLaw.successors([at(186, 330)], [at(150, 270), at(321)]),
      {0: 0},
      reason: 'the button is born out of the field',
    );
    expect(
      GlassIslandLaw.successors([at(20), at(200)], [at(190), at(230)]),
      {1: 0},
      reason: 'the left one would have to pass the right one to be the last',
    );
    expect(
      GlassIslandLaw.successors(
        [at(20), at(200)],
        [at(20), at(200)],
        given: {0: 1},
      ),
      {0: 1},
      reason: 'what is settled comes first, and nothing passes it',
    );
    expect(
      GlassIslandLaw.successors(
        [at(20), at(200)],
        [at(20), at(200)],
        alike: (from, to) => from == 0,
      ),
      {0: 0},
    );
    expect(GlassIslandLaw.successors([], [at(20)]), isEmpty);
  });

  test('an island grows out of a fifth of the smaller size, inside its '
      'neighbour at the corner facing it, the far edge where they stand '
      'level (iOS 27.2 simulator, six cases); under Reduce Motion it slides '
      'at full size', () {
    Rect start(Rect target, Rect partner) =>
        GlassIslandAppearance.standard.grownFrom(target, partner);
    Rect at(double x, double y, double w, double h) =>
        Rect.fromCenter(center: Offset(x, y), width: w, height: h);
    const big = Rect.fromLTWH(10, 377, 140, 120);
    expect(
      start(const Rect.fromLTWH(160, 417, 60, 40), big),
      at(120, 477, 12, 8),
    );
    expect(
      start(
        const Rect.fromLTWH(171, 417, 60, 40),
        const Rect.fromLTWH(131, 467, 140, 120),
      ),
      at(241, 487, 12, 8),
    );
    expect(
      start(
        const Rect.fromLTWH(101, 417, 60, 40),
        const Rect.fromLTWH(101, 367, 60, 40),
      ),
      at(131, 387, 12, 8),
    );
    expect(
      start(
        const Rect.fromLTWH(261, 417, 60, 40),
        const Rect.fromLTWH(101, 417, 60, 40),
      ),
      at(131, 437, 12, 8),
    );
    expect(
      start(
        const Rect.fromLTWH(181, 417, 60, 40),
        const Rect.fromLTWH(-3, 417, 174, 40),
      ),
      at(141, 437, 12, 8),
    );
    expect(
      start(
        const Rect.fromLTWH(0, 0, 180, 120),
        const Rect.fromLTWH(-130, 0, 120, 80),
      ),
      at(-70, 40, 24, 16),
    );
    expect(
      GlassIslandAppearance.standard.grownFrom(
        _rest,
        const Rect.fromLTWH(0, 0, 40, 40),
      ),
      Rect.fromCenter(center: const Offset(20, 20), width: 8, height: 8),
    );
    final reduced = GlassIslandAppearance.standard.under(
      const MotionTraits(reduceMotion: true, prefersCrossFade: false),
    );
    expect(reduced, GlassIslandAppearance.reduced);
    expect(
      reduced.grownFrom(_rest, const Rect.fromLTWH(0, 0, 40, 40)),
      Rect.fromCenter(center: const Offset(20, 20), width: 80, height: 40),
    );
    expect(reduced.materializeScale(40, 0), 1);
    expect(reduced.fadesMatches, isFalse);
  });

  test('the default container springs at response 0.5 and damping 0.7, '
      'critically damped under Reduce Motion, and flies identities so', () {
    const transition = GlassContainerTuning.standard;
    expect(transition.response, 0.5);
    expect(transition.dampingRatio, 0.7);
    expect(
      transition.resolve(reduceMotion: true),
      const Spring.response(0.5),
    );
    final policy = GlassContainerVariant.standard.matchPolicy;
    expect(policy.animation, const RectAnimation.all(transition));
    expect(
      policy.animation.center.resolve(reduceMotion: true),
      const Spring.response(0.5),
    );
  });

  test('an island growing out of a partner under the default container '
      "animation holds its appearance 0.1 + min(0.2, 0.4 r): not beside a "
      'partner that changes too, not under Reduce Motion (iOS 27.2 '
      'simulator)', () {
    const screen = Size(402, 874);
    expect(
      GlassContainerVariant.standard.stagger(const Offset(110, 0), screen),
      moreOrLessEquals(0.1 + 0.4 * 110 / 961.99, epsilon: 1e-4),
    );
    expect(
      GlassContainerVariant.standard.stagger(const Offset(200, 300), screen),
      moreOrLessEquals(0.2499, epsilon: 1e-4),
    );
    expect(
      GlassContainerVariant.standard.stagger(const Offset(900, 0), screen),
      moreOrLessEquals(0.3),
    );
    double delay({
      bool staggers = true,
      Iterable<Rect> changing = const [],
      MotionTraits traits = const MotionTraits(),
    }) => switch (GlassIslandLaw.insertion(
      _rest,
      transition: GlassIslandTransition.matched,
      hasId: true,
      others: const [_neighbour],
      changing: changing,
      spacing: 20,
      animates: true,
      traits: traits,
      staggers: staggers,
      container: screen,
    )) {
      GlassIslandMatches(:final delay) => delay,
      _ => -1,
    };
    expect(
      delay(),
      moreOrLessEquals(
        GlassContainerVariant.standard.stagger(const Offset(100, 0), screen),
      ),
    );
    expect(delay(staggers: false), 0);
    expect(delay(changing: const [_neighbour]), 0);
    double offsetDelay(Rect rest, Rect partner) =>
        switch (GlassIslandLaw.insertion(
          rest,
          transition: GlassIslandTransition.matched,
          hasId: true,
          others: [partner],
          spacing: 40,
          animates: true,
          traits: const MotionTraits(),
          staggers: true,
          container: screen,
        )) {
          GlassIslandMatches(:final delay) => delay,
          _ => -1,
        };
    const big = Rect.fromLTWH(10, 377, 140, 120);
    const beside = Rect.fromLTWH(160, 417, 60, 40);
    expect(GlassIslandLaw.matchOffset(beside, big), const Offset(110, 0));
    expect(
      offsetDelay(beside, big),
      moreOrLessEquals(0.1 + 0.4 * 110 / 961.99, epsilon: 1e-4),
    );
    const over = Rect.fromLTWH(130, 400, 60, 40);
    expect(GlassIslandLaw.matchOffset(over, big), Offset.zero);
    expect(offsetDelay(over, big), 0.1);
    expect(
      delay(
        traits: const MotionTraits(reduceMotion: true, prefersCrossFade: false),
      ),
      0,
    );
  });

  test('every container variant keeps its response, critically damped, '
      'under Reduce Motion: the default 0.5 / 0.7, the toolbar 0.416 / 0.75, '
      'the search 0.25 / 0.9 (measured)', () {
    for (final (spring, response, damping) in [
      (GlassContainerTuning.standard, 0.5, 0.7),
      (GlassContainerTuning.toolbar, 0.416, 0.75),
      (GlassContainerTuning.search, 0.25, 0.9),
    ]) {
      expect(spring.response, response);
      expect(spring.dampingRatio, damping);
      expect(spring.resolve(reduceMotion: true), Spring.response(response));
    }
    expect(SearchTuning.transitionSpring, GlassContainerTuning.search);
  });

  test('the variants of the container law: the default, the toolbar and the '
      'search field (islands passport, timing and partner pulse and kick; '
      'SwiftUI 27.2 code)', () {
    const standard = GlassContainerVariant.standard;
    const toolbar = GlassContainerVariant.toolbar;
    const search = GlassContainerVariant.search;
    expect(standard.spring, GlassContainerTuning.standard);
    expect(toolbar.spring, GlassContainerTuning.toolbar);
    expect(search.spring, GlassContainerTuning.search);
    const screen = Size(402, 874);
    expect(
      toolbar.stagger(const Offset(110, 0), screen),
      moreOrLessEquals(0.083 + 0.33 * 110 / 961.99, epsilon: 1e-4),
    );
    expect(
      toolbar.stagger(const Offset(900, 0), screen),
      moreOrLessEquals(0.249),
    );
    expect(toolbar.stagger(Offset.zero, screen), 0.083);
    expect(search.stagger(Offset.zero, screen), 0.1);
    expect(standard.partner, GlassPartnerMotionStyle.standard);
    final pulses = {
      for (final (name, tuning) in [
        ('toolbar', GlassPartnerMotionStyle.toolbar),
        ('search', GlassPartnerMotionStyle.search),
      ])
        name: [
          tuning.pulseMaxPoints,
          tuning.pulseUp.response,
          tuning.pulseUp.dampingRatio,
          tuning.pulseHeightDown.response,
          tuning.pulseHeightDown.dampingRatio,
          tuning.pulseHeightDownDelay,
          tuning.pulseWidthDown.response,
          tuning.pulseWidthDown.dampingRatio,
          tuning.pulseWidthDownDelay,
          tuning.kickOut.response,
          tuning.kickOutDelay,
          tuning.kickBack.response,
          tuning.kickBack.dampingRatio,
          tuning.kickBackDelay,
        ],
    };
    expect(pulses, {
      'toolbar': [
        16,
        0.292,
        0.5,
        0.416,
        0.584,
        0.113,
        0.416,
        0.5,
        0.142,
        0.25,
        0.05,
        0.5,
        0.834,
        0.15,
      ],
      'search': [
        10,
        0.1,
        0.75,
        0.176,
        0.6,
        0.08,
        0.196,
        0.6,
        0.1,
        0.3,
        0.06,
        0.6,
        0.8,
        0.18,
      ],
    });
    expect(toolbar.partner, GlassPartnerMotionStyle.toolbar);
    expect(search.partner, GlassPartnerMotionStyle.search);
  });

  group('the law decides each island in order', () {
    test('a change without animation and an identity transition cut', () {
      expect(_insert(animates: false), isA<GlassIslandCut>());
      expect(
        _insert(transition: GlassIslandTransition.identity),
        isA<GlassIslandCut>(),
      );
    });

    test('no id, or materialize asked, materializes', () {
      expect(_insert(hasId: false), isA<GlassIslandMaterializes>());
      expect(
        _insert(transition: GlassIslandTransition.materialize),
        isA<GlassIslandMaterializes>(),
      );
    });

    test('Prefer Cross-Fade Transitions refuses the match', () {
      expect(
        _insert(
          traits: const MotionTraits(
            reduceMotion: true,
            prefersCrossFade: true,
          ),
        ),
        isA<GlassIslandMaterializes>(),
      );
    });

    test('otherwise the nearest island within the spacing, the gap '
        'included, is the partner; none that near materializes', () {
      final plan = _insert();
      expect(plan, isA<GlassIslandMatches>());
      expect(
        (plan as GlassIslandMatches).partnerEnd,
        Rect.fromCenter(center: const Offset(40, 20), width: 16, height: 8),
      );
      expect(_insert(spacing: 19.9), isA<GlassIslandMaterializes>());
      final nearer = _insert(
        others: const [_neighbour, Rect.fromLTWH(185, 0, 40, 40)],
      );
      expect(
        (nearer as GlassIslandMatches).partnerEnd.center,
        const Offset(205, 20),
      );
    });

    test('the partner rule: spacing inclusive and never at 0, the earlier '
        'of two as near, and none a third or less of the area (iOS 27.2 '
        'simulator)', () {
      Rect? partner(Rect rect, List<Rect> others, double spacing) =>
          GlassIslandLaw.partnerOf(rect, others, spacing: spacing);
      const target = Rect.fromLTWH(0, 0, 60, 40);
      expect(
        partner(target, const [Rect.fromLTWH(99, 0, 60, 40)], 40),
        isNotNull,
      );
      expect(
        partner(target, const [Rect.fromLTWH(101, 0, 60, 40)], 40),
        isNull,
      );
      expect(partner(target, const [Rect.fromLTWH(60, 0, 60, 40)], 0), isNull);
      const left = Rect.fromLTWH(-80, 0, 60, 40);
      const right = Rect.fromLTWH(80, 0, 60, 40);
      expect(partner(target, const [left, right], 20), left);
      expect(partner(target, const [right, left], 20), right);
      const big = Rect.fromLTWH(0, 0, 180, 120);
      const small = Rect.fromLTWH(190, 0, 60, 40);
      const middle = Rect.fromLTWH(210, 0, 120, 80);
      expect(partner(big, const [small, middle], 40), middle);
      expect(partner(big, const [small], 40), isNull);
      expect(partner(small, const [big], 40), big);
    });

    test('an island reaches a partner through the islands that change with '
        'it, never partnering one of them, and a partner serves them all '
        '(islands passport, N to 1, iOS 27.2 simulator)', () {
      const a = Rect.fromLTWH(0, 0, 80, 50);
      const b = Rect.fromLTWH(110, 0, 80, 50);
      const c = Rect.fromLTWH(220, 0, 80, 50);
      Rect? partner(Rect rect, List<Rect> bridges) => GlassIslandLaw.partnerOf(
        rect,
        const [a],
        spacing: 40,
        bridges: bridges,
      );
      expect(partner(b, const [c]), a);
      expect(partner(c, const [b]), a);
      expect(partner(c, const []), isNull);
      expect(
        GlassIslandLaw.partnerOf(c, const [], spacing: 40, bridges: [b]),
        isNull,
      );
      const far = Rect.fromLTWH(400, 0, 80, 50);
      expect(partner(c, const [far, b]), a);
      final inserted = GlassIslandLaw.insertion(
        c,
        transition: GlassIslandTransition.matched,
        hasId: true,
        others: const [a],
        joining: const [b],
        spacing: 40,
        animates: true,
        traits: const MotionTraits(),
      );
      expect((inserted as GlassIslandMatches).partner, a);
      expect(inserted.partnerEnd.center, a.center);
      final removed = GlassIslandLaw.removal(
        c,
        transition: GlassIslandTransition.matched,
        hasId: true,
        others: const [a],
        leaving: const [b],
        spacing: 40,
        animates: true,
        traits: const MotionTraits(),
      );
      expect((removed as GlassIslandMatches).partner, a);
    });

    test('a leaving island whose identity another island holds stays in '
        'it, unless Prefer Cross-Fade Transitions refused the match', () {
      GlassIslandPlan leave({required bool prefersCrossFade}) =>
          GlassIslandLaw.removal(
            _rest,
            transition: GlassIslandTransition.matched,
            hasId: true,
            others: const [_neighbour],
            spacing: 20,
            animates: true,
            reused: true,
            traits: MotionTraits(
              reduceMotion: true,
              prefersCrossFade: prefersCrossFade,
            ),
          );
      expect(leave(prefersCrossFade: false), isA<GlassIslandStays>());
      expect(leave(prefersCrossFade: true), isA<GlassIslandMaterializes>());
    });

    test('a removal follows the same order into its neighbour', () {
      final plan = GlassIslandLaw.removal(
        _rest,
        transition: GlassIslandTransition.matched,
        hasId: true,
        others: const [_neighbour],
        spacing: 20,
        animates: true,
        traits: const MotionTraits(),
      );
      expect(
        (plan as GlassIslandMatches).partnerEnd,
        Rect.fromCenter(center: const Offset(40, 20), width: 16, height: 8),
      );
    });
  });

  test('a partner swells about the edge away from the island, by up to '
      'min(1 + 16 / extent, 1.2) with its spring overshooting, settles back '
      'with one dip and comes to rest as it was (islands passport, partner '
      'pulse; iOS 27.2 simulator, an 80 x 50 partner: 1.245 at 0.17 s, 0.946 '
      'at 0.40 s, 1.012 at 0.73 s)', () {
    final motion = GlassIslandMotion(shape: LiquidRoundedSuperellipse.capsule);
    const box = Size(80, 50);
    motion.react(0, box: box, anchor: const Offset(0, 0.5));
    var tallest = 0.0;
    for (var t = 0.0; t < 0.17; t += 0.005) {
      motion.advance(t);
      if (motion.frame.scaleY > tallest) tallest = motion.frame.scaleY;
    }
    GlassFrame at(double t) {
      motion.advance(t);
      return motion.frame;
    }

    final swollen = at(0.17);
    expect(swollen.scaleX, moreOrLessEquals(1.245, epsilon: 0.005));
    final drawnLeft =
        swollen.rect!.center.dx - swollen.rect!.width * swollen.scaleX / 2;
    expect(drawnLeft, moreOrLessEquals(0));
    expect(swollen.rect!.center.dy, moreOrLessEquals(25));
    expect(tallest, moreOrLessEquals(1.230, epsilon: 0.005));
    expect(at(0.4).scaleX, moreOrLessEquals(0.946, epsilon: 0.005));
    expect(at(0.73).scaleX, moreOrLessEquals(1.012, epsilon: 0.005));
    motion.advance(3);
    expect(motion.frame, const GlassFrame());
    expect(motion.isSettled, isTrue);
  });

  test('a partner comes to rest once its swell moves it by less than a '
      'tenth of a point, not when the swell has an opacity step left', () {
    for (final extent in [44.0, 80.0, 200.0]) {
      final motion = GlassIslandMotion(
        shape: LiquidRoundedSuperellipse.capsule,
      );
      final box = Size(extent, 44);
      motion.react(0, box: box, anchor: const Offset(0, 0.5));
      var lastMoved = 0.0;
      double? restedAt;
      for (var frame = 1; frame < 180 && restedAt == null; frame++) {
        final t = frame / 60;
        motion.advance(t);
        final drawn = motion.frame;
        final off = math.max(
          (drawn.scaleX - 1).abs() * box.width,
          (drawn.scaleY - 1).abs() * box.height,
        );
        if (off >= MotionRest.length / 2) lastMoved = t;
        if (motion.isSettled) restedAt = t;
      }
      expect(restedAt, isNotNull, reason: 'extent $extent');
      expect(
        restedAt! - lastMoved,
        lessThanOrEqualTo(0.1),
        reason:
            'extent $extent: rests ${restedAt - lastMoved} s after its '
            'last move of a twentieth of a point',
      );
    }
  });

  test('a partner is pushed by its kick after 0.06 s and back after 0.18 s, '
      'keeping its velocity: about 0.78 of it at 0.22 s, a 1 % dip, at rest '
      'by 0.85 s (islands passport, partner kick; iOS 27.2 simulator: an '
      'offset of (200, 300) pushes it 46 points at 0.23 s)', () {
    final motion = GlassIslandMotion(shape: LiquidRoundedSuperellipse.capsule);
    const box = Size(80, 50);
    final kick = GlassIslandLaw.kickOf(
      Offset.zero & box,
      [box.center(Offset.zero) + const Offset(200, 300)],
      6,
    );
    expect(kick.distance, moreOrLessEquals(60.09, epsilon: 0.01));
    motion.react(0, box: box, anchor: const Offset(0.5, 0.5), kick: kick);
    Offset shiftAt(double t) {
      motion.advance(t);
      return motion.frame.rect!.center - box.center(Offset.zero);
    }

    expect(shiftAt(0.06), Offset.zero);
    var peak = 0.0;
    var peakAt = 0.0;
    var dip = 0.0;
    for (var t = 0.06; t < 1; t += 0.004) {
      final shift = shiftAt(t);
      expect(shift.dx * 300, moreOrLessEquals(shift.dy * 200, epsilon: 1e-6));
      final along = shift.dx.sign * shift.distance;
      if (along > peak) {
        peak = along;
        peakAt = t;
      }
      if (along < dip) dip = along;
    }
    expect(peak, inInclusiveRange(45.5, 48));
    expect(peakAt, inInclusiveRange(0.2, 0.24));
    expect(dip / kick.distance, inInclusiveRange(-0.03, 0));
    motion.advance(3);
    expect(motion.frame, const GlassFrame());
  });

  test('a partner swells toward a single island and about its center for '
      'two or more, and is pushed by the mean of the offsets of the islands '
      'that came in (islands passport, N to 1)', () {
    const partner = Rect.fromLTWH(0, 0, 80, 50);
    expect(
      GlassIslandLaw.pulseAnchor(partner, const [Offset(150, 25)]),
      const Offset(0, 0.5),
    );
    expect(
      GlassIslandLaw.pulseAnchor(partner, const [Offset(-70, -60)]),
      const Offset(1, 1),
    );
    expect(
      GlassIslandLaw.pulseAnchor(partner, const [
        Offset(150, 25),
        Offset(-70, 25),
      ]),
      const Offset(0.5, 0.5),
    );
    expect(
      GlassIslandLaw.kickOf(partner, const [
        Offset(150, 25),
        Offset(-70, 25),
      ], 6),
      Offset.zero,
    );
    expect(
      GlassIslandLaw.kickOf(partner, const [
        Offset(150, 25),
        Offset(40, 105),
      ], 6),
      const Offset(55, 40) / 6,
    );
    expect(GlassIslandLaw.kickOf(partner, const [], 6), Offset.zero);
  });

  test('a body slides on a curve, and a slide in the middle of one stacks on '
      'it, as UIKit stacks geometry: no jump, no lost speed', () {
    const curve = RectAnimation.all(TimingCurve.easeInOut(duration: 0.5));
    final motion = GlassIslandMotion(shape: LiquidRoundedSuperellipse.capsule);
    double drawnLeft(double box) => box + (motion.placed?.left ?? 0);
    motion.slide(
      0,
      from: const Rect.fromLTWH(0, 0, 100, 40),
      to: const Rect.fromLTWH(200, 0, 100, 40),
      animation: curve,
    );
    motion.advance(0.25);
    expect(drawnLeft(200), moreOrLessEquals(100, epsilon: 1e-6));
    motion.slide(
      0.25,
      from: const Rect.fromLTWH(200, 0, 100, 40),
      to: const Rect.fromLTWH(400, 0, 100, 40),
      animation: curve,
    );
    expect(drawnLeft(400), moreOrLessEquals(100, epsilon: 1e-6));
    motion.advance(0.5);
    expect(drawnLeft(400), moreOrLessEquals(300, epsilon: 1e-6));
    motion.advance(0.75);
    expect(motion.placed, isNull);
  });

  test('a body leaving without a neighbour fades out growing and is unseen '
      'once it rests', () {
    final motion = GlassIslandLeaveMotion();
    expect(motion.frame.opacity, 0);
    motion.leave(
      0,
      from: const Rect.fromLTWH(0, 0, 100, 40),
      plan: const GlassIslandMaterializes(),
      shape: LiquidRoundedSuperellipse.capsule,
      animation: const RectAnimation.all(Spring.smooth),
      appearance: GlassIslandAppearance.standard,
    );
    motion.advance(0.1);
    final fading = motion.frame;
    expect(fading.opacity, inExclusiveRange(0, 1));
    expect(fading.scaleX, greaterThan(1));
    motion.advance(3);
    motion.hideAtRest(3);
    expect(motion.isActive, isFalse);
    expect(motion.frame.opacity, 0);
  });

  test('a body shrinking into its neighbour fades with it; under Reduce '
      'Motion it slides opaque', () {
    for (final (appearance, fades) in [
      (GlassIslandAppearance.standard, true),
      (GlassIslandAppearance.reduced, false),
    ]) {
      final motion = GlassIslandLeaveMotion();
      motion.leave(
        0,
        from: const Rect.fromLTWH(0, 0, 100, 40),
        plan: const GlassIslandMatches(Rect.fromLTWH(120, 16, 20, 8)),
        shape: LiquidRoundedSuperellipse.capsule,
        animation: const RectAnimation.all(Spring.smooth),
        appearance: appearance,
      );
      motion.advance(0.1);
      final frame = motion.frame;
      expect(frame.rect!.left, greaterThan(0));
      expect(frame.scaleX, 1);
      expect(frame.opacity < 1, fades);
    }
  });

  test("a union's body carries its tint whole and mixes to a new one on its "
      'animation through a follow, a partner reaction and a turn back; '
      'materializing in, it carries it by presence squared', () {
    const blue = Color(0xFF0A84FF);
    const red = Color(0xFFFF453A);
    const shape = LiquidRoundedSuperellipse.capsule;
    const bounds = Rect.fromLTWH(0, 0, 120, 40);
    const animation = RectAnimation.all(Spring.smooth);
    final motion = GlassUnionMotion();
    motion.tintTo(0, blue);
    motion.follow(0, bounds);
    expect(motion.frameAt(0, shape).tint, blue);

    motion.tintTo(0, red, animation: Spring.smooth);
    motion.follow(
      0.05,
      bounds.shift(const Offset(10, 0)),
      animation: animation,
    );
    motion.react(0.05, box: bounds.size, anchor: bounds.center);
    final moving = motion.frameAt(0.1, shape);
    final mixed = Color.lerp(blue, red, springProgress(Spring.smooth, 0.1))!;
    expect(moving.tint!.r, moreOrLessEquals(mixed.r, epsilon: 1e-6));
    expect(moving.tint!.b, moreOrLessEquals(mixed.b, epsilon: 1e-6));

    motion.leave(
      0.1,
      plan: const GlassIslandMaterializes(),
      animation: animation,
      appearance: GlassIslandAppearance.standard,
    );
    motion.comeBack(
      0.15,
      appearance: GlassIslandAppearance.standard,
      animation: animation,
    );
    final back = motion.frameAt(0.25, shape);
    final p = back.opacity;
    expect(p, inExclusiveRange(0, 1));
    final tint = Color.lerp(blue, red, springProgress(Spring.smooth, 0.25))!;
    expect(back.tint!.r, moreOrLessEquals(tint.r, epsilon: 1e-6));
    expect(back.tint!.a, moreOrLessEquals(p * p, epsilon: 1e-6));

    final rest = motion.frameAt(3, shape).tint!;
    expect(rest.r, moreOrLessEquals(red.r, epsilon: 1e-6));
    expect(rest.g, moreOrLessEquals(red.g, epsilon: 1e-6));
    expect(rest.b, moreOrLessEquals(red.b, epsilon: 1e-6));
    expect(rest.a, moreOrLessEquals(1, epsilon: 1e-6));
  });

  test("an app's own variant is a value: its spring, hold and partner run "
      'the law, an island grows out of a partner as its appearance has it, '
      'and two alike are equal', () {
    const appearance = GlassIslandAppearance(
      partnerScale: 0.5,
      growth: 0.1,
      reach: 0.5,
      fadesMatches: false,
      blur: 4,
    );
    const variant = GlassContainerVariant(
      spring: Spring.smooth,
      minHold: 0.05,
      maxHold: 0.1,
      holdFactor: 1,
      appearance: appearance,
    );
    expect(
      variant,
      const GlassContainerVariant(
        spring: Spring.smooth,
        minHold: 0.05,
        maxHold: 0.1,
        holdFactor: 1,
        appearance: appearance,
        debugLabel: 'mine',
      ),
    );
    expect(variant, isNot(GlassContainerVariant.standard));
    expect(
      variant.matchPolicy.animation,
      const RectAnimation.all(Spring.smooth),
    );
    const screen = Size(402, 874);
    expect(variant.stagger(Offset.zero, screen), 0.05);
    expect(
      variant.stagger(const Offset(900, 0), screen),
      moreOrLessEquals(0.15),
    );

    GlassIslandPlan insert(GlassContainerVariant variant) =>
        GlassIslandLaw.insertion(
          _rest,
          transition: GlassIslandTransition.matched,
          hasId: true,
          others: const [_neighbour],
          spacing: 20,
          animates: true,
          traits: const MotionTraits(),
          staggers: true,
          container: screen,
          variant: variant,
        );
    final own = insert(variant) as GlassIslandMatches;
    final standard =
        insert(GlassContainerVariant.standard) as GlassIslandMatches;
    expect(own.partnerEnd, appearance.grownFrom(_rest, _neighbour));
    expect(own.partnerEnd, isNot(standard.partnerEnd));
    expect(
      own.delay,
      variant.stagger(GlassIslandLaw.matchOffset(_rest, _neighbour), screen),
    );
    final leaves = GlassIslandLaw.removal(
      _rest,
      transition: GlassIslandTransition.matched,
      hasId: true,
      others: const [_neighbour],
      spacing: 20,
      animates: true,
      traits: const MotionTraits(),
      variant: variant,
    );
    expect(
      (leaves as GlassIslandMatches).partnerEnd,
      appearance.grownFrom(_rest, _neighbour),
    );
  });
}
