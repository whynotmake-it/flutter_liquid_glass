import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/geometry_kind.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_backdrop_cause.dart';
import 'package:liquid_glass_renderer/src/painting/rects.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/painting/view_pixels.dart';
import 'package:liquid_glass_renderer/src/plan/copy_place.dart';
import 'package:liquid_glass_renderer/src/plan/ledger.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/read_layout.dart';
import 'package:liquid_glass_renderer/src/plan/scenery.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';

/// The device pixels drawing [site] with [read] copies and leaves dead,
/// against those of the two apart, less what one read is worth
/// ([PlanPolicy.passPixels]). Below zero, sharing pays.
double _mergeDelta(GlassRead read, SiteFacts site, PlanBasis basis) {
  final PlanBasis(:policy, :devicePixelRatio) = basis;
  const copyPixels = PlanPolicy.copyPixels;
  final share = math.min(read.askedShare, site.ask.look.need.share);
  final footprint = read.footprint.expandToInclude(site.ask.reads);
  final quad = read.drawn.expandToInclude(site.ask.drawn);
  double area(Rect rect) => rect.width * rect.height;
  final together = copyPixels(footprint, share, devicePixelRatio);
  final apart =
      copyPixels(read.footprint, read.askedShare, devicePixelRatio) +
      copyPixels(site.ask.reads, site.ask.look.need.share, devicePixelRatio);
  final dead =
      policy.deadWeight *
      math.max(0, area(quad) - area(read.drawn) - area(site.ask.drawn)) *
      devicePixelRatio *
      devicePixelRatio;
  return together - apart + dead - policy.passPixels;
}

// A filter draws under its lead's clips, so the glass it draws must lie inside
// them, and inside its own, which the filter does not apply. Under the same
// clip the filter cuts it as it would itself.
bool _insideClips(GlassRead read, SiteFacts site) {
  final lead = read.lead.clip;
  final own = site.clip;
  if (lead == own) return true;
  return (lead == null || encloses(lead, site.ask.drawn)) &&
      (own == null || encloses(own, site.ask.drawn));
}

bool _lookFits(GlassRead read, SiteFacts site, Rect screen) {
  final lead = read.lead.ask.look;
  final look = site.ask.look;
  if (site.isBand) return false;
  if (read.lead.isBand) {
    final glass = look.glass;
    final band = read.lead.ask.drawn;
    // Glass mixes a band's fill in all over itself, and glass that fills of
    // its own draws the band under itself, so either draws a band only from
    // inside it, on the screen: past the screen's edge, as of a bar at the
    // band's edge, it draws nothing.
    final inside =
        (lead.need.levels?.bandFill ?? 0) > 0 ||
        (look.need.levels?.fills ?? false);
    return glass != null &&
        glass.drawsBand &&
        (inside
            ? encloses(band, site.ask.drawn.intersect(screen))
            : meets(site.ask.drawn, band)) &&
        lead.need is LevelNeed &&
        switch (read.bandPainter?.ask.look) {
          null => true,
          final painter =>
            painter.key == look.key && painter.glass?.tint == glass.tint,
        };
  }
  return lead.key == look.key;
}

// Why a site does not join a read: of itself, whatever the read, or of the
// read it was held against. The verdict and the frame report's note are both
// read off one of these.
enum _Apart {
  noJoin,
  scaled,
  backdropOnly,
  copiesOff,
  offScreen,
  overBackdropGlass,
  limited,
  imageOnly,
  leadNoJoin,
  leadImageOnly,
  leadBackdrop,
  paintedOver,
  otherState,
  clipCut,
  otherLook,
  atlasFull,
  glowsFull,
  costsMore,
  outOfStep,
}

// Why [site], over content that leaves its read [limit] for the reason
// [limited], never joins a read, or null where it may.
_Apart? _alone(SiteFacts site, ReadLimit limit, _Apart? limited) {
  final own = site.ask.noJoin;
  if (own != null && own != NoJoin.scaled) return _Apart.noJoin;
  if (limit == ReadLimit.backdropOnly) return limited;
  if (limit.keepsToBackdrop(noScene: site.readsNoScene)) return _Apart.limited;
  if (site.ask.look.imageOnly) return _Apart.imageOnly;
  return null;
}

// Whether scaled glass keeps [site] out of [read]: its shapes lie in no atlas
// other glass shares, so it joins a band alone, and no glass joins it there.
bool _apartByScale(GlassRead read, SiteFacts site) {
  bool scaled(SiteFacts facts) => facts.ask.noJoin == NoJoin.scaled;
  return switch (read.bandPainter) {
    final painter? => scaled(painter) || scaled(site),
    null => scaled(site) && !read.lead.isBand,
  };
}

// Why [site] does not join [read], or null where it joins.
_Apart? _apart(
  GlassRead read,
  SiteFacts site,
  ReadLimit limit,
  PlanBasis basis,
  int frame,
) {
  final bandLeads = read.lead.isBand;
  if (read.lead.ask.noJoin != null) return _Apart.leadNoJoin;
  if (_apartByScale(read, site)) return _Apart.scaled;
  if (read.lead.ask.look.imageOnly) return _Apart.leadImageOnly;
  if (read.source is BackdropRead) return _Apart.leadBackdrop;
  if (read.lead.order < site.floor) return _Apart.paintedOver;
  if (!site.state.same(read.lead.state)) return _Apart.otherState;
  if (!_insideClips(read, site)) return _Apart.clipCut;
  if (!_lookFits(read, site, basis.screen)) {
    return _Apart.otherLook;
  }
  if (read.shapes + site.ask.look.shapes > basis.policy.maxShapes) {
    return _Apart.atlasFull;
  }
  if (site.ask.glows > 0 && read.glows + site.ask.glows > glowSlotCount) {
    return _Apart.glowsFull;
  }
  if (!bandLeads && !(_mergeDelta(read, site, basis) < 0)) {
    return _Apart.costsMore;
  }
  if (!bandLeads &&
      (read.members.any((member) => SiteFacts.outOfStep(member, site)) ||
          (limit == ReadLimit.sceneOnly || read.overTexture.isNotEmpty) &&
              _standsBesideTexture(
                [...read.members, site],
                [
                  ...read.overTexture,
                  if (limit == ReadLimit.sceneOnly) site,
                ],
                frame,
              ))) {
    return _Apart.outOfStep;
  }
  return null;
}

