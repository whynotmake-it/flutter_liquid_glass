@Tags(['composer'])
library;

import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show AxisDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/composer/glass_form.dart';
import 'package:liquid_glass_renderer/src/painting/frost_dissolve.dart';
import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_cause.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_effect.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/plan/band_look.dart';
import 'package:liquid_glass_renderer/src/plan/compile.dart';
import 'package:liquid_glass_renderer/src/plan/ledger.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/scenery.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';

const _screen = Rect.fromLTWH(0, 0, 411, 914);

final class _Scene implements PlanScenery {
  _Scene(this.sites);

  @override
  final List<WritableSiteFacts> sites;

  @override
  final DirtyLog dirty = DirtyLog();

  @override
  bool sitesAsBefore = true;

  int texturesBefore = -1;
  Rect textureAt = Rect.largest;
  int platformBefore = -1;
  int changedAt = 0;

  @override
  ReadLimit limitUnder(SiteFacts site) {
    if (site.order > platformBefore && platformBefore >= 0) {
      return ReadLimit.backdropOnly;
    }
    if (site.order > texturesBefore &&
        texturesBefore >= 0 &&
        site.ask.readsIn(textureAt)) {
      return ReadLimit.sceneOnly;
    }
    return ReadLimit.none;
  }

  @override
  String? whyLimited(SiteFacts site) => null;

  @override
  int lastChangedUnder(int order, Rect band, {PlanGround? ground}) => changedAt;

  final List<Rect> pictures = [];

  @override
  Iterable<Rect> leftOutOf(GlassRead read) => pictures.where(read.leavesOut);

  int saved = 0;

  @override
  int passesUnder(
    int order,
    Rect band, {
    required bool flat,
    PlanGround? ground,
  }) => saved;

  @override
  PlanGround? groundUnder(
    int order,
    Rect copied,
    Rect footprint, {
    required int glass,
    required Rect drawn,
  }) => switch (ground) {
    final ground? when ground.order < order && encloses(ground.shown, copied) =>
      ground,
    _ => null,
  };

  _Ground? ground;

  @override
  ReadSight sightOver(PlanGround ground, int order, Rect seen) =>
      ReadSight([changedAt], const [], const []);
}

final class _Ground implements PlanGround {
  const _Ground(this.order, this.shown);

  @override
  final int order;

  @override
  final Rect shown;

  @override
  bool get isPage => false;

  @override
  Rect? get clip => null;
}

FilterLook _look(int look, {bool frost = true}) => FilterLook(
  key: look,
  need: frost ? const FrostNeed(8, share: 2) : const PlainNeed(),
  glass: GlassLook(drawsBand: frost),
);

// Notes that every site of [scene] changed in [frame].
void _change(_Scene scene, int frame) {
  for (final site in scene.sites) {
    site.noteChange(frame, showsTexture: scene.texturesBefore >= 0);
  }
}

WritableSiteFacts _site(int order, Rect drawn, {int look = 0, int floor = -1}) {
  final site = WritableSiteFacts(Object())
    .._place(order: order)
    ..takeAsk(
      SiteAsk(
        drawn: drawn,
        reads: drawn.inflate(8),
        look: _look(look),
      ),
    )
    ..settleFloor(floor);
  return site;
}

// A site's ask with some of it replaced, as a test builds a scene.
extension on WritableSiteFacts {
  void _place({int? order, StateChain? state, Rect? clip}) => placeInWalk(
    order: order ?? this.order,
    index: index,
    state: state ?? this.state,
    clip: clip ?? this.clip,
  );

  SiteAsk _with({
    FilterLook? look,
    SiteRole? role,
    NoJoin? noJoin,
    bool? groupsBackdrop,
    LiquidGlassBackdropCause? backdropOnly,
  }) => SiteAsk(
    drawn: ask.drawn,
    reads: ask.reads,
    look: look ?? ask.look,
    role: role ?? ask.role,
    noJoin: noJoin ?? ask.noJoin,
    groupsBackdrop: groupsBackdrop ?? ask.groupsBackdrop,
    backdropOnly: backdropOnly ?? ask.backdropOnly,
  );
}

final class _Glass extends GlassSiteRole {
  const _Glass();
}

const _bandLook = BandLook(
  band: LiquidGlassFrostBand.soft(
    sigma: 2,
    edge: AxisDirection.up,
    fadeColor: Color(0x00000000),
    fadeStart: 0,
  ),
  dissolve: FrostDissolve(0, 0),
  shown: Rect.fromLTWH(0, 0, 411, 100),
  devicePixelRatio: 1,
);

int _newImages(GlassPlan plan) => plan.reads
    .where((read) => read.source == const ImageRead(held: false))
    .length;

/// A row of [count] buttons, each 44 lp, in paint order from [order].
List<WritableSiteFacts> _row(int count, {int order = 0, double top = 100}) => [
  for (var i = 0; i < count; i++)
    _site(order + i * 2, Rect.fromLTWH(8 + i * 52.0, top, 44, 44)),
];

// A random frame: lists of controls, cards under them that split groups,
// chrome, overlays that stack over what lies under them.
_Scene _generated(int seed) {
  final random = Random(seed);
  final sites = <WritableSiteFacts>[];
  var order = 0;
  final looks = 1 + random.nextInt(6);
  final cards = random.nextInt(6);
  final controls = random.nextInt(40);
  for (var i = 0; i < controls; i++) {
    final card = cards == 0 ? 0 : i * cards ~/ max(controls, 1);
    final rect = Rect.fromLTWH(
      random.nextDouble() * 350,
      random.nextDouble() * 850,
      20 + random.nextDouble() * 60,
      20 + random.nextDouble() * 40,
    );
    final floor = cards == 0 ? -1 : order - 1 - (i % 3 == 0 ? 0 : 3);
    sites.add(_site(order, rect, look: random.nextInt(looks), floor: floor));
    order += 2 + card % 2;
    if (random.nextInt(9) == 0) {
      sites.last.takeAsk(sites.last._with(noJoin: NoJoin.field));
    }
    if (random.nextInt(40) == 0) {
      sites.last.takeAsk(
        sites.last._with(backdropOnly: LiquidGlassBackdropCause.turned),
      );
    }
    if (random.nextInt(30) == 0) sites.last.takeAsk(SiteAsk.none);
  }
  for (var i = 0; i < random.nextInt(3); i++) {
    final depth = i * 90.0;
    sites.add(_site(order, Rect.fromLTWH(depth, 700 - depth, 300, 200)));
    order += 2;
  }
  final scene = _Scene(sites);
  if (random.nextInt(4) == 0) scene.texturesBefore = 0;
  if (random.nextInt(8) == 0) scene.platformBefore = 0;
  return scene;
}

PlanBasis _basis({
  PlanPolicy policy = const PlanPolicy(),
  bool explain = false,
}) => PlanBasis(
  screen: _screen,
  devicePixelRatio: 2.625,
  policy: policy,
  explain: explain,
);

GlassPlan _plan(
  PlanScenery scene, {
  PlanBasis? basis,
  PlanLedger? ledger,
  int frame = 100,
}) {
  final used = ledger ?? PlanLedger();
  final (plan, edits) = compilePlan(scene, used, basis ?? _basis(), frame);
  edits.applyTo(used, frame);
  return plan;
}

// What a read decided, to hold a kept plan against one planned anew.
List<Object?> _decided(GlassRead read) => [
  read.lead,
  [for (final member in read.members) member],
  switch (read.source) {
    ImageRead(:final held) => 'image $held',
    final source => source.runtimeType,
  },
  read.changed,
  read.nesting,
  read.passesUnder,
  switch (read.source) {
    SceneRead(:final wait) => wait,
    _ => null,
  },
  if (read.source is! BackdropRead) ...[
    read.layout.room,
    read.layout.share,
    read.layout.reads,
  ],
];

