@Tags(['composer'])
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/composer/glass_form.dart';
import 'package:liquid_glass_renderer/src/plan/compile.dart';
import 'package:liquid_glass_renderer/src/plan/ledger.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/scenery.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';

const _screen = Rect.fromLTWH(0, 0, 411, 914);
const _list = Rect.fromLTWH(0, 120, 411, 490);
const _rowHeight = 55.0;

final class _Scene implements PlanScenery {
  @override
  List<WritableSiteFacts> sites = [];

  @override
  final DirtyLog dirty = DirtyLog();

  @override
  bool get sitesAsBefore => false;

  @override
  ReadLimit limitUnder(SiteFacts site) => ReadLimit.none;

  @override
  String? whyLimited(SiteFacts site) => null;

  @override
  int lastChangedUnder(int order, Rect footprint, {PlanGround? ground}) => 0;

  @override
  Iterable<Rect> leftOutOf(GlassRead read) => const [];

  @override
  int passesUnder(
    int order,
    Rect footprint, {
    required bool flat,
    PlanGround? ground,
  }) => 0;

  @override
  PlanGround? groundUnder(
    int order,
    Rect copied,
    Rect footprint, {
    required int glass,
    required Rect drawn,
  }) => null;

  @override
  ReadSight sightOver(PlanGround ground, int order, Rect seen) =>
      throw UnsupportedError('Nothing lies on a ground here.');
}

// The rows of a list, each filled by a filter of its own that maps a pixel
// under it to a pixel, over layers that end at order 5. A row that scrolls
// out of the list leaves; one that scrolls in is a site of its own.
final class _Rows {
  final _sites = <int, WritableSiteFacts>{};

  List<WritableSiteFacts> at(double scroll, {int count = 40}) {
    final shown = <WritableSiteFacts>[];
    for (var row = 0; row < count; row++) {
      final drawn = Rect.fromLTWH(
        16,
        _list.top + row * _rowHeight - scroll,
        380,
        _rowHeight - 1,
      );
      if (!drawn.overlaps(_list)) {
        _sites.remove(row);
        continue;
      }
      final site = _sites.putIfAbsent(row, () => WritableSiteFacts(Object()))
        ..placeInWalk(
          order: 10 + shown.length * 4,
          index: shown.length,
          state: StateChain.root,
          clip: _list,
        )
        ..takeAsk(
          SiteAsk(
            drawn: drawn,
            reads: drawn,
            noJoin: NoJoin.noGeometry,
            pointwise: true,
          ),
        )
        ..settleFloor(5)
        ..settleCopyFloor(5, null);
      shown.add(site);
    }
    return shown;
  }
}

GlassPlan _plan(
  _Scene scene,
  PlanLedger ledger,
  int frame, {
  PlanPolicy policy = const PlanPolicy(),
}) {
  final (plan, edits) = compilePlan(
    scene,
    ledger,
    PlanBasis(screen: _screen, devicePixelRatio: 2.625, policy: policy),
    frame,
  );
  edits.applyTo(ledger, frame);
  return plan;
}

bool _buys(GlassPlan plan) =>
    plan.reads.any((read) => read.source == const ImageRead(held: false));