// The frame report's note of [why] for [site], held against [read] where
// that is why.
String _note(
  _Apart why,
  SiteFacts site,
  GlassRead? read,
  PlanScenery scene,
  PlanBasis basis,
) {
  final text = switch (why) {
    _Apart.noJoin => 'never joins: ${site.ask.noJoin!.name}',
    _Apart.scaled => 'scaled glass shares no atlas',
    _Apart.backdropOnly => 'never joins: reads the backdrop alone',
    _Apart.copiesOff => 'never joins: copies are off',
    _Apart.offScreen => 'never joins: off the screen, in an image',
    _Apart.overBackdropGlass =>
      'never joins: over glass that reads the backdrop',
    _Apart.limited =>
      'never joins: ${scene.whyLimited(site) ?? 'a layer a copy cannot draw'}',
    _Apart.imageOnly => 'never joins: reads an image',
    _Apart.leadNoJoin => 'its lead never joins: ${read!.lead.ask.noJoin!.name}',
    _Apart.leadImageOnly => 'its lead reads an image',
    _Apart.leadBackdrop => 'its lead reads the backdrop',
    _Apart.paintedOver => 'painted over after its lead',
    _Apart.otherState => 'other clip, alpha or filter',
    _Apart.clipCut => 'a clip would cut it',
    _Apart.otherLook => 'other look',
    _Apart.atlasFull => 'shared atlas is full',
    _Apart.glowsFull => 'shared glows are full',
    _Apart.costsMore =>
      'costs more together: ${_mergeDelta(read!, site, basis).round()} px',
    _Apart.outOfStep => 'one stands while the other changes',
  };
  return '${site.id}: $text';
}

/// The one decision function: every route is an output of it.
///
/// Sites are read in paint order, so when one is reached every lower site's
/// fate is decided, which is what lets a read know whether it holds glass.
/// First fit, because the cleverer groupings measured worse on the phone
/// (closest_groups +31.7 %, dead_free +27 % on the menu).
///
/// Same inputs, same plan and same edits.
(GlassPlan, PlanLedgerEdits) compilePlan(
  PlanScenery scene,
  PlanLedger ledger,
  PlanBasis basis,
  int frame,
) {
  final notes = <String>[];
  final told = basis.explain ? notes : null;
  final reads = <GlassRead>[];
  final fates = <SiteFate>[];
  final edits = PlanLedgerEdits();
  _decideFates(scene, basis, frame, reads, fates, told);
  for (final read in reads) {
    read.geometryKind = geometryKindOf(read.glass);
  }
  _resolveLayouts(scene, ledger, basis, reads);
  final dueAt = _chooseSources(scene, ledger, basis, frame, reads, edits);
  final issued = _keepBudget(scene, ledger, basis, frame, reads, edits, told);
  _settleNested(scene, ledger, frame, reads, edits);
  _groupBackdropReads(reads);
  for (final read in reads) {
    read.clipsToGlass = _clipsToGlass(read, basis.policy);
  }
  return (
    GlassPlan(
      reads,
      fates,
      basis: basis,
      issuedPasses: issued,
      dueAt: dueAt,
      notes: notes,
    ),
    edits,
  );
}

// Whether the glass of [read] cuts its filter's quad to itself: glass far
// apart leaves more of the quad dead than the policy lets it. A band's read
// draws its whole quad.
bool _clipsToGlass(GlassRead read, PlanPolicy policy) {
  if (read.members.length < 2 || read.lead.isBand) return false;
  double area(Rect rect) => rect.width * rect.height;
  var glass = 0.0;
  for (final member in read.members) {
    glass += area(member.ask.drawn);
  }
  return area(read.drawn) > glass * policy.clipDeadRatio;
}

/// Whether [last] stands for a frame of [scene] under [basis]: its sites
/// ask as before ([PlanScenery.sitesAsBefore]), it was compiled under the
/// same basis, nothing changed under the glass and no read is due an image,
/// so nothing it decided changes.
bool planStands(
  GlassPlan last,
  PlanScenery scene,
  PlanBasis basis,
  int frame,
) =>
    scene.sitesAsBefore &&
    basis == last.basis &&
    scene.dirty.isEmpty &&
    frame < last.dueAt;

/// Marks [last] as a frame it stands for ([planStands]) shows it: nothing
/// changed under its glass, so no read changed and every image it bought is
/// held.
void standPlan(GlassPlan last) {
  for (final read in last.reads) {
    _showAgain(read, changed: false);
  }
}

void _showAgain(GlassRead read, {required bool changed}) {
  read.changed = changed;
  if (read.source is ImageRead) read.source = const ImageRead(held: true);
}

/// [last] again for a frame where nothing changed but what lies under the
/// glass, with the edits [compilePlan] would make: the same reads, each told
/// whether what it holds changed. Null where the frame plans anew: an image
/// it holds no longer stands, the layers under a site leave its read
/// something else or take another pass, or a read that held still is due its
/// image.
///
/// The frame plans anew where its sites do not ask as before
/// ([PlanScenery.sitesAsBefore]) or under another [basis].
///
/// [compilePlan] of the frame gives a plan of the same values.
(GlassPlan, PlanLedgerEdits)? keepPlan(
  GlassPlan last,
  PlanScenery scene,
  PlanLedger ledger,
  PlanBasis basis,
  int frame,
) {
  if (!scene.sitesAsBefore || basis != last.basis) return null;
  final sites = scene.sites;
  for (var at = 0; at < sites.length; at++) {
    if (last.fates[at] case ShownFate(:final under)
        when scene.limitUnder(sites[at]) != under) {
      return null;
    }
  }
  if (!_seesSameBackdropGlass(last, scene, basis) ||
      !_seesSameTextures(last, scene, basis)) {
    return null;
  }
  final edits = PlanLedgerEdits();
  final kept = Map<GlassRead, (Offset?, PlanGround?)>.identity();
  Offset? movedOf(GlassRead inner) => kept[inner]!.$1;
  var dueAt = _never;
  for (var at = 0; at < last.reads.length; at++) {
    final read = last.reads[at];
    if (read.source is BackdropRead) continue;
    if (_fellOutOfStep(read, frame)) return null;
    final memo = ledger.reads[read.lead.id];
    final ground = _groundOf(scene, basis, read);
    if (memo == null ||
        _hiddenBelow(last.reads, at, ground) != read.hiddenBelow ||
        _edgeOf(basis, read, ground, memo) != read.edge ||
        scene.passesUnder(
              read.stop,
              read.footprint,
              flat: read.flat,
              ground: ground,
            ) !=
            read.passesUnder) {
      return null;
    }
    final stands = _standingOf(
      scene,
      basis,
      frame,
      read,
      ground,
      memo,
      movedOf,
    );
    final changed = stands.by == null;
    if (changed && read.source is ImageRead) return null;
    kept[read] = (stands.by, ground);
    final changedAt = changed ? frame : memo.changedAt;
    if (read.source case SceneRead(:final wait?)) {
      dueAt = math.min(dueAt, changedAt + wait);
    }
    edits.writes[read.lead.id] = memo.seen(
      frame,
      changedAt: changedAt,
      askedAt: _askedAt(basis, frame, read, memo, stands.by),
      fresh: _freshAfter(scene, stands, memo, memo.layout, read),
      stale: stands.stale,
      sight: stands.sight,
    );
  }
  if (frame >= dueAt) return null;
  for (final MapEntry(key: read, value: (by, ground)) in kept.entries) {
    read
      ..ground = ground
      ..movedBy = by;
    _showAgain(read, changed: by == null);
  }
  return (
    GlassPlan(
      last.reads,
      last.fates,
      basis: last.basis,
      issuedPasses: last.issuedPasses,
      dueAt: dueAt,
      notes: last.notes,
    ),
    edits,
  );
}