Object _remembered(PlanLedger ledger) => {
  for (final MapEntry(:key, value: memo) in ledger.reads.entries)
    key: [
      memo.changedAt,
      memo.misses,
      memo.boughtAt,
      memo.boughtEarly,
      memo.seenAt,
      memo.nested,
      memo.lastFootprint,
      memo.layout?.room,
      memo.fresh,
      memo.stale,
    ],
};

void main() {
  test('a flat copy leaves out only what every glass that blurs hides', () {
    expect(GlassRead.flatBlur, lessThan(minBlurSigma));
  });

  group('joining', () {
    test('equal glass in a row shares one read', () {
      final plan = _plan(_Scene(_row(6)));
      expect(plan.reads, hasLength(1));
      expect(plan.reads.single.members, hasLength(6));
      expect(plan.fates.first, isA<LeadFate>());
      expect(plan.fates.skip(1), everyElement(isA<FollowFate>()));
    });

    test('glass between the shapes of the glass below lies beside it', () {
      List<GlassRead> readsWith(Rect between) => _plan(
        _Scene([
          _site(0, const Rect.fromLTWH(8, 100, 300, 44))..takeAsk(
            SiteAsk(
              drawn: const Rect.fromLTWH(8, 100, 300, 44),
              reads: const Rect.fromLTWH(0, 92, 316, 60),
              look: _look(0),
              parts: const [
                Rect.fromLTWH(8, 100, 44, 44),
                Rect.fromLTWH(264, 100, 44, 44),
              ],
            ),
          ),
          _site(2, between, look: 1),
        ]),
      ).reads;

      expect(
        readsWith(const Rect.fromLTWH(100, 100, 100, 44)).last.nested,
        isEmpty,
      );
      expect(
        readsWith(const Rect.fromLTWH(40, 100, 100, 44)).last.nested,
        hasLength(1),
      );
    });

    test('says why glass stays apart when asked', () {
      final sites = _row(3);
      sites[1].settleFloor(sites[0].order + 1);
      sites[2].takeAsk(sites[2]._with(noJoin: NoJoin.field));
      final (plan, _) = compilePlan(
        _Scene(sites),
        PlanLedger(),
        _basis(explain: true),
        100,
      );
      expect(plan.notes, hasLength(2));
      expect(plan.notes.first, endsWith('painted over after its lead'));
      expect(plan.notes.last, endsWith('never joins: field'));
    });

    test('notes the reason the decision kept glass out by', () {
      List<String> notesOf(
        List<WritableSiteFacts> sites, {
        int maxShapes = 32,
      }) {
        final (plan, _) = compilePlan(
          _Scene(sites),
          PlanLedger(),
          _basis(policy: PlanPolicy(maxShapes: maxShapes), explain: true),
          100,
        );
        return plan.notes;
      }

      const imageRead = BlurredImage(4, 4);
      FilterLook readsImage(int look) => FilterLook(
        key: look,
        need: const PlainNeed(),
        imageRead: imageRead,
      );

      final ownImage = _row(2);
      ownImage[1].takeAsk(ownImage[1]._with(look: readsImage(0)));
      expect(notesOf(ownImage).single, endsWith('never joins: reads an image'));

      final leadImageOnly = _row(2);
      leadImageOnly[0].takeAsk(leadImageOnly[0]._with(look: readsImage(0)));
      expect(notesOf(leadImageOnly), [
        endsWith('never joins: reads an image'),
        endsWith('its lead reads an image'),
      ]);

      final looks = _row(2);
      looks[1].takeAsk(looks[1]._with(look: _look(1)));
      expect(notesOf(looks).single, endsWith('other look'));

      expect(
        notesOf(_row(2), maxShapes: 1).single,
        endsWith('shared atlas is full'),
      );
    });

    test('says why glass reads the backdrop alone, cause by cause', () {
      final (off, _) = compilePlan(
        _Scene(_row(2)),
        PlanLedger(),
        const PlanBasis(
          screen: _screen,
          devicePixelRatio: 2.625,
          copies: false,
          explain: true,
        ),
        100,
      );
      expect(off.notes, [
        endsWith('never joins: copies are off'),
        endsWith('never joins: copies are off'),
      ]);
    });

    test('decides the same whether or not it says why', () {
      for (var seed = 0; seed < 500; seed++) {
        final quiet = _plan(_generated(seed));
        final (told, _) = compilePlan(
          _generated(seed),
          PlanLedger(),
          _basis(explain: true),
          100,
        );
        expect(told.reads.length, quiet.reads.length, reason: 'seed $seed');
        for (var i = 0; i < quiet.fates.length; i++) {
          expect(
            told.fates[i].runtimeType,
            quiet.fates[i].runtimeType,
            reason: 'seed $seed',
          );
        }
      }
    });

    test('something painted under glass after the lead keeps it apart', () {
      final sites = _row(2);
      sites[1].settleFloor(sites[0].order + 1);
      expect(_plan(_Scene(sites)).reads, hasLength(2));
    });

    test('other looks and overlapping glass stay apart', () {
      final looks = _row(2);
      looks[1].takeAsk(looks[1]._with(look: _look(1)));
      expect(_plan(_Scene(looks)).reads, hasLength(2));
      final over = [
        _site(0, const Rect.fromLTWH(0, 0, 100, 100)),
        _site(2, const Rect.fromLTWH(50, 50, 100, 100)),
      ];
      final plan = _plan(_Scene(over));
      expect(plan.reads, hasLength(2));
      expect(plan.reads[1].nesting, 1);
    });

    test('a clip of the lead that would cut glass keeps it apart', () {
      final sites = _row(2);
      sites[0]._place(clip: const Rect.fromLTWH(0, 0, 60, 200));
      expect(_plan(_Scene(sites)).reads, hasLength(2));
    });

    test('a band joins the glass over it that can draw it', () {
      final band = _site(0, const Rect.fromLTWH(0, 0, 411, 100));
      void bandNeeds(CopyNeed need) => band.takeAsk(
        SiteAsk(
          drawn: band.ask.drawn,
          reads: band.ask.reads,
          look: FilterLook(key: null, need: need),
          role: const BandSiteRole(_bandLook),
        ),
      );
      bandNeeds(
        const LevelNeed(
          CopyLevels(least: 0.7, most: 2.9, margin: 0),
          share: 2,
        ),
      );
      final glass = _site(2, const Rect.fromLTWH(8, 50, 44, 44));
      glass.takeAsk(
        glass._with(
          look: const FilterLook(
            key: 'a',
            need: FrostNeed(2, share: 2),
            glass: GlassLook(drawsBand: true),
          ),
        ),
      );
      final beside = _site(4, const Rect.fromLTWH(8, 110, 44, 44));
      beside.takeAsk(beside._with(look: glass.ask.look));
      final joined = _plan(_Scene([band, glass])).reads;
      expect(joined, hasLength(1));
      expect(
        joined.single.layout.levels,
        const CopyLevels(least: 0.7, most: 2.9, margin: 0),
        reason: 'the copy carries the levels the band blurs from',
      );
      expect(_plan(_Scene([band, beside])).reads, hasLength(2));
      bandNeeds(const PlainNeed(share: 2));
      expect(
        _plan(_Scene([band, glass])).reads,
        hasLength(2),
        reason: 'a band whose copy holds its frost has no levels to draw from',
      );
    });

    test('glass that fills of its own joins a band only from inside it', () {
      final band = _site(0, const Rect.fromLTWH(0, 0, 411, 79));
      void bandFills(double fill) => band.takeAsk(
        SiteAsk(
          drawn: band.ask.drawn,
          reads: band.ask.reads,
          look: FilterLook(
            key: null,
            need: LevelNeed(
              CopyLevels(least: 1, most: 3.8, bandFill: fill, margin: 0),
              share: 2,
            ),
          ),
          role: const BandSiteRole(_bandLook),
        ),
      );
      WritableSiteFacts glassAt(Rect drawn, {required double fill}) {
        final glass = _site(2, drawn);
        glass.takeAsk(
          glass._with(
            look: FilterLook(
              key: fill,
              need: LevelNeed(CopyLevels(fill: fill), share: 2),
              glass: const GlassLook(drawsBand: true),
            ),
          ),
        );
        return glass;
      }

      const inside = Rect.fromLTWH(348, 20, 52, 52);
      const across = Rect.fromLTWH(348, 40, 52, 52);
      for (final fill in [30.2, 0.0]) {
        bandFills(fill);
        final joined = _plan(
          _Scene([band, glassAt(inside, fill: 15.5)]),
        ).reads;
        expect(joined, hasLength(1), reason: 'band fill $fill');
        expect(
          joined.single.layout.levels,
          CopyLevels(least: 1, most: 3.8, fill: 15.5, bandFill: fill),
          reason: 'the copy carries the fill of each',
        );
        expect(
          _plan(_Scene([band, glassAt(across, fill: 15.5)])).reads,
          hasLength(2),
          reason: 'band fill $fill',
        );
        expect(
          _plan(
            _Scene([band, glassAt(inside.translate(0, -24), fill: 15.5)]),
          ).reads,
          hasLength(1),
          reason: 'glass past the screen draws nothing there',
        );
      }
      expect(
        _plan(_Scene([band, glassAt(across, fill: 0)])).reads,
        hasLength(1),
        reason:
            'glass that fills nothing draws a band that fills nothing '
            'from anywhere over it',
      );
    });

    test('scaled glass joins a band alone, and no other glass', () {
      final band = _site(0, const Rect.fromLTWH(0, 0, 411, 79));
      band.takeAsk(
        SiteAsk(
          drawn: band.ask.drawn,
          reads: band.ask.reads,
          look: const FilterLook(
            key: null,
            need: LevelNeed(
              CopyLevels(least: 1, most: 3.8, margin: 0),
              share: 2,
            ),
          ),
          role: const BandSiteRole(_bandLook),
        ),
      );
      WritableSiteFacts glass(int order, double left, {bool scaled = false}) {
        final site = _site(order, Rect.fromLTWH(left, 20, 52, 52));
        return site..takeAsk(
          site._with(
            look: const FilterLook(
              key: 'a',
              need: LevelNeed(CopyLevels(fill: 15.5), share: 2),
              glass: GlassLook(drawsBand: true),
            ),
            noJoin: scaled ? NoJoin.scaled : null,
          ),
        );
      }

      List<int> members(List<WritableSiteFacts> sites) => [
        for (final read in _plan(_Scene(sites)).reads) read.members.length,
      ];
      expect(members([band, glass(2, 8, scaled: true)]), [2]);
      expect(members([band, glass(2, 8), glass(4, 348)]), [3]);
      expect(
        members([band, glass(2, 8, scaled: true), glass(4, 348)]),
        [2, 1],
      );
      expect(
        members([band, glass(2, 8), glass(4, 348, scaled: true)]),
        [2, 1],
      );
      expect(
        members([glass(2, 8), glass(4, 68, scaled: true)]),
        [1, 1],
        reason: 'without a band there is nothing it could join',
      );
    });

    test('glass stays over the glass it overlaps', () {
      final low = _site(0, const Rect.fromLTWH(0, 0, 100, 100));
      final other = _site(2, const Rect.fromLTWH(200, 0, 100, 100));
      other.takeAsk(
        other._with(
          look: const FilterLook(key: 'other', need: PlainNeed()),
        ),
      );
      final top = _site(4, const Rect.fromLTWH(250, 50, 20, 20));
      top.takeAsk(top._with(look: low.ask.look));
      top.settleFloor(-1);
      expect(_plan(_Scene([low, other, top])).reads, hasLength(3));
    });

    test('a copy of few pixels still holds the glass under it', () {
      final low = _site(0, const Rect.fromLTWH(0, 0, 100, 100));
      final top = _site(2, const Rect.fromLTWH(20, 20, 300, 60));
      top.takeAsk(
        top._with(
          look: const FilterLook(
            key: 'thick',
            need: FrostNeed(20, share: 4),
          ),
        ),
      );
      top.settleFloor(-1);
      final plan = _plan(_Scene([low, top]));
      expect(plan.reads, hasLength(2));
      expect(plan.reads[1].nested, [plan.reads[0]]);
    });

    test('glass whose clip keeps it beside the glass over it is not held', () {
      final low = _site(0, const Rect.fromLTWH(0, 0, 400, 60))
        .._place(clip: const Rect.fromLTWH(200, 0, 200, 60));
      final top = _site(2, const Rect.fromLTWH(20, 10, 160, 40));
      top.takeAsk(
        top._with(
          look: const FilterLook(
            key: 'thick',
            need: FrostNeed(20, share: 4),
          ),
        ),
      );
      top.settleFloor(-1);
      final plan = _plan(_Scene([low, top]));
      expect(plan.reads, hasLength(2));
      expect(plan.reads[1].nested, isEmpty);
      low._place(clip: const Rect.fromLTWH(100, 0, 300, 60));
      final held = _plan(_Scene([low, top]));
      expect(held.reads[1].nested, [held.reads[0]]);
    });

    test('chrome at both ends of the screen does not share a whole screen', () {
      final top = _site(0, const Rect.fromLTWH(8, 40, 395, 60));
      final bottom = _site(2, const Rect.fromLTWH(8, 830, 395, 60));
      expect(_plan(_Scene([top, bottom])).reads, hasLength(2));
    });
  });

  group('holding', () {
    test('a plan stands for, or is kept for, only the sites it planned', () {
      final scene = _Scene(_row(2));
      final ledger = PlanLedger();
      final basis = _basis();
      final (last, edits) = compilePlan(scene, ledger, basis, 100);
      edits.applyTo(ledger, 100);
      expect(planStands(last, scene, basis, 101), isTrue);
      scene.sitesAsBefore = false;
      expect(planStands(last, scene, basis, 101), isFalse);
      expect(keepPlan(last, scene, ledger, basis, 101), isNull);
    });

    PlanLedger still(PlanScenery scene, int frames) {
      final ledger = PlanLedger();
      for (var frame = 1; frame <= frames; frame++) {
        _plan(scene, ledger: ledger, frame: frame);
      }
      return ledger;
    }

    test('glass over what holds still buys one image and keeps it', () {
      final scene = _Scene(_row(1));
      final ledger = PlanLedger();
      var images = 0;
      for (var frame = 1; frame <= 60; frame++) {
        images += _newImages(_plan(scene, ledger: ledger, frame: frame));
      }
      expect(images, 1);
      final read = _plan(scene, ledger: ledger, frame: 61).reads.single;
      expect(read.source, isA<ImageRead>());
      expect((read.source as ImageRead).held, isTrue);
    });

    test('a read a test lets go of reads the scene, buys no image, and '
        'waits no longer for it', () {
      final scene = _Scene(_row(1));
      final ledger = PlanLedger();
      final basis = _basis(
        policy: PlanPolicy(forceSource: (_, _) => ReadForce.scene),
      );
      for (var frame = 1; frame <= 60; frame++) {
        final read = _plan(
          scene,
          ledger: ledger,
          basis: basis,
          frame: frame,
        ).reads.single;
        expect(
          read.source,
          isA<SceneRead>().having((source) => source.wait, 'wait', isNull),
        );
      }
      expect(ledger.reads.values.single.misses, 0);
    });

    test('a read a test forces to an image buys it in the frame its '
        'backdrop changed', () {
      final scene = _Scene(_row(1))..changedAt = 100;
      final basis = _basis(
        policy: PlanPolicy(forceSource: (_, _) => ReadForce.image),
      );
      expect(
        _plan(scene, basis: basis).reads.single.source,
        const ImageRead(held: false),
      );
    });

    test('an image of glass under a clip that cuts its copy in the frame is '
        'cut there too, and kept', () {
      final site = _site(0, const Rect.fromLTWH(20, 200, 200, 90))
        .._place(clip: const Rect.fromLTWH(0, 200, 400, 300));
      final scene = _Scene([site]);
      final ledger = PlanLedger();
      var images = 0;
      for (var frame = 1; frame <= 60; frame++) {
        images += _newImages(_plan(scene, ledger: ledger, frame: frame));
      }
      expect(images, 1);
      final read = _plan(scene, ledger: ledger, frame: 61).reads.single;
      expect(read.source, const ImageRead(held: true));
      final layout = read.layout;
      expect(layout.copyBounds.top, lessThan(200));
      expect(layout.imageRect!.top, layout.layerRect.top);
      expect(
        layout.imageRect!.bottom,
        greaterThanOrEqualTo(read.footprint.bottom),
      );
    });

    for (final (clipMoves, name) in const [
      (false, 'a clip that holds still'),
      (true, 'a clip moving with it'),
    ]) {
      test('glass moving under $name shows an image only where it holds what '
          'the copy in the frame would', () {
        final site = _site(0, const Rect.fromLTWH(20, 200, 200, 90));
        final scene = _Scene([site]);
        final ledger = PlanLedger();
        var imageFrames = 0;
        for (var frame = 1; frame <= 120; frame++) {
          final drawn = Rect.fromLTWH(20, 300.0 - frame, 200, 90);
          site
            ..takeAsk(
              SiteAsk(drawn: drawn, reads: drawn.inflate(8), look: _look(0)),
            )
            .._place(
              clip: clipMoves
                  ? Rect.fromLTWH(0, drawn.top, 400, 300)
                  : const Rect.fromLTWH(0, 220, 400, 400),
            );
          final read = _plan(scene, ledger: ledger, frame: frame).reads.single;
          if (read.source is! ImageRead) continue;
          imageFrames++;
          final layout = read.layout;
          expect(
            layout.imageRect!.top,
            layout.layerRect.top > layout.copyBounds.top
                ? layout.layerRect.top
                : lessThanOrEqualTo(layout.copyBounds.top),
            reason: 'frame $frame',
          );
        }
        // Where the clip holds still, the image is kept as the glass moves
        // through its room. Where it moves with the glass, each image cut at
        // it stands for one frame.
        expect(imageFrames, clipMoves ? lessThan(10) : greaterThan(100));
      });
    }

    FilterLook look(double blur, {ImageReadFilter? imageRead}) => FilterLook(
      key: 'glass',
      need: blur > 0
          ? LevelNeed(CopyLevels(least: blur, most: blur), share: 2)
          : const PlainNeed(share: 2),
      imageRead: imageRead,
    );

    test('glass whose read reaches past the screen keeps its image', () {
      final scene = _Scene([_site(0, const Rect.fromLTWH(-4, 200, 500, 90))]);
      final ledger = PlanLedger();
      for (var frame = 1; frame <= 60; frame++) {
        _plan(scene, ledger: ledger, frame: frame);
      }
      final read = _plan(scene, ledger: ledger, frame: 61).reads.single;
      expect(read.source, const ImageRead(held: true));
    });

    test('a held image goes when the levels drawn into it change', () {
      final site = _site(0, const Rect.fromLTWH(20, 200, 200, 90));
      site.takeAsk(site._with(look: look(4)));
      final scene = _Scene([site]);
      final ledger = PlanLedger();
      for (var frame = 1; frame <= 60; frame++) {
        _plan(scene, ledger: ledger, frame: frame);
      }
      final held = _plan(scene, ledger: ledger, frame: 61).reads.single;
      expect(held.source, const ImageRead(held: true));
      site.takeAsk(site._with(look: look(5)));
      final read = _plan(scene, ledger: ledger, frame: 62).reads.single;
      expect(read.changed, isTrue);
      expect(read.source, isA<SceneRead>());
    });

    test('a held image goes when the filter baked into it changes', () {
      final site = _site(0, const Rect.fromLTWH(20, 200, 200, 90));
      site.takeAsk(
        site._with(
          look: look(0, imageRead: const BlurredImage(4, 4)),
        ),
      );
      final scene = _Scene([site]);
      final ledger = PlanLedger();
      _plan(scene, ledger: ledger, frame: 1);
      final held = _plan(scene, ledger: ledger, frame: 2).reads.single;
      expect(held.source, const ImageRead(held: true));
      site.takeAsk(
        site._with(
          look: look(0, imageRead: const BlurredImage(8, 8)),
        ),
      );
      final read = _plan(scene, ledger: ledger, frame: 3).reads.single;
      expect(read.source, const ImageRead(held: false));
    });

    test('a filter that reads an image over a texture reads the backdrop, '
        'and so does what lies over it', () {
      final filtered = _site(2, const Rect.fromLTWH(20, 200, 200, 90));
      filtered.takeAsk(
        filtered._with(
          look: look(0, imageRead: const BlurredImage(4, 4)),
        ),
      );
      final over = _site(4, const Rect.fromLTWH(20, 200, 200, 90));
      final scene = _Scene([filtered, over])..texturesBefore = 1;
      final plan = _plan(scene, frame: 1);
      expect(plan.reads.first.source, isA<BackdropRead>());
      expect(plan.reads.last.source, isA<BackdropRead>());
    });

    test('fading glass reads an image, or the backdrop over a texture', () {
      final site = _site(2, const Rect.fromLTWH(20, 200, 200, 90));
      final scene = _Scene([site])..changedAt = 100;
      expect(_plan(scene).reads.single.source, isA<SceneRead>());
      site._place(state: StateChain(StateChain.root, 128, fades: true));
      expect(_plan(scene).reads.single.source, const ImageRead(held: false));
      scene.texturesBefore = 1;
      expect(_plan(scene).reads.single.source, isA<BackdropRead>());
    });

    test('a menu over a page long still buys in its first frame', () {
      final scene = _Scene([_site(0, const Rect.fromLTWH(20, 200, 300, 400))]);
      final read = _plan(scene, frame: 500).reads.single;
      expect(read.source, isA<ImageRead>());
    });

    group('an image with room for glass that moved', () {
      late WritableSiteFacts site;
      late _Scene scene;
      late PlanLedger ledger;
      var frame = 0;

      GlassRead plan(double left) {
        final drawn = Rect.fromLTWH(left, 200, 120, 60);
        site.takeAsk(
          SiteAsk(drawn: drawn, reads: drawn.inflate(8), look: _look(0)),
        );
        return _plan(
          scene,
          basis: _basis(policy: const PlanPolicy(maxPasses: 0)),
          ledger: ledger,
          frame: ++frame,
        ).reads.single;
      }

      setUp(() {
        site = _site(5, Rect.zero);
        scene = _Scene([site]);
        ledger = PlanLedger();
        frame = 0;
        plan(140);
        final room = plan(144).layout.room!;
        expect(room.left, lessThan(130));
        expect(room.right, greaterThan(280));
      });

      test('is held as a change ends at what the glass reads', () {
        scene.dirty.add(0, const Rect.fromLTRB(0, 0, 136, 400));
        final read = plan(144);
        expect(read.source, const ImageRead(held: true));
        expect(read.changed, isFalse);
      });

      test('is held where the glass moves away from the change', () {
        scene.dirty.add(0, const Rect.fromLTRB(0, 0, 136, 400));
        plan(144);
        scene.dirty.clear();
        expect(plan(146).source, const ImageRead(held: true));
      });

      test('is drawn again once the glass reads where it changed', () {
        scene.dirty.add(0, const Rect.fromLTRB(0, 0, 136, 400));
        plan(144);
        scene.dirty.clear();
        plan(144);
        expect(plan(143).source, const ImageRead(held: false));
      });

      test('has all its room again once it is drawn again', () {
        scene.dirty.add(0, const Rect.fromLTRB(0, 0, 136, 400));
        plan(144);
        scene.dirty.clear();
        plan(143);
        expect(plan(142).source, const ImageRead(held: true));
      });

      test('is drawn again as what the glass reads changes', () {
        scene.dirty.add(0, const Rect.fromLTRB(0, 0, 137, 400));
        expect(plan(144).source, const ImageRead(held: false));
      });
    });

    test('what changed in the same frame is never served from an image', () {
      final scene = _Scene(_row(1));
      final ledger = still(scene, 60);
      scene.sites.first._place(order: 5);
      scene.dirty.add(1, const Rect.fromLTWH(0, 0, 100, 200));
      final read = _plan(scene, ledger: ledger, frame: 61).reads.single;
      expect(read.source, isA<SceneRead>());
      expect(read.changed, isTrue);
    });

    test('an image over a lower read that changed is never served', () {
      final lower = _site(0, const Rect.fromLTWH(0, 0, 100, 100));
      final upper = _site(4, const Rect.fromLTWH(50, 50, 100, 100));
      final scene = _Scene([lower, upper]);
      final ledger = still(scene, 60);
      scene.dirty.add(0, const Rect.fromLTWH(0, 0, 60, 60));
      lower._place(order: 1);
      final plan = _plan(scene, ledger: ledger, frame: 61);
      expect(plan.reads[1].source, isA<SceneRead>());
    });

    test('holds that do not pay make the next wait longer', () {
      final scene = _Scene(_row(1));
      scene.sites.first._place(order: 5);
      final ledger = PlanLedger();
      var frame = 0;
      int? firstNeed;
      int waitForImage() {
        var waited = 0;
        while (true) {
          frame++;
          waited++;
          final plan = _plan(scene, ledger: ledger, frame: frame);
          if (_newImages(plan) == 1) return waited;
          expect(waited, lessThan(2000));
        }
      }

      scene.dirty.add(0, const Rect.fromLTWH(0, 0, 100, 200));
      frame++;
      _plan(scene, ledger: ledger, frame: frame);
      for (var i = 0; i < 3; i++) {
        scene.dirty.clear();
        final waited = waitForImage();
        firstNeed ??= waited;
        scene.dirty.add(0, const Rect.fromLTWH(0, 0, 100, 200));
        frame++;
        _plan(scene, ledger: ledger, frame: frame);
      }
      scene.dirty.clear();
      expect(waitForImage(), greaterThan(firstNeed!));
    });

    test('an image the budget buys has room and losing it is no miss', () {
      final site = _site(0, Rect.zero);
      final ledger = PlanLedger();
      const policy = PlanPolicy(maxPasses: 0);
      GlassRead frame(int frame, double left) {
        final drawn = Rect.fromLTWH(left, 200, 120, 60);
        site.takeAsk(
          SiteAsk(
            drawn: drawn,
            reads: drawn.inflate(8),
            look: _look(0),
          ),
        );
        return _plan(
          _Scene([site]),
          basis: _basis(policy: policy),
          ledger: ledger,
          frame: frame,
        ).reads.single;
      }

      frame(1, 40);
      // Moving out of a room as wide as its band, the image goes.
      expect(frame(2, 44).source, const ImageRead(held: false));
      expect(ledger.reads.values.single.misses, 0);
      // The image bought then takes room for the glass that moves.
      expect(frame(3, 48).source, const ImageRead(held: true));
      expect(ledger.reads.values.single.misses, 0);
    });

    test('over content that changes by itself nothing holds', () {
      final scene = _Scene(_row(1));
      scene.sites.first._place(order: 5);
      scene.texturesBefore = 0;
      final ledger = PlanLedger();
      for (var frame = 1; frame <= 60; frame++) {
        scene.dirty.clear();
        scene.dirty.add(0, _screen);
        final read = _plan(scene, ledger: ledger, frame: frame).reads.single;
        expect(read.source, isA<SceneRead>());
      }
    });
  });

  group('live groups', () {
    // Different looks keep the reads apart, so each one is a read of its own.
    _Scene live(List<WritableSiteFacts> sites) {
      final scene = _Scene(sites)..platformBefore = 0;
      return scene;
    }

    List<WritableSiteFacts> pair({double gap = 200}) => [
      _site(1, const Rect.fromLTWH(8, 100, 44, 44)),
      _site(3, Rect.fromLTWH(8 + gap, 100, 44, 44), look: 1),
    ];

    test('glass side by side shares one backdrop grab', () {
      final plan = _plan(live(pair()));
      expect(plan.reads, hasLength(2));
      expect(plan.reads.every((read) => read.source is BackdropRead), isTrue);
      expect(_groupOf(plan.reads.first), isNotNull);
      expect(_groupOf(plan.reads.last), _groupOf(plan.reads.first));
    });

    test('keeps a read apart when something paints under it', () {
      final sites = pair();
      sites.last.settleFloor(2);
      final plan = _plan(live(sites));
      expect(plan.reads.map(_groupOf), [null, null]);
    });

    test('keeps a read apart when it reads what the last one drew', () {
      final plan = _plan(live(pair(gap: 30)));
      expect(plan.reads.map(_groupOf), [null, null]);
    });

    test('keeps a read apart under another clip', () {
      final sites = pair();
      sites.last._place(state: StateChain(StateChain.root, 'clip'));
      final plan = _plan(live(sites));
      expect(plan.reads.map(_groupOf), [null, null]);
    });

    test('leaves out glass that has no geometry', () {
      final sites = pair();
      sites.last.takeAsk(
        sites.last._with(noJoin: NoJoin.noGeometry, groupsBackdrop: false),
      );
      final plan = _plan(live(sites));
      expect(plan.reads.map(_groupOf), [null, null]);
    });

    test('numbers runs apart', () {
      final sites = [
        ...pair(),
        _site(5, const Rect.fromLTWH(8, 300, 44, 44), look: 2, floor: 4),
        _site(7, const Rect.fromLTWH(208, 300, 44, 44), look: 3, floor: 4),
      ];
      final plan = _plan(live(sites));
      final groups = [for (final read in plan.reads) _groupOf(read)];
      expect(groups, [0, 0, 1, 1]);
    });

    test('never groups a read that uses a scene copy or an image', () {
      final plan = _plan(_Scene(pair()));
      expect(
        plan.reads.map(_groupOf),
        everyElement(isNull),
      );
    });
  });

  group('every generated frame', () {
    const seeds = 3000;

    test('stays under the bound unless a read can not use an image', () {
      for (var seed = 0; seed < seeds; seed++) {
        final scene = _generated(seed);
        final plan = _plan(scene);
        if (plan.issuedPasses <= const PlanPolicy().maxPasses) continue;
        final stuck = plan.reads.where((read) => read.source is! ImageRead);
        for (final read in stuck) {
          expect(
            read.limit != ReadLimit.none || read.source is BackdropRead,
            isTrue,
            reason:
                'seed $seed left ${plan.issuedPasses} targets on a read '
                'that could use an image',
          );
        }
      }
    });

    test('never holds a texture in an image, through other glass neither', () {
      var images = 0;
      var through = 0;
      for (var seed = 0; seed < seeds; seed++) {
        final random = Random(seed);
        final scene = _generated(seed)
          ..platformBefore = -1
          ..texturesBefore = 0
          ..textureAt = Rect.fromLTWH(
            random.nextDouble() * 300,
            random.nextDouble() * 800,
            100,
            100,
          );
        final sites = scene.sites;
        final fading = StateChain(StateChain.root, 0.5, fades: true);
        for (final site in sites) {
          if (random.nextInt(4) == 0) site._place(state: fading);
        }
        final shows = <WritableSiteFacts>{};
        for (final (at, site) in sites.indexed) {
          final over = scene.limitUnder(site) != ReadLimit.none;
          if (over ||
              sites
                  .take(at)
                  .any(
                    (other) =>
                        shows.contains(other) &&
                        other.ask.paintsWhere(site.ask),
                  )) {
            shows.add(site);
            if (!over) through++;
          }
        }
        for (final read in _plan(scene).reads) {
          if (read.source is! ImageRead) continue;
          images++;
          expect(
            read.members.any(shows.contains),
            isFalse,
            reason: 'seed $seed',
          );
        }
      }
      expect(images, greaterThan(100));
      expect(through, greaterThan(100));
    });

    test('holds a settings card of twelve rows to the bound', () {
      final rows = [
        for (var i = 0; i < 12; i++)
          _site(
            i * 2,
            Rect.fromLTWH(8, 60 + i * 60.0, 44, 44),
            floor: i * 2 - 1,
          ),
      ];
      final plan = _plan(_Scene(rows));
      expect(plan.reads, hasLength(12));
      expect(
        plan.issuedPasses,
        lessThanOrEqualTo(const PlanPolicy().maxPasses),
      );
    });

    test('comes out the same twice', () {
      for (var seed = 0; seed < seeds; seed++) {
        final scene = _generated(seed);
        final a = _plan(scene);
        final b = _plan(scene);
        expect(b.reads.length, a.reads.length, reason: 'seed $seed');
        expect(b.issuedPasses, a.issuedPasses, reason: 'seed $seed');
        for (var i = 0; i < a.reads.length; i++) {
          expect(
            b.reads[i].members.length,
            a.reads[i].members.length,
            reason: 'seed $seed',
          );
        }
      }
    });

    test('keeps a plan over what changed under it as it would plan anew', () {
      var kept = 0;
      var planned = 0;
      var parted = 0;
      for (var seed = 0; seed < 600; seed++) {
        final random = Random(seed);
        final scene = _generated(seed)..changedAt = 100;
        final keeping = PlanLedger();
        final fresh = PlanLedger();
        var basis = _basis();
        var plan = _plan(scene, ledger: keeping);
        _plan(scene, ledger: fresh);
        // Something that plays all along, beside glass that stands.
        final plays = seed.isEven;
        final strip = random.nextBool()
            ? Rect.fromLTWH(0, random.nextDouble() * 800, 411, 90)
            : Rect.fromLTWH(
                random.nextDouble() * 380,
                random.nextDouble() * 800,
                30,
                30,
              );
        for (var frame = 101; frame < 160; frame++) {
          scene.dirty.clear();
          if (plays) scene.dirty.add(0, strip);
          if (scene.texturesBefore >= 0) {
            scene.dirty.add(scene.texturesBefore, scene.textureAt);
          }
          if (random.nextInt(plays ? 20 : 3) > 0 != plays) {
            scene.dirty.add(
              random.nextInt(90),
              Rect.fromLTWH(
                0,
                random.nextDouble() * 900,
                411,
                10 + random.nextDouble() * 200,
              ),
            );
          }
          scene.sitesAsBefore = true;
          for (final site in scene.sites) {
            if (scene.dirty
                    .under(site.order, site.ask.reads)
                    .any(site.ask.readsIn) &&
                site.noteChange(
                  frame,
                  showsTexture: scene.texturesBefore >= 0,
                )) {
              scene.sitesAsBefore = false;
            }
          }
          if (plan.reads.any(
            (read) => read.members.any(
              (member) => SiteFacts.outOfStep(read.lead, member),
            ),
          )) {
            parted++;
          }
          PlanBasis changed({
            Rect? screen,
            double? devicePixelRatio,
            PlanPolicy? policy,
            bool? copies,
            bool? explain,
          }) => PlanBasis(
            screen: screen ?? basis.screen,
            devicePixelRatio: devicePixelRatio ?? basis.devicePixelRatio,
            policy: policy ?? basis.policy,
            copies: copies ?? basis.copies,
            explain: explain ?? basis.explain,
          );
          if (random.nextInt(12) == 0) {
            scene.ground = scene.ground == null
                ? _Ground(
                    random.nextInt(90),
                    random.nextBool()
                        ? _screen
                        : Rect.fromLTWH(0, random.nextDouble() * 600, 411, 400),
                  )
                : null;
          }
          switch (random.nextInt(20)) {
            case 0:
              basis = changed(
                devicePixelRatio: basis.devicePixelRatio == 2.625 ? 3 : 2.625,
              );
            case 1:
              basis = changed(
                screen: basis.screen == _screen
                    ? _screen.topLeft & const Size(411, 500)
                    : _screen,
              );
            case 2:
              basis = changed(
                policy: PlanPolicy(
                  maxPasses: basis.policy.maxPasses == 24 ? 4 : 24,
                ),
              );
            case 3:
              basis = changed(copies: !basis.copies);
            case 6:
              basis = changed(explain: !basis.explain);
            case 4:
              scene
                ..texturesBefore = scene.texturesBefore < 0
                    ? random.nextInt(60)
                    : -1
                ..textureAt = random.nextBool() ? strip : Rect.largest;
            case 5:
              scene.saved = 1 - scene.saved;
          }
          final anew = _plan(
            scene,
            basis: basis,
            ledger: fresh,
            frame: frame,
          );
          final reason = 'seed $seed frame $frame';
          if (keepPlan(plan, scene, keeping, basis, frame) case (
            final again,
            final edits,
          )) {
            kept++;
            edits.applyTo(keeping, frame);
            expect(
              [for (final read in again.reads) _decided(read)],
              [for (final read in anew.reads) _decided(read)],
              reason: reason,
            );
            expect(again.issuedPasses, anew.issuedPasses, reason: reason);
            expect(again.dueAt, anew.dueAt, reason: reason);
            expect(again.basis.explain, basis.explain, reason: reason);
            plan = again;
          } else {
            planned++;
            plan = _plan(scene, basis: basis, ledger: keeping, frame: frame);
          }
          expect(_remembered(keeping), _remembered(fresh), reason: reason);
        }
      }
      expect(kept, greaterThan(planned));
      expect(parted, greaterThan(20));
    });

    test('holds nothing that changed where its glass reads', () {
      var held = 0;
      var heldBeside = 0;
      for (var seed = 0; seed < 400; seed++) {
        final random = Random(seed);
        Rect slot() => Rect.fromLTWH(
          random.nextInt(6) * 60.0 + 4,
          100 + random.nextInt(2) * 60.0,
          44,
          44,
        );
        void lay(WritableSiteFacts site) {
          final at = slot();
          final apart = random.nextInt(3) == 0;
          final drawn = apart ? at.expandToInclude(slot()) : at;
          site.takeAsk(
            SiteAsk(
              drawn: drawn,
              reads: drawn.inflate(8),
              look: _look(0),
              parts: apart
                  ? [
                      drawn.topLeft & at.size,
                      drawn.bottomRight - const Offset(44, 44) & at.size,
                    ]
                  : const [],
            ),
          );
        }

        final sites = [
          for (var i = 0; i < 3; i++) _site(10 + i, Rect.zero),
        ];
        final scene = _Scene(sites..forEach(lay));
        final ledger = PlanLedger();
        GlassPlan? plan;
        final since = Map<Object, List<Rect>>.identity();
        for (var frame = 100; frame < 160; frame++) {
          final moved = random.nextInt(8) == 0;
          if (moved) lay(sites[random.nextInt(3)]);
          final spots = [
            for (var i = random.nextInt(3); i > 0; i--)
              slot().topLeft + const Offset(10, 10) & const Size(24, 24),
          ];
          final dirty = scene.dirty..clear();
          for (final spot in spots) {
            dirty.add(0, spot);
          }
          scene.sitesAsBefore = !moved;
          final last = plan;
          final (now, edits) =
              (last == null
                  ? null
                  : keepPlan(last, scene, ledger, _basis(), frame)) ??
              compilePlan(scene, ledger, _basis(), frame);
          edits.applyTo(ledger, frame);
          plan = now;
          for (final read in now.reads) {
            final id = read.lead.id;
            if (read.source != const ImageRead(held: true)) {
              since[id] = [];
              continue;
            }
            held++;
            final changed = since[id]!..addAll(spots);
            if (changed.any((spot) => meets(spot, read.footprint))) {
              heldBeside++;
            }
            expect(
              changed.any(read.readsIn),
              isFalse,
              reason: 'seed $seed frame $frame',
            );
          }
        }
      }
      expect(held, greaterThan(1000));
      expect(heldBeside, greaterThan(100));
    });

    test(
      'plans anew once a ground hides glass that reads the backdrop, '
      'or hides it no more',
      () {
        final below = _site(0, const Rect.fromLTWH(20, 20, 200, 100));
        below.takeAsk(
          below._with(backdropOnly: LiquidGlassBackdropCause.turned),
        );
        final above = _site(4, const Rect.fromLTWH(40, 40, 100, 40));
        final scene = _Scene([below, above]);
        final ledger = PlanLedger();
        for (final (frame, ground) in [
          (100, null),
          (110, const _Ground(2, _screen)),
          (120, null),
        ]) {
          scene.ground = ground;
          final plan = _plan(scene, ledger: ledger, frame: frame);
          expect(
            plan.reads.last.source is BackdropRead,
            ground == null,
            reason: '$frame',
          );
          expect(
            keepPlan(plan, scene, ledger, _basis(), frame + 1),
            isNotNull,
            reason: '$frame',
          );
          scene.ground = ground == null ? const _Ground(2, _screen) : null;
          expect(
            keepPlan(plan, scene, ledger, _basis(), frame + 2),
            isNull,
            reason: '$frame',
          );
        }
      },
    );

    test('an image notes what it leaves out between its glass, and holds '
        'nothing else that may change there', () {
      final left = _site(1, const Rect.fromLTWH(20, 100, 44, 44));
      final right = _site(4, const Rect.fromLTWH(200, 100, 44, 44));
      final scene = _Scene([left, right])
        ..pictures.addAll(const [
          Rect.fromLTWH(0, 0, 411, 914),
          Rect.fromLTWH(110, 110, 30, 30),
        ]);
      final ledger = PlanLedger();
      GlassPlan? plan;
      var frame = 100;
      ReadSource show({Rect? changes, Rect? moves}) {
        frame++;
        scene.dirty.clear();
        if (changes != null) scene.dirty.add(0, changes);
        if (moves != null) {
          left.takeAsk(
            SiteAsk(drawn: moves, reads: moves.inflate(8), look: _look(0)),
          );
        }
        scene.sitesAsBefore = moves == null;
        final last = plan;
        final (now, edits) =
            (last == null
                ? null
                : keepPlan(last, scene, ledger, _basis(), frame)) ??
            compilePlan(scene, ledger, _basis(), frame);
        edits.applyTo(ledger, frame);
        plan = now;
        return now.reads.single.source;
      }

      void hold() {
        for (var i = 0; i < 40; i++) {
          show();
        }
        expect(show(), const ImageRead(held: true));
      }

      hold();
      expect(ledger.reads[left.id]!.stale, const [
        Rect.fromLTWH(110, 110, 30, 30),
      ]);
      const gap = Rect.fromLTWH(150, 110, 20, 20);
      expect(show(changes: gap), const ImageRead(held: true));

      expect(
        show(moves: const Rect.fromLTWH(24, 100, 44, 44)),
        const ImageRead(held: true),
      );
      expect(show(changes: gap), isA<SceneRead>());

      hold();
      expect(
        show(moves: const Rect.fromLTWH(70, 100, 44, 44)),
        isA<SceneRead>(),
      );
    });

    test('an image notes what it leaves out as its glass comes back to it', () {
      const badge = Rect.fromLTWH(110, 110, 30, 30);
      final left = _site(1, const Rect.fromLTWH(20, 100, 44, 44));
      final shown = left.ask;
      final scene = _Scene([
        left,
        _site(4, const Rect.fromLTWH(200, 100, 44, 44)),
      ]);
      final ledger = PlanLedger();
      var frame = 100;
      ReadSource? show() {
        final plan = _plan(scene, ledger: ledger, frame: ++frame);
        return plan.reads
            .where((read) => read.lead == left)
            .firstOrNull
            ?.source;
      }

      for (var i = 0; i < 40; i++) {
        show();
      }
      expect(show(), const ImageRead(held: true));

      left.takeAsk(SiteAsk.none);
      scene.pictures.add(badge);
      expect(show(), isNull);
      left.takeAsk(shown);
      if (show() case ImageRead(:final held)) {
        expect(held, isFalse);
        expect(ledger.reads[left.id]!.stale, const [badge]);
      }
    });

    test('glass that stands parts from glass over a texture, whatever that '
        'glass sees of it', () {
      final scene =
          _Scene([
              _site(1, const Rect.fromLTWH(20, 100, 200, 60)),
              _site(3, const Rect.fromLTWH(170, 110, 40, 40)),
              _site(5, const Rect.fromLTWH(240, 110, 40, 40)),
            ])
            ..texturesBefore = 0
            ..textureAt = const Rect.fromLTWH(20, 100, 40, 40);
      final ledger = PlanLedger();
      void expectApart(GlassPlan plan) {
        expect(plan.reads, hasLength(3));
        expect(plan.reads.last.limit, ReadLimit.none);
      }

      _change(scene, 10);
      expectApart(_plan(scene, ledger: ledger, frame: 10));
      _change(scene, 11);
      final early = _plan(scene, ledger: ledger, frame: 11);
      expect(early.reads.last.glassMembers, hasLength(2));
      expect(early.settles, isTrue);
      const parts = 11 + PlanPolicy.stepFrames;
      expect(keepPlan(early, scene, ledger, _basis(), parts - 1), isNotNull);
      expect(keepPlan(early, scene, ledger, _basis(), parts), isNull);
      expectApart(_plan(scene, ledger: ledger, frame: parts));
    });

    test('plans anew once a ground hides glass over a texture, or hides it no '
        'more', () {
      // The ground holds one of the two that share the read over it.
      const beside = _Ground(2, Rect.fromLTWH(60, 0, 351, 914));
      final scene =
          _Scene([
              _site(1, const Rect.fromLTWH(180, 200, 200, 100)),
              _site(4, const Rect.fromLTWH(200, 270, 100, 60)),
              _site(6, const Rect.fromLTWH(8, 270, 40, 60)),
            ])
            ..texturesBefore = 0
            ..textureAt = const Rect.fromLTWH(340, 200, 40, 40);
      _change(scene, 3);
      _change(scene, 4);
      final ledger = PlanLedger();
      for (final (frame, ground) in [(5, null), (10, beside), (15, null)]) {
        scene.ground = ground;
        final plan = _plan(scene, ledger: ledger, frame: frame);
        expect(plan.reads.last.glassMembers, hasLength(2));
        expect(
          plan.reads.last.limit,
          ground == null ? ReadLimit.sceneOnly : ReadLimit.none,
          reason: '$frame',
        );
        scene.ground = ground == null ? beside : null;
        expect(
          keepPlan(plan, scene, ledger, _basis(), frame + 1),
          isNull,
          reason: '$frame',
        );
      }
    });

    test('draws each read from the geometry of the glass it draws', () {
      const censuses = [
        ShapeCensus.one,
        ShapeCensus(shapes: 3),
        ShapeCensus(shapes: 1, field: true),
        ShapeCensus(shapes: 2, looks: true),
      ];
      for (var seed = 0; seed < seeds; seed++) {
        final scene = _generated(seed);
        for (final (i, site) in scene.sites.indexed) {
          if (site.ask.hidden) continue;
          final look = site.ask.look;
          site.takeAsk(
            site._with(
              role: const _Glass(),
              look: FilterLook(
                key: look.key,
                need: look.need,
                glass: GlassLook(
                  drawsBand: look.glass?.drawsBand ?? false,
                  census: censuses[(seed + i) % censuses.length],
                ),
              ),
            ),
          );
        }
        for (final read in _plan(scene).reads) {
          final glass = [
            for (final member in read.members) member.ask.look.glass!.census,
          ];
          expect(
            read.geometryKind,
            glass.length == 1
                ? geometryKindOf([glass.single])
                : const SharedAtlas(),
            reason: 'seed $seed',
          );
        }
      }
    });

    test('gives every site exactly one fate', () {
      for (var seed = 0; seed < seeds; seed++) {
        final scene = _generated(seed);
        final plan = _plan(scene);
        expect(plan.fates, hasLength(scene.sites.length));
        final inReads = plan.reads.fold(0, (n, r) => n + r.members.length);
        final hidden = plan.fates.whereType<HiddenFate>().length;
        expect(inReads + hidden, scene.sites.length, reason: 'seed $seed');
      }
    });

    test('moves by at most two targets when a trade is three times off', () {
      const base = PlanPolicy();
      final variants = <PlanPolicy>[
        for (final f in [1 / 3, 3.0]) ...[
          PlanPolicy(passPixels: base.passPixels * f),
          PlanPolicy(deadWeight: base.deadWeight * f),
          PlanPolicy(imagePasses: base.imagePasses * f),
        ],
      ];
      final moved = <int>[];
      for (var seed = 0; seed < 500; seed++) {
        final scene = _generated(seed);
        // Over a texture nothing can move to an image, and overlapping glass
        // doubles per level with no bound to hold it.
        if (scene.texturesBefore >= 0 || scene.platformBefore >= 0) continue;
        final targets = _plan(scene).issuedPasses;
        for (final policy in variants) {
          final other = _plan(
            _generated(seed),
            basis: _basis(policy: policy),
          );
          moved.add((other.issuedPasses - targets).abs());
        }
      }
      moved.sort();
      expect(moved[moved.length * 99 ~/ 100], lessThanOrEqualTo(2));
    });

    test('takes no more reads when disjoint glass of a look is added', () {
      final few = _row(3);
      final many = _row(7);
      expect(
        _plan(_Scene(many)).reads.length,
        _plan(_Scene(few)).reads.length,
      );
    });
  });

  group('showing', () {
    const phone = PlanBasis(
      screen: Rect.fromLTWH(0, 0, 402, 874),
      devicePixelRatio: 2,
    );

    test('glass its clip leaves a hair of the screen shows nothing', () {
      // A sheet's first frame as it rises from under the screen: its clip
      // starts a float's hair above the screen's bottom edge.
      final sheet = _site(0, const Rect.fromLTRB(-1, 873.0078, 387, 1345))
        .._place(clip: const Rect.fromLTRB(0, 873.9999999999998, 386, 1344));
      final plan = _plan(_Scene([sheet]), basis: phone);
      expect(plan.reads, isEmpty);
      expect(plan.fates.single, isA<HiddenFate>());
    });

    test('a read led by glass that shows holds some of the screen', () {
      // 400 logical pixels lie on whole cells of every share at dpr 2.
      for (final across in [false, true]) {
        final end = across ? phone.screen.right : phone.screen.bottom;
        Rect span(double lo, double hi) => across
            ? Rect.fromLTRB(lo, 20, hi, 200)
            : Rect.fromLTRB(20, lo, 200, hi);
        for (var sliver = 1e-13; sliver < 2e-3; sliver *= 2) {
          final shown = [
            (0.0, sliver),
            (400 - sliver, 400.0),
            (400.0, 400 + sliver),
            (end - sliver, end),
          ];
          for (final (lo, hi) in shown) {
            for (final share in [1, 2, 4, 8, 16]) {
              for (final clipped in [false, true]) {
                final drawn = clipped
                    ? span(lo - 100, hi + 100)
                    : span(lo == 0 ? -50 : lo, hi == end ? end + 50 : hi);
                final site = WritableSiteFacts(Object())
                  ..takeAsk(
                    SiteAsk(
                      drawn: drawn,
                      reads: drawn,
                      look: FilterLook(
                        key: 0,
                        need: FrostNeed(8, share: share),
                        glass: const GlassLook(drawsBand: true),
                      ),
                    ),
                  )
                  ..settleFloor(-1);
                if (clipped) site._place(clip: span(lo, hi));
                final why =
                    'across $across, $lo-$hi, share $share, '
                    'clipped $clipped';
                final plan = _plan(_Scene([site]), basis: phone);
                for (final read in plan.reads) {
                  expect(read.layout.layer.isEmpty, isFalse, reason: why);
                }
                if (sliver >= 1e-3) {
                  expect(plan.reads, hasLength(1), reason: why);
                }
                if (sliver <= 1e-9) expect(plan.reads, isEmpty, reason: why);
              }
            }
          }
        }
      }
    });
  });

  group('policy', () {
    test('a large read pays for an image sooner than a small one', () {
      const policy = PlanPolicy();
      final large = policy.imageRent(
        const Rect.fromLTWH(0, 0, 400, 800),
        1,
        devicePixelRatio: 2.625,
      );
      final small = policy.imageRent(
        const Rect.fromLTWH(0, 0, 44, 44),
        2,
        devicePixelRatio: 2.625,
      );
      expect(large, lessThan(small));
    });
  });
}

int? _groupOf(GlassRead read) => switch (read.source) {
  BackdropRead(:final group) => group,
  _ => null,
};