void main() {
  test('rows filled by filters of their own, scrolling over layers that hold '
      'still, keep one image of their list, rows coming in too', () {
    final scene = _Scene();
    final rows = _Rows();
    final ledger = PlanLedger();
    var buying = 0;
    for (var frame = 1; frame <= 120; frame++) {
      scene.sites = rows.at(frame * 6.0);
      final plan = _plan(scene, ledger, frame);
      if (_buys(plan)) buying++;
      final carriers = plan.reads.where((read) => read.imageOf == null);
      expect(carriers, hasLength(1), reason: 'frame $frame');
      for (final read in plan.reads) {
        expect(read.source, isA<ImageRead>(), reason: 'frame $frame');
        expect(read.imageOf?.imageOf, isNull);
        expect(read.layout.room, _list);
      }
    }
    expect(buying, 1);
  });

  test('where what lies under them changes every frame, many rows buy one '
      'image a frame, and a few read the scene', () {
    for (final (count, image) in const [(9, true), (2, false)]) {
      final scene = _Scene();
      final rows = _Rows();
      final ledger = PlanLedger();
      for (var frame = 1; frame <= 30; frame++) {
        scene
          ..sites = rows.at(0, count: count)
          ..dirty.clear()
          ..dirty.add(2, _list);
        final plan = _plan(scene, ledger, frame);
        final reads = plan.reads;
        expect(reads, hasLength(count));
        if (image) {
          expect(reads.where((read) => read.imageOf == null), hasLength(1));
          expect(_buys(plan), isTrue, reason: 'frame $frame');
        } else {
          expect(
            reads.map((read) => read.source),
            everyElement(isA<SceneRead>()),
          );
        }
      }
    }
  });

  test('glass over rows that share an image draws again in the frame their '
      'image is bought again, as glass over a row of its own does', () {
    WritableSiteFacts site(
      Object id,
      int order,
      Rect drawn, {
      bool pointwise = false,
      int floor = 5,
    }) => WritableSiteFacts(id)
      ..placeInWalk(
        order: order,
        index: order,
        state: StateChain.root,
        clip: _list,
      )
      ..takeAsk(
        SiteAsk(
          drawn: drawn,
          reads: drawn,
          noJoin: NoJoin.noGeometry,
          pointwise: pointwise,
        ),
      )
      ..settleFloor(floor)
      ..settleCopyFloor(floor, null);

    const deep = Rect.fromLTWH(360, 135, 30, 20);
    const glass = Rect.fromLTWH(200, 150, 200, 100);
    const over = Rect.fromLTWH(16, 245, 100, 200);
    final ids = [for (var i = 0; i < 6; i++) Object()];
    final scene = _Scene();
    final ledger = PlanLedger();
    final policy = PlanPolicy(
      forceSource: (read, frame) => read.lead.order != 7
          ? null
          : frame < 30
          ? ReadForce.scene
          : ReadForce.image,
    );
    var bought = 0;
    for (var frame = 1; frame <= 40; frame++) {
      scene
        ..sites = [
          site(ids[0], 7, deep),
          site(ids[1], 9, glass, floor: 8),
          for (var row = 0; row < 3; row++)
            site(
              ids[2 + row],
              20 + row,
              Rect.fromLTWH(16, 160 + row * 40.0, 380, 39),
              pointwise: true,
              floor: 10,
            ),
          site(ids[5], 40, over, floor: 30),
        ]
        ..dirty.clear();
      final plan = _plan(scene, ledger, frame, policy: policy);
      if (frame == 30) {
        bought = plan.reads.where((read) => read.imageOf != null).length;
      }
      for (final read in plan.reads) {
        if (read.source != const ImageRead(held: true)) continue;
        for (final inner in read.nested) {
          expect(
            inner.source,
            isNot(const ImageRead(held: false)),
            reason:
                'frame $frame: ${read.lead.order} holds ${inner.lead.order}',
          );
        }
      }
    }
    expect(bought, 2);
  });

  test('rows in clips of their own, or far apart, each read alone', () {
    WritableSiteFacts row(int index, double top, Rect clip) {
      final drawn = Rect.fromLTWH(16, top, 380, _rowHeight - 1);
      return WritableSiteFacts(Object())
        ..placeInWalk(
          order: 10 + index * 4,
          index: index,
          state: StateChain.root,
          clip: clip,
        )
        ..takeAsk(
          SiteAsk(
            drawn: drawn,
            reads: drawn,
            noJoin: NoJoin.noGeometry,
            pointwise: true,
          ),
        )
        ..settleFloor(5)
        ..settleCopyFloor(5, null);
    }

    const own = Rect.fromLTWH(0, 175, 411, 435);
    for (final sites in [
      [row(0, 120, _list), row(1, 175, own)],
      [row(0, 120, _list), row(1, 520, _list)],
    ]) {
      final plan = _plan(_Scene()..sites = sites, PlanLedger(), 100);
      expect(plan.reads, hasLength(2));
      expect(plan.reads.map((read) => read.imageOf), everyElement(isNull));
    }
    final plan = _plan(
      _Scene()..sites = [row(0, 120, _list), row(1, 175, _list)],
      PlanLedger(),
      100,
    );
    expect(
      plan.reads.map((read) => read.imageOf).whereType<GlassRead>(),
      hasLength(1),
    );
  });
}