// Whether one of [sites] does not keep changing, or stood for
// [PlanPolicy.stepFrames] since, while others, those [overTexture], show its
// new frames, of which the app hears nothing ([SiteFacts.outOfStep]).
bool _standsBesideTexture(
  List<SiteFacts> sites,
  List<SiteFacts> overTexture,
  int frame,
) =>
    overTexture.isNotEmpty &&
    sites.any(
      (site) =>
          (!site.keepsChanging ||
              frame - site.changedAt >= PlanPolicy.stepFrames) &&
          !overTexture.contains(site),
    );

// Whether glass that shares [read] would not join it now
// ([SiteFacts.outOfStep], [_standsBesideTexture]).
bool _fellOutOfStep(GlassRead read, int frame) {
  if (read.members.length < 2 || read.lead.isBand) return false;
  if (_standsBesideTexture(read.members, read.overTexture, frame)) return true;
  final stood = read.members.reduce(
    (a, b) => a.changedAt <= b.changedAt ? a : b,
  );
  return read.members.any((member) => SiteFacts.outOfStep(member, stood));
}

// The ground the glass of [read] lies on, if any: one that hides all below it
// from the whole of its copy.
PlanGround? _groundOf(PlanScenery scene, PlanBasis basis, GlassRead read) =>
    scene.groundUnder(
      read.stop,
      ReadLayout.mostHeldOf(
        read.footprint,
        basis.screen,
        devicePixelRatio: basis.devicePixelRatio,
        askedShare: read.askedShare,
      ),
      read.footprint,
      glass: read.members.last.order,
      drawn: read.members.length == 1 ? read.lead.drawnInClip : read.drawn,
    );

// What a read shows this frame against what [ReadMemo] holds of it: how far
// all of it moved ([GlassRead.movedBy]), its sight where it keeps one, whether
// anything its glass reads was [touched] at all, and what it holds [stale]
// beside that.
typedef _Standing = ({
  Offset? by,
  ReadSight? sight,
  bool touched,
  List<Rect> stale,
});

// How [read] stands on [ground] in a frame that moved the reads it nests as
// [movedOf] says.
//
// Where nothing its copy replays changed where its glass reads, it shows what
// it did where it did. Where something did, a read on a ground may still show
// the same: all of it moved along with the ground, or what changed lies below
// it. A sight tells, against the one of the frame before. A move by less than
// a whole pixel draws other pixels, so a scroll takes no sight, and neither
// does a read that stands while what it shows goes by.
_Standing _standingOf(
  PlanScenery scene,
  PlanBasis basis,
  int frame,
  GlassRead read,
  PlanGround? ground,
  ReadMemo? memo,
  Offset? Function(GlassRead inner) movedOf,
) {
  const other = (
    by: null,
    sight: null,
    touched: true,
    stale: <Rect>[],
  );
  final step = read.lead.movedBy;
  final changes = scene.dirty.under(read.stop, read.footprint);
  final image = memo?.boughtAt != null;
  final stale = image ? memo!.stale : const <Rect>[];
  final touched =
      changes.any(read.readsIn) ||
      image &&
          changes.isNotEmpty &&
          !listEquals(memo!.drawnFor, read.partReads) ||
      read.lead.copyFloorMoved ||
      read.nested.any((inner) => movedOf(inner) != Offset.zero);
  if (!touched) {
    if (stale.any(read.readsIn)) return other;
    return (
      by: Offset.zero,
      stale: image ? _staleWith(changes, stale, read) : const [],
      sight:
          ground != null &&
              step == Offset.zero &&
              memo?.lastFootprint == read.footprint
          ? memo?.sight
          : null,
      touched: false,
    );
  }
  if (ground == null || step == null) return other;
  final by = ViewPixels(basis.devicePixelRatio).wholePixels(step);
  if (by == null) return other;
  final was = memo?.sight?.movedBy(by / basis.devicePixelRatio);
  if (was == null &&
      by == Offset.zero &&
      scene.lastChangedUnder(read.stop, read.footprint, ground: ground) >=
          frame) {
    return other;
  }
  final sight = _sightOf(scene, read, ground);
  final along = [
    for (final hole in stale) hole.shift(by / basis.devicePixelRatio),
  ];
  return was != null &&
          sight.shows(was) &&
          !along.any(read.readsIn) &&
          read.nested.every((inner) => movedOf(inner) == by)
      ? (by: by, sight: was, touched: true, stale: along)
      : (by: null, sight: sight, touched: true, stale: const []);
}

// [stale] with [changes], which [read] reads nowhere: as few rects as cover
// them and nothing it reads.
List<Rect> _staleWith(
  Iterable<Rect> changes,
  List<Rect> stale,
  GlassRead read,
) {
  var holes = stale;
  for (final change in changes) {
    if (holes.any((hole) => encloses(hole, change))) continue;
    final at = holes.indexWhere(
      (hole) => !read.readsIn(hole.expandToInclude(change)),
    );
    holes = [
      for (final (i, hole) in holes.indexed)
        if (i == at) hole.expandToInclude(change) else hole,
      if (at < 0) change,
    ];
  }
  return holes;
}

ReadSight _sightOf(PlanScenery scene, GlassRead read, PlanGround ground) =>
    scene.sightOver(
      ground,
      read.stop,
      read.footprint.intersect(ground.shown),
    );

// The frame the glass of [read], whose content moved [by], last asked for
// anything but that move ([ReadMemo.askedAt]).
int _askedAt(
  PlanBasis basis,
  int frame,
  GlassRead read,
  ReadMemo? memo,
  Offset? by,
) {
  if (memo == null) {
    return read.members.map((member) => member.askedAt).reduce(math.max);
  }
  final view = ViewPixels(basis.devicePixelRatio);
  final along = read.members.every(
    (member) => switch (member.movedBy) {
      final step? => view.wholePixels(step) == (by ?? Offset.zero),
      null => false,
    },
  );
  return along ? memo.askedAt : frame;
}

// What the image at [layout], which moved with [read] as it [stands], still
// serves of its room.
Rect? _freshAfter(
  PlanScenery scene,
  _Standing stands,
  ReadMemo? memo,
  ReadLayout? layout,
  GlassRead read,
) {
  if (!stands.touched || stands.by == null) {
    return _freshOf(scene, memo, read.stop, read.footprint);
  }
  return switch (layout?.room) {
    // What lies in the room past what the read shows was not compared.
    final room? => room.intersect(read.footprint),
    null => null,
  };
}

// What the image of [memo], if it has one, still serves of its room
// ([ReadMemo.fresh]) after this frame's changes before [stop], which leave
// all it [shows] as it was.
Rect? _freshOf(
  PlanScenery scene,
  ReadMemo? memo,
  int stop,
  Rect shows,
) => switch (memo?.fresh ?? memo?.layout?.room) {
  final fresh? => scene.dirty.cut(stop, fresh, keep: shows),
  null => null,
};

// Decides each site's fate in paint order: hidden, follower or lead.
void _decideFates(
  PlanScenery scene,
  PlanBasis basis,
  int frame,
  List<GlassRead> reads,
  List<SiteFate> fates,
  List<String>? notes,
) {
  final view = ViewPixels(basis.devicePixelRatio);
  final sites = scene.sites;
  for (var at = 0; at < sites.length; at++) {
    final site = sites[at];
    final offScreen = !view.holdsPixels(
      site.drawnInClip.intersect(basis.screen),
    );
    if (site.ask.hidden || offScreen && !basis.inImage) {
      fates.add(const HiddenFate());
      continue;
    }
    final under = scene.limitUnder(site);
    final (limit, limited) = offScreen
        ? (ReadLimit.backdropOnly, _Apart.offScreen)
        : _limitOf(scene, basis, at, reads, fates, under);
    GlassRead? joined;
    if (_alone(site, limit, limited) case final why?) {
      notes?.add(_note(why, site, null, scene, basis));
    } else {
      for (var i = reads.length - 1; i >= 0; i--) {
        final read = reads[i];
        final bandLeads = read.lead.isBand;
        final overGlass = read.glassMembers.any(
          (m) => m.ask.paintsWhere(site.ask),
        );
        if (overGlass) {
          notes?.add('${site.id}: overlaps');
          break;
        }
        final why = _apart(read, site, limit, basis, frame);
        if (why == null) {
          joined = read;
          break;
        }
        notes?.add(_note(why, site, read, scene, basis));
        // Joining a read further down would draw this glass under the band.
        if (bandLeads && meets(read.lead.ask.drawn, site.ask.drawn)) break;
      }
    }
    if (joined != null) {
      joined.members.add(site);
      joined
        ..shapes += site.ask.look.shapes
        ..glows += site.ask.glows;
      joined.footprint = joined.footprint.expandToInclude(site.ask.reads);
      joined.drawn = joined.drawn.expandToInclude(site.ask.drawn);
      joined.askedShare = math.min(joined.askedShare, site.ask.look.need.share);
      if (limit == ReadLimit.sceneOnly) {
        joined
          ..limit = limit
          ..overTexture.add(site);
      }
      fates.add(FollowFate(joined, under: under, limit: limit));
      continue;
    }
    final read = GlassRead(site)..limit = limit;
    if (limit.keepsToBackdrop(
      noScene: site.readsNoScene,
      pointwise: site.ask.pointwise,
    )) {
      read.source = BackdropRead(cause: _backdropCause(site, limit, limited));
    }
    if (limit == ReadLimit.sceneOnly) read.overTexture.add(site);
    reads.add(read);
    fates.add(LeadFate(read, under: under, limit: limit));
  }
}

// Decides the ground each copy starts at, the reads it holds and its lattice,
// rects and frost.
void _resolveLayouts(
  PlanScenery scene,
  PlanLedger ledger,
  PlanBasis basis,
  List<GlassRead> reads,
) {
  for (var i = 0; i < reads.length; i++) {
    final read = reads[i];
    if (read.source is BackdropRead) continue;
    final ground = read.ground = _groundOf(scene, basis, read);
    read.hiddenBelow = _hiddenBelow(reads, i, ground);
    read.edge = _edgeOf(basis, read, ground, ledger.reads[read.lead.id]);
    for (var j = 0; j < i; j++) {
      final below = reads[j];
      if (below.source is BackdropRead ||
          !_under(below, read) ||
          (ground != null && _hidden(below, ground))) {
        continue;
      }
      // A band under glass that blurs at least as wide everywhere stays out
      // of the glass's copy, and the glass adds the band's frost to its own
      // blur, all of it, where the band's mask narrows it too. NEAR: two
      // 44 pt shapes tinted apart that blur by 6 pt, over the rows where the
      // hard scroll edge narrows at dpr 3, differ from a copy that holds the
      // band by at most 16 channel levels, 2.9 on average (host). A band
      // that fills stays in: its fill is wider than any glass blurs. NEAR:
      // where the band's levels, under its part of the glass's copy, reach
      // too far past that copy for Impeller to draw them whole
      // (CornerPlace.levels), as under clear glass that does not join a
      // band covering its copy, the glass shows the band blurred but not
      // filled: 11.3 levels from the backdrop read on average under a 44 pt
      // clear button over a soft edge, 1.9 with no fill (host).
      final need = below.lead.ask.look.need;
      final bandFrost = _bandFrost(need);
      if (below.lead.isBand &&
          below.members.length == 1 &&
          (need.levels?.bandFill ?? 0) <= 0 &&
          read.leadShaderBlur > 0 &&
          bandFrost <= read.leadShaderBlur) {
        read.frostLeftOut = math.max(read.frostLeftOut, bandFrost);
        continue;
      }
      read.nested.add(below);
      read.holdsScreenPixels |=
          below.holdsScreenPixels ||
          below.members.any((m) => m.ask.countsScreen);
      read.nesting = math.max(read.nesting, below.nesting + 1);
    }
    read.layout = _layoutOn(_boundsOf(basis, ground), read, basis);
  }
}

// What a copy in the frame may hold: the screen, and no more than the page its
// glass lies on.
Rect _boundsOf(PlanBasis basis, PlanGround? ground) =>
    ground != null && ground.isPage
    ? basis.screen.intersect(ground.shown)
    : basis.screen;

// How the copy of [read] lies where [screen] cuts it.
ReadLayout _layoutOn(
  Rect screen,
  GlassRead read,
  PlanBasis basis, {
  bool image = false,
}) {
  final lead = read.lead.ask.look;
  final imageRead = lead.imageRead;
  return ReadLayout.resolve(
    devicePixelRatio: basis.devicePixelRatio,
    askedShare: read.askedShare,
    atScreen: read.holdsScreenPixels,
    reads: read.footprint,
    screen: screen,
    clip: image ? _clipOfImage(read) : read.lead.clip,
    nestsGlass: read.nested.isNotEmpty,
    shaderFrost: read.bandPainter == null ? lead.need.shaderFrost : 0,
    frostLeftOut: read.frostLeftOut,
    filter: imageRead?.look,
    imageBlur: switch (imageRead) {
      BlurredImage(:final x, :final y) => math.max(x, y),
      _ => null,
    },
    levels: switch ((read.lead.isBand, read.bandPainter)) {
      (true, final painter?) => switch ((
        painter.ask.look.need.levels,
        lead.need.levels,
      )) {
        (final glass?, final band?) => glass.joining(band),
        (final glass, final band) => glass ?? band,
      },
      _ => lead.need.levels,
    },
    band: read.lead.isBand ? read.lead.ask.drawn : null,
  );
}

// How an image of [read] lies: as its copy in the frame, but where its ground
// goes on past the screen's edge the image does too, so glass on a page that
// slides in is drawn once, whole.
ReadLayout _imageLayoutOf(GlassRead read, PlanBasis basis) =>
    _staysOnScreen(basis, read, read.edge) &&
        read.lead.clip == _clipOfImage(read)
    ? read.layout
    : _layoutOn(read.edge, read, basis, image: true);

// The clip an image of [read] ends at. What clips the page it lies on, as the
// screen's corners do a page that slides, is no edge of what the image holds:
// a page at rest has no such clip, and its glass takes the image along.
Rect? _clipOfImage(GlassRead read) => switch (read.ground) {
  final ground? when ground.isPage && ground.clip == read.lead.clip => null,
  _ => read.lead.clip,
};

bool _staysOnScreen(PlanBasis basis, GlassRead read, Rect edge) =>
    encloses(basis.screen, read.footprint.intersect(edge));

// Where what an image of [read] may hold ends ([GlassRead.edge]).
//
// A copy in the frame ends at the screen, past which its glass mirrors it.
// An image bought at rest ends there too, so that nothing shows of it taking
// the copy's place. Glass on the move brings along what lies past the edge,
// and its image keeps that as it stops.
Rect _edgeOf(
  PlanBasis basis,
  GlassRead read,
  PlanGround? ground,
  ReadMemo? memo,
) {
  if (ground == null) return basis.screen;
  final bounds = _boundsOf(basis, ground);
  final moves = (read.lead.movedBy ?? Offset.zero) != Offset.zero;
  return moves ||
          (memo?.pastScreen ?? false) ||
          _staysOnScreen(basis, read, ground.shown)
      ? ground.shown
      : bounds;
}

// The most a band whose copy has [need] blurs by, in logical pixels: the
// whole of its frost, where its mask keeps all of it.
double _bandFrost(CopyNeed need) => switch (need) {
  LevelNeed(:final levels) => levels.most,
  _ => need.shaderFrost,
};

// Decides each copy's source (scene, held or new image) and its memo.
int _chooseSources(
  PlanScenery scene,
  PlanLedger ledger,
  PlanBasis basis,
  int frame,
  List<GlassRead> reads,
  PlanLedgerEdits edits,
) {
  // A copy draws glass it holds from that glass's image, or else runs the
  // glass again over a cut of the glass's own copy, mirrored past the cut. A
  // copy tinted pixel by pixel hides none of that: 30 pt rows over clear
  // glass over 13 pt stripes stood up to 148 levels off (69 under 44 pt
  // rows) while the glass read the scene. Nor does any copy hide a fill,
  // which glass mixes in from all its copy holds: from a cut of it, a menu
  // under a slider's lens stood 50 levels off (nested_fill_test). Glass a copy
  // holds so reads an image, bought every frame it changes.
  final fromImage = Set<GlassRead>.identity();
  for (final read in reads) {
    fromImage.addAll(
      read.lead.ask.pointwise
          ? read.nested
          : read.nested.where((inner) => _cutsFill(read, inner)),
    );
  }
  var dueAt = _never;
  final groupOf = Map<GlassRead, List<GlassRead>>.identity();
  for (final group in _imageGroups(reads, fromImage, basis, frame)) {
    for (final read in group) {
      groupOf[read] = group;
    }
  }
  for (final read in reads) {
    if (read.source is BackdropRead) {
      read
        ..changed = true
        ..movedBy = null;
      continue;
    }
    if (groupOf[read] case final group?) {
      if (identical(read, group.first)) {
        dueAt = math.min(
          dueAt,
          _chooseShared(scene, ledger, basis, frame, group, edits),
        );
      }
      continue;
    }
    final id = read.lead.id;
    final memo = ledger.reads[id];
    final next = ReadMemo()
      ..seenAt = frame
      ..lastFootprint = read.footprint;
    final layout = read.layout;
    final ground = read.ground;
    final stands = _standingOf(
      scene,
      basis,
      frame,
      read,
      ground,
      memo,
      (inner) => inner.movedBy,
    );
    final last = memo?.layout?.movedBy(stands.by ?? Offset.zero);
    final force = basis.policy.forceSource?.call(read, frame);
    var room = last?.room;
    final changed =
        stands.by == null || (last != null && !last.drawsLike(layout));
    final by = read.movedBy = changed ? null : stands.by;
    next
      ..changedAt = changed
          ? frame
          : memo?.changedAt ??
                scene.lastChangedUnder(
                  read.stop,
                  read.footprint,
                  ground: ground,
                )
      ..askedAt = _askedAt(basis, frame, read, memo, by)
      ..misses = memo?.misses ?? 0
      ..boughtEarly = memo?.boughtEarly ?? false;
    read.passesUnder = scene.passesUnder(
      read.stop,
      read.footprint,
      flat: read.flat,
      ground: ground,
    );
    final rent = basis.policy.imageRent(
      read.footprint,
      read.askedShare,
      devicePixelRatio: basis.devicePixelRatio,
      passes: read.sparedPasses,
    );
    var boughtAt = memo?.boughtAt;
    var fresh = changed ? null : _freshAfter(scene, stands, memo, last, read);
    // An image that moved along lies on no grid of the screen's, and stays as
    // it was drawn while its glass stays on it.
    final along =
        stands.touched ||
        last != null &&
            last.rode != Offset.zero &&
            read.lead.movedBy == Offset.zero &&
            memo!.lastFootprint == read.footprint;
    final image = _imageLayoutOf(read, basis);
    if (room != null &&
        (force == ReadForce.scene ||
            changed ||
            !encloses(fresh!.inflate(moveSlack), layout.reads) ||
            !(along
                ? last!.holdsReadsOf(
                    image,
                    read.edge,
                    held: read.heldAt(image),
                  )
                : last!.servesAsImage(
                    image,
                    read.edge,
                    held: read.heldAt(image),
                    blursInPlace: read.blursInPlaceAt(image),
                  )))) {
      // A hold that ended before it paid makes the next wait longer, unless
      // the image was bought before it could pay or a test let go of it.
      final held = frame - boughtAt!;
      if (held >= rent) {
        next.misses = 0;
      } else if (!next.boughtEarly && force == null) {
        next.misses = math.min(
          next.misses + 1,
          PlanPolicy.maxWaitDoublings,
        );
      }
      next.boughtEarly = false;
      room = null;
      fresh = null;
      boughtAt = null;
    }
    final need = rent << next.misses;
    final allowed = read.limit == ReadLimit.none;
    final paid = force == null && !changed && frame - next.changedAt >= need;
    final early = !paid && fromImage.contains(read);
    if (room != null) {
      read.source = const ImageRead(held: true);
    } else if (allowed &&
        (read.readsNoScene || force == ReadForce.image || paid || early)) {
      read.source = const ImageRead(held: false);
      room = _withRoom(read, early ? null : memo, rent, basis);
      boughtAt = frame;
      if (early) next.boughtEarly = true;
    } else if (allowed && force == ReadForce.scene) {
      read.source = const SceneRead();
    } else if (allowed) {
      read.source = SceneRead(wait: need);
      dueAt = math.min(dueAt, next.changedAt + need);
    }
    if (room != null) {
      read.layout = switch (read.source) {
        ImageRead(held: true) when along => last!,
        ImageRead(held: true) => _laidIn(read, image, room, rode: last!.rode),
        _ => _laidIn(read, image, room),
      };
    }
    read.changed = changed || by != Offset.zero && read.source is! ImageRead;
    next
      ..layout = read.layout
      ..pastScreen = room != null && !_staysOnScreen(basis, read, read.edge)
      ..fresh = fresh
      ..stale = room == null ? const [] : stands.stale
      ..drawnFor = memo?.drawnFor ?? const []
      ..boughtAt = boughtAt
      ..sight =
          stands.sight ??
          (room == null || ground == null
              ? null
              : _sightOf(scene, read, ground));
    if (boughtAt == frame) _noteDrawn(scene, next, read);
    edits.writes[id] = next;
  }
  return dueAt;
}

// Notes in [memo] what the image [read] draws this frame lacks, and what for.
void _noteDrawn(PlanScenery scene, ReadMemo memo, GlassRead read) => memo
  ..stale = _staleWith(scene.leftOutOf(read), const [], read)
  ..drawnFor = read.hasGaps ? read.partReads : const [];

// [image], how an image of [read] lies ([_imageLayoutOf]), with [room] for its
// glass to move in, its pixels where those of one that [rode] lie.
ReadLayout _laidIn(
  GlassRead read,
  ReadLayout image,
  Rect room, {
  Offset rode = Offset.zero,
}) => image.withRoom(
  room,
  read.edge,
  held: read.heldAt(image),
  blursInPlace: read.blursInPlaceAt(image),
  rode: rode,
);

// Whether the copy of [read] holds only part of the copy the glass of [inner]
// mixes a fill in from.
bool _cutsFill(GlassRead read, GlassRead inner) =>
    read.source is! BackdropRead &&
    (inner.layout.levels?.fills ?? false) &&
    !encloses(
      CornerPlace.inFrame(read.layout).heldInFrame,
      inner.layout.copyBounds,
    );

// What [read] shows of its copy, on the screen: a read whose filter maps each
// pixel under it to the pixel it draws ([SiteAsk.pointwise]) shows nothing
// past its clip.
Rect _shownOf(GlassRead read, Rect screen) {
  final clip = read.lead.clip;
  final shown = read.footprint.intersect(
    clip == null ? screen : clip.intersect(screen),
  );
  return shown.isEmpty ? Rect.zero : shown;
}

double _area(Rect rect) => rect.width * rect.height;

bool _sameReads(List<GlassRead> a, List<GlassRead> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!identical(a[i], b[i])) return false;
  }
  return true;
}

// Reads over the same layers, each through a filter that maps a pixel under
// it to a pixel, inside the same clip and near enough that one rect around
// them is at most twice their own, that one image serves alike: an app's
// rows, each filled by a filter of its own, as a list's card filled once.
List<List<GlassRead>> _imageGroups(
  List<GlassRead> reads,
  Set<GlassRead> fromImage,
  PlanBasis basis,
  int frame,
) {
  final groups = <(List<GlassRead>, Rect, double)>[];
  for (final read in reads) {
    if (read.source is BackdropRead ||
        !read.lead.ask.pointwise ||
        read.limit != ReadLimit.none ||
        fromImage.contains(read) ||
        basis.policy.forceSource?.call(read, frame) != null) {
      continue;
    }
    final shown = _shownOf(read, basis.screen);
    if (shown.isEmpty) continue;
    final area = _area(shown);
    final at = groups.indexWhere((group) {
      final (members, union, own) = group;
      final first = members.first;
      return first.stop == read.stop &&
          _sameReads(first.nested, read.nested) &&
          first.lead.clip == read.lead.clip &&
          first.layout.share == read.layout.share &&
          first.layout.drawsLike(read.layout) &&
          first.imageBlursInPlace == read.imageBlursInPlace &&
          _area(union.expandToInclude(shown)) <= 2 * (own + area);
    });
    if (at < 0) {
      groups.add(([read], shown, area));
    } else {
      final (members, union, own) = groups[at];
      groups[at] = (
        members..add(read),
        union.expandToInclude(shown),
        own + area,
      );
    }
  }
  return [
    for (final (members, _, _) in groups)
      if (members.length > 1) members,
  ];
}

// Decides the source of [group] ([_imageGroups]) as of one read over all it
// shows: the image one of them holds, where its room holds them all and
// nothing under it changed; a new one where they held still for its rent, or
// where one image costs less than a frame of all of them reading the scene;
// else each its scene. Rows that scroll over still layers keep the image of
// the list they lie in, rows coming in take it as they are, and where the
// layers under them change every frame, all of them read one copy.
int _chooseShared(
  PlanScenery scene,
  PlanLedger ledger,
  PlanBasis basis,
  int frame,
  List<GlassRead> group,
  PlanLedgerEdits edits,
) {
  final screen = basis.screen;
  final first = group.first;
  final stop = first.stop;
  var shown = Rect.zero;
  var spared = 0;
  var misses = 0;
  var travel = 0.0;
  GlassRead? holder;
  ReadMemo? last;
  final nested = [
    for (final inner in first.nested)
      (inner.lead.id, inner.source is ImageRead),
  ];
  for (final read in group) {
    // One image of them all reaches past the ground of each.
    read
      ..ground = null
      ..edge = screen;
    final reads = _shownOf(read, screen);
    shown = shown.isEmpty ? reads : shown.expandToInclude(reads);
    read.passesUnder = scene.passesUnder(stop, read.footprint, flat: read.flat);
    spared += read.sparedPasses;
    final memo = ledger.reads[read.lead.id];
    if (memo == null) continue;
    misses = math.max(misses, memo.misses);
    if (memo.lastFootprint case final was?) {
      travel = math.max(
        travel,
        math.max(
          (was.left - read.footprint.left).abs(),
          (was.top - read.footprint.top).abs(),
        ),
      );
    }
    final layout = memo.layout;
    if (layout?.room == null ||
        layout!.share != first.layout.share ||
        !layout.drawsLike(first.layout) ||
        !_sameNested(memo.nested, nested)) {
      continue;
    }
    if (last == null || memo.boughtAt! > last.boughtAt!) {
      last = memo;
      holder = read;
    }
  }
  final lastRoom = last?.layout?.room;
  final nestedChanged = first.nested.any(
    (inner) => inner.movedBy != Offset.zero,
  );
  final changed =
      scene.dirty.meets(stop, shown) ||
      (holder?.lead.copyFloorMoved ??
          group.any(
            (read) =>
                read.lead.copyFloorMoved && ledger.reads[read.lead.id] != null,
          )) ||
      nestedChanged;
  final rent = basis.policy.imageRent(
    shown,
    first.askedShare,
    devicePixelRatio: basis.devicePixelRatio,
    passes: spared,
  );
  final blursInPlace = first.imageBlursInPlace;
  final fresh = changed ? null : _freshOf(scene, last, stop, shown);
  final serves =
      fresh != null &&
      encloses(fresh, shown) &&
      (last?.layout?.servesAsImage(
            first.layout,
            screen,
            held: null,
            blursInPlace: blursInPlace,
            reads: shown,
          ) ??
          false);
  if (last != null && !serves) {
    misses = frame - last.boughtAt! >= rent
        ? 0
        : math.min(misses + 1, PlanPolicy.maxWaitDoublings);
  }
  var changedAt = frame;
  if (!changed) {
    changedAt = 0;
    for (final read in group) {
      changedAt = math.max(
        changedAt,
        ledger.reads[read.lead.id]?.changedAt ??
            scene.lastChangedUnder(stop, _shownOf(read, screen)),
      );
    }
  }
  final need = rent << misses;
  final buys =
      !serves &&
      (frame - changedAt >= need ||
          need == 1 ||
          group.any((read) => read.readsNoScene));
  final clip = first.lead.clip;
  final cut = clip == null ? screen : clip.intersect(screen);
  final room = serves
      ? lastRoom
      : !buys
      ? null
      : _area(cut) <= 2 * _area(shown)
      ? cut
      : shown
            .inflate(
              changed
                  ? 0
                  : math.max(
                      travel * rent,
                      lastRoom == null
                          ? 0
                          : 2 * (lastRoom.width - shown.width).abs(),
                    ),
            )
            .intersect(cut);
  final carrier = serves ? holder! : first;
  for (final read in group) {
    read.changed =
        nestedChanged ||
        scene.dirty.meets(stop, _shownOf(read, screen)) ||
        read.lead.copyFloorMoved && ledger.reads[read.lead.id] != null;
    final by = read.movedBy = read.changed ? null : Offset.zero;
    final next = ReadMemo()
      ..seenAt = frame
      ..lastFootprint = read.footprint
      ..changedAt = changedAt
      ..askedAt = _askedAt(basis, frame, read, ledger.reads[read.lead.id], by)
      ..misses = misses;
    if (room != null) {
      read
        ..source = serves
            ? const ImageRead(held: true)
            : const ImageRead(held: false)
        ..imageOf = identical(read, carrier) ? null : carrier
        ..layout = read.layout.withRoom(
          room,
          screen,
          held: null,
          blursInPlace: blursInPlace,
          rode: serves ? last!.layout!.rode : Offset.zero,
        );
      next
        ..boughtAt = serves ? last!.boughtAt : frame
        ..fresh = serves ? fresh : null;
    } else {
      read.source = SceneRead(wait: need);
    }
    next.layout = read.layout;
    edits.writes[read.lead.id] = next;
  }
  return room == null ? changedAt + need : _never;
}

// Decides which scene reads become images to keep within the pass budget.
int _keepBudget(
  PlanScenery scene,
  PlanLedger ledger,
  PlanBasis basis,
  int frame,
  List<GlassRead> reads,
  PlanLedgerEdits edits,
  List<String>? notes,
) {
  final policy = basis.policy;
  var issued = _passesOf(reads);
  if (issued <= policy.maxPasses) return issued;
  // The read that nests the most first: doubling becomes linear. Then the
  // last in paint order, so the same frame always moves the same reads.
  final nesting = reads.where((read) => read.nesting > 0).toList()
    ..sort((a, b) => b.nesting.compareTo(a.nesting));
  final order = [...nesting, ...reads.reversed];
  for (final read in order) {
    if (issued <= policy.maxPasses) break;
    if (read.source is! SceneRead ||
        read.limit != ReadLimit.none ||
        policy.forceSource?.call(read, frame) == ReadForce.scene) {
      continue;
    }
    final id = read.lead.id;
    final rent = policy.imageRent(
      read.footprint,
      read.askedShare,
      devicePixelRatio: basis.devicePixelRatio,
      passes: read.sparedPasses,
    );
    read
      ..source = const ImageRead(held: false)
      ..layout = _laidIn(
        read,
        _imageLayoutOf(read, basis),
        _withRoom(read, ledger.reads[id], rent, basis),
      );
    final next = edits.writes[id]!;
    if (read.ground case final ground?) {
      next.sight ??= _sightOf(scene, read, ground);
    }
    _noteDrawn(scene, next, read);
    next
      ..layout = read.layout
      ..pastScreen = !_staysOnScreen(basis, read, read.edge)
      ..boughtAt = frame
      ..boughtEarly = true;
    issued = _passesOf(reads);
    notes?.add('${read.lead.id}: over budget, reads an image');
  }
  if (issued > policy.maxPasses) {
    notes?.add('over budget at $issued: what is left can not use an image');
  }
  return issued;
}

int _passesOf(List<GlassRead> reads) {
  var sum = 0;
  for (final read in reads) {
    sum += read.passes;
  }
  return sum;
}

// No frame comes this far.
const _never = 1 << 52;

// Impeller flips to a new target once, not per read (BackdropKey).
void _groupBackdropReads(List<GlassRead> reads) {
  var groups = 0;
  final open = <GlassRead>[];
  void close() {
    if (open.length > 1) {
      for (final read in open) {
        if (read.source case BackdropRead(:final cause)) {
          read.source = BackdropRead(cause: cause, group: groups);
        }
      }
      groups++;
    }
    open.clear();
  }

  for (final read in reads) {
    final lead = read.lead;
    if (read.source is! BackdropRead ||
        lead.isBand ||
        !lead.ask.groupsBackdrop) {
      continue;
    }
    if (open.isNotEmpty) {
      final first = open.first;
      final seesGrouped = open.any(
        (other) => meets(other.lead.ask.drawn, lead.ask.reads),
      );
      final joins =
          first.lead.order >= lead.floor &&
          lead.state.same(first.lead.state) &&
          !seesGrouped;
      if (!joins) close();
    }
    open.add(read);
  }
  close();
}

// What the read of the site at [at] is left, over layers that leave it
// [under] and the glass of [reads], whose sites have [fates], and why where
// that is the backdrop alone.
(ReadLimit, _Apart?) _limitOf(
  PlanScenery scene,
  PlanBasis basis,
  int at,
  List<GlassRead> reads,
  List<SiteFate> fates,
  ReadLimit under,
) {
  final site = scene.sites[at];
  if (site.ask.backdropOnly != null) {
    return (ReadLimit.backdropOnly, _Apart.backdropOnly);
  }
  if (!basis.copies) return (ReadLimit.backdropOnly, _Apart.copiesOff);
  if (_seesBackdropGlass(scene, basis, site, reads)) {
    return (ReadLimit.backdropOnly, _Apart.overBackdropGlass);
  }
  return switch (under) {
    ReadLimit.backdropOnly => (under, _Apart.limited),
    ReadLimit.none when _seesTexture(scene, basis, at, fates) => (
      ReadLimit.sceneOnly,
      null,
    ),
    _ => (under, null),
  };
}

// Whether the site at [at] shows glass over a texture, as the [fates] of the
// sites before it tell: an image of it would hold that glass, and in it a
// frame of the texture.
bool _seesTexture(
  PlanScenery scene,
  PlanBasis basis,
  int at,
  List<SiteFate> fates,
) {
  final site = scene.sites[at];
  final seen = [
    for (var i = 0; i < at; i++)
      if (fates[i] case ShownFate(limit: ReadLimit.sceneOnly))
        if (_liesUnder(scene.sites[i], site)) scene.sites[i],
  ];
  if (seen.isEmpty) return false;
  final ground = _groundOf(scene, basis, GlassRead(site));
  return ground == null || seen.any((other) => other.order >= ground.order);
}

// Why [site]'s read keeps to the backdrop, over content that leaves it
// [limit] for the reason [limited].
LiquidGlassBackdropCause _backdropCause(
  SiteFacts site,
  ReadLimit limit,
  _Apart? limited,
) => switch (limited) {
  _Apart.backdropOnly => site.ask.backdropOnly!,
  _Apart.copiesOff => LiquidGlassBackdropCause.copiesOff,
  _Apart.offScreen => LiquidGlassBackdropCause.offScreen,
  _Apart.overBackdropGlass => LiquidGlassBackdropCause.overBackdropGlass,
  _ when limit != ReadLimit.none => LiquidGlassBackdropCause.undrawableUnder,
  _ => LiquidGlassBackdropCause.fades,
};

bool _seesBackdropGlass(
  PlanScenery scene,
  PlanBasis basis,
  SiteFacts site,
  List<GlassRead> reads,
) {
  final seen = reads.where(
    (read) =>
        read.source is BackdropRead &&
        read.lead.order < site.order &&
        read.members.any(
          (member) => meets(member.ask.drawn, site.ask.reads),
        ),
  );
  if (seen.isEmpty) return false;
  final ground = _groundOf(scene, basis, GlassRead(site));
  return ground == null || seen.any((read) => !_hidden(read, ground));
}

// Whether the sites of [last] show glass over a texture where they did
// ([_seesTexture]): a ground may hide it now, or no longer.
bool _seesSameTextures(GlassPlan last, PlanScenery scene, PlanBasis basis) {
  final fates = last.fates;
  bool over(SiteFate fate) =>
      fate is ShownFate && fate.limit == ReadLimit.sceneOnly;
  if (!fates.any(over)) return true;
  for (final (at, fate) in fates.indexed) {
    if (fate case ShownFate(under: ReadLimit.none, :final limit)
        when limit != ReadLimit.backdropOnly &&
            _seesTexture(scene, basis, at, fates) != over(fate)) {
      return false;
    }
  }
  return true;
}

// Whether each site of [last] keeps to the backdrop over glass that does as
// it did: a ground may hide such glass now, or hide it no more.
bool _seesSameBackdropGlass(
  GlassPlan last,
  PlanScenery scene,
  PlanBasis basis,
) {
  if (!basis.copies) return true;
  final reads = [
    for (final read in last.reads)
      if (read.source is BackdropRead) read,
  ];
  if (reads.isEmpty) return true;
  for (final (at, fate) in last.fates.indexed) {
    final site = scene.sites[at];
    if (fate is! ShownFate || site.ask.backdropOnly != null) continue;
    final saw = switch (fate) {
      LeadFate(
        read: GlassRead(
          source: BackdropRead(
            cause: LiquidGlassBackdropCause.overBackdropGlass,
          ),
        ),
      ) =>
        true,
      _ => false,
    };
    if (_seesBackdropGlass(scene, basis, site, reads) != saw) return false;
  }
  return true;
}

// Whether all the glass of [read] lies below [ground].
bool _hidden(GlassRead read, PlanGround ground) =>
    read.members.last.order < ground.order;

// How many of [reads] before the one at [at] lie below [ground].
int _hiddenBelow(List<GlassRead> reads, int at, PlanGround? ground) {
  if (ground == null) return 0;
  var hidden = 0;
  for (var i = 0; i < at; i++) {
    if (_hidden(reads[i], ground)) hidden++;
  }
  return hidden;
}

// Whether [below]'s glass lies under [read]'s rather than beside it: glass
// beside it stays out of what it reads, NEAR: it does not show a neighbour in
// what it reads at its rim. Glass draws nothing past its clip.
bool _under(GlassRead below, GlassRead read) => below.members.any(
  (held) => read.members.any((member) => _liesUnder(held, member)),
);

bool _liesUnder(SiteFacts held, SiteFacts member) => held.ask.paintsWhere(
  member.ask,
  clip: switch ((held.clip, member.clip)) {
    (final a?, final b?) => a.intersect(b),
    (final a, final b) => a ?? b,
  },
);

// An image draws each read it holds as that read shows in the frame it is
// drawn ([ReadMemo.nested]): one held over a read that reads otherwise now,
// the budget's choice included, or that draws its image again, is drawn
// again where it lies, with every read that draws from it
// ([GlassRead.imageOf]). Reads hold only reads before them, and reads that
// share an image hold the same ones, so they are settled together where
// the first of them is reached.
void _settleNested(
  PlanScenery scene,
  PlanLedger ledger,
  int frame,
  List<GlassRead> reads,
  PlanLedgerEdits edits,
) {
  final drawnFrom = Map<GlassRead, List<GlassRead>>.identity();
  for (final read in reads) {
    if (read.imageOf case final carrier?) {
      (drawnFrom[carrier] ??= [carrier]).add(read);
    }
  }
  final settled = Set<GlassRead>.identity();
  for (final read in reads) {
    final carrier = read.imageOf ?? read;
    if (settled.add(carrier) &&
        edits.writes.containsKey(carrier.lead.id) &&
        _holdsOtherwise(ledger, carrier)) {
      for (final drawn in drawnFrom[carrier] ?? [carrier]) {
        drawn.source = const ImageRead(held: false);
        final memo = edits.writes[drawn.lead.id]!
          ..boughtAt = frame
          ..fresh = null;
        _noteDrawn(scene, memo, drawn);
      }
    }
    edits.writes[read.lead.id]?.nested = _nestedOf(read);
  }
}

List<(Object, bool)> _nestedOf(GlassRead read) => [
  for (final inner in read.nested) (inner.lead.id, inner.source is ImageRead),
];

bool _holdsOtherwise(PlanLedger ledger, GlassRead read) =>
    switch (read.source) {
      ImageRead(held: true) =>
        !_sameNested(ledger.reads[read.lead.id]!.nested, _nestedOf(read)) ||
            read.nested.any(_buys),
      _ => false,
    };

bool _buys(GlassRead read) => switch (read.source) {
  ImageRead(held: false) => true,
  _ => false,
};

bool _sameNested(List<(Object, bool)> a, List<(Object, bool)> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!identical(a[i].$1, b[i].$1) || a[i].$2 != b[i].$2) return false;
  }
  return true;
}

// The room an image of [read] takes: what it reads, and as far around as its
// glass moves over what it shows before the image pays its [rent].
Rect _withRoom(GlassRead read, ReadMemo? memo, int rent, PlanBasis basis) {
  final by = read.movedBy;
  if (by == null || read.lead.ask.look.imageRead?.clip != null) {
    return read.footprint;
  }
  final travel = switch (memo?.lastFootprint?.shift(
    by / basis.devicePixelRatio,
  )) {
    final last? =>
      math.max(
            (last.left - read.footprint.left).abs(),
            (last.top - read.footprint.top).abs(),
          ) *
          rent,
    null => 0.0,
  };
  final doubledLastRoom = switch (memo?.layout?.room) {
    final previous? => 2 * (previous.width - read.footprint.width).abs(),
    null => 0.0,
  };
  return read.footprint
      .inflate(math.max(travel, doubledLastRoom))
      .intersect(read.edge);
}
