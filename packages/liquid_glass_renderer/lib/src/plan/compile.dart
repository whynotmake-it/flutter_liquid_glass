import 'dart:math' as math;
import 'dart:ui';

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
}

// Why [site], over content that leaves its read [limit] for the reason
// [limited], never joins a read, or null where it may.
_Apart? _alone(SiteFacts site, ReadLimit limit, _Apart? limited) {
  final own = site.ask.noJoin;
  if (own != null && own != NoJoin.scaled) return _Apart.noJoin;
  if (limit == ReadLimit.backdropOnly) return limited;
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
_Apart? _apart(GlassRead read, SiteFacts site, PlanBasis basis) {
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
  _decideFates(scene, basis, reads, fates, told);
  for (final read in reads) {
    read.geometryKind = geometryKindOf(read.glass);
  }
  _resolveLayouts(basis, reads);
  final dueAt = _chooseSources(scene, ledger, basis, frame, reads, edits);
  final issued = _keepBudget(ledger, basis, frame, reads, edits, told);
  _settleNested(ledger, frame, reads, edits);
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
  final edits = PlanLedgerEdits();
  final changes = Map<GlassRead, bool>.identity();
  bool nestedChanged(GlassRead inner) => changes[inner]!;
  var dueAt = _never;
  for (final read in last.reads) {
    if (read.source is BackdropRead) continue;
    final memo = ledger.reads[read.lead.id];
    if (memo == null ||
        scene.passesUnder(read.stop, read.footprint, flat: read.flat) !=
            read.passesUnder) {
      return null;
    }
    final changed = _changedUnder(scene, read, memo, nestedChanged);
    if (changed && read.source is ImageRead) return null;
    changes[read] = changed;
    final changedAt = changed ? frame : memo.changedAt;
    if (read.source case SceneRead(:final wait?)) {
      dueAt = math.min(dueAt, changedAt + wait);
    }
    edits.writes[read.lead.id] = memo.seen(frame, changedAt: changedAt);
  }
  if (frame >= dueAt) return null;
  for (final MapEntry(key: read, value: changed) in changes.entries) {
    _showAgain(read, changed: changed);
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

// Whether what [read] shows changed this frame: something its copy replays
// changed over the room its image holds ([memo]) or else its footprint, its
// copy stops elsewhere, or a read it holds changed ([nestedChanged]).
bool _changedUnder(
  PlanScenery scene,
  GlassRead read,
  ReadMemo? memo,
  bool Function(GlassRead inner) nestedChanged,
) =>
    scene.dirty.meets(read.stop, memo?.layout?.room ?? read.footprint) ||
    read.lead.copyFloorMoved ||
    read.nested.any(nestedChanged);

// Decides each site's fate in paint order: hidden, follower or lead.
void _decideFates(
  PlanScenery scene,
  PlanBasis basis,
  List<GlassRead> reads,
  List<SiteFate> fates,
  List<String>? notes,
) {
  final screen = basis.screen;
  final view = ViewPixels(basis.devicePixelRatio);
  final sites = scene.sites;
  for (var at = 0; at < sites.length; at++) {
    final site = sites[at];
    if (site.ask.hidden ||
        !view.holdsPixels(site.drawnInClip.intersect(screen))) {
      fates.add(const HiddenFate());
      continue;
    }
    final under = scene.limitUnder(site);
    final (limit, limited) = _limitOf(site, reads, under, basis.copies);
    GlassRead? joined;
    if (_alone(site, limit, limited) case final why?) {
      notes?.add(_note(why, site, null, scene, basis));
    } else {
      for (var i = reads.length - 1; i >= 0; i--) {
        final read = reads[i];
        final bandLeads = read.lead.isBand;
        final overGlass = read.glassMembers.any(
          (m) => meets(m.ask.drawn, site.ask.drawn),
        );
        if (overGlass) {
          notes?.add('${site.id}: overlaps');
          break;
        }
        final why = _apart(read, site, basis);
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
      fates.add(FollowFate(joined, under: under));
      continue;
    }
    final read = GlassRead(site)..limit = limit;
    if (limit.keepsToBackdrop(
      noScene: site.readsNoScene,
      pointwise: site.ask.pointwise,
    )) {
      read.source = BackdropRead(cause: _backdropCause(site, limit, limited));
    }
    reads.add(read);
    fates.add(LeadFate(read, under: under));
  }
}

// Decides the reads each copy holds and its lattice, rects and frost.
void _resolveLayouts(PlanBasis basis, List<GlassRead> reads) {
  for (var i = 0; i < reads.length; i++) {
    final read = reads[i];
    if (read.source is BackdropRead) continue;
    var frostLeftOut = 0.0;
    for (var j = 0; j < i; j++) {
      final below = reads[j];
      if (below.source is BackdropRead || !_under(below, read)) continue;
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
        frostLeftOut = math.max(frostLeftOut, bandFrost);
        continue;
      }
      read.nested.add(below);
      read.nesting = math.max(read.nesting, below.nesting + 1);
    }
    final lead = read.lead.ask.look;
    final imageRead = lead.imageRead;
    read.layout = ReadLayout.resolve(
      devicePixelRatio: basis.devicePixelRatio,
      askedShare: read.askedShare,
      atScreen: !_nestsAtOwnGrid(read),
      reads: read.footprint,
      screen: basis.screen,
      clip: read.lead.clip,
      nestsGlass: read.nested.isNotEmpty,
      shaderFrost: read.bandPainter == null ? lead.need.shaderFrost : 0,
      frostLeftOut: frostLeftOut,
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
  final screen = basis.screen;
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
      read.changed = true;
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
    final last = memo?.layout;
    final force = basis.policy.forceSource?.call(read, frame);
    var room = last?.room;
    final changed =
        _changedUnder(scene, read, memo, (inner) => inner.changed) ||
        (last != null && !last.drawsLike(layout));
    read.changed = changed;
    next
      ..changedAt = changed
          ? frame
          : memo?.changedAt ?? scene.lastChangedUnder(read.stop, read.footprint)
      ..misses = memo?.misses ?? 0
      ..boughtEarly = memo?.boughtEarly ?? false;
    read.passesUnder = scene.passesUnder(
      read.stop,
      read.footprint,
      flat: read.flat,
    );
    final rent = basis.policy.imageRent(
      read.footprint,
      read.askedShare,
      devicePixelRatio: basis.devicePixelRatio,
      passes: read.sparedPasses,
    );
    var boughtAt = memo?.boughtAt;
    if (room != null &&
        (force == ReadForce.scene ||
            changed ||
            !last!.servesAsImage(
              layout,
              screen,
              held: read.inFrame?.held,
              blursInPlace: read.imageBlursInPlace,
            ))) {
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
      room = _withRoom(read, early ? null : memo, rent, screen);
      boughtAt = frame;
      if (early) next.boughtEarly = true;
    } else if (allowed && force == ReadForce.scene) {
      read.source = const SceneRead();
    } else if (allowed) {
      read.source = SceneRead(wait: need);
      dueAt = math.min(dueAt, next.changedAt + need);
    }
    if (room != null) {
      read.layout = layout.withRoom(
        room,
        screen,
        held: read.inFrame?.held,
        blursInPlace: read.imageBlursInPlace,
      );
    }
    next
      ..layout = read.layout
      ..boughtAt = boughtAt;
    edits.writes[id] = next;
  }
  return dueAt;
}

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
  final nestedChanged = first.nested.any((inner) => inner.changed);
  final changed =
      scene.dirty.meets(stop, lastRoom?.expandToInclude(shown) ?? shown) ||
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
  final serves =
      !changed &&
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
    final next = ReadMemo()
      ..seenAt = frame
      ..lastFootprint = read.footprint
      ..changedAt = changedAt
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
        );
      next.boughtAt = serves ? last!.boughtAt : frame;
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
  PlanLedger ledger,
  PlanBasis basis,
  int frame,
  List<GlassRead> reads,
  PlanLedgerEdits edits,
  List<String>? notes,
) {
  final PlanBasis(:policy, :screen) = basis;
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
      ..layout = read.layout.withRoom(
        _withRoom(read, ledger.reads[id], rent, screen),
        screen,
        held: read.inFrame?.held,
        blursInPlace: read.imageBlursInPlace,
      );
    edits.writes[id]!
      ..layout = read.layout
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

// What [site]'s read is left, over layers that leave it [under], and why
// where that is the backdrop alone.
(ReadLimit, _Apart?) _limitOf(
  SiteFacts site,
  List<GlassRead> reads,
  ReadLimit under,
  bool copies,
) {
  if (site.ask.backdropOnly != null) {
    return (ReadLimit.backdropOnly, _Apart.backdropOnly);
  }
  if (!copies) return (ReadLimit.backdropOnly, _Apart.copiesOff);
  if (_seesBackdropGlass(site, reads)) {
    return (ReadLimit.backdropOnly, _Apart.overBackdropGlass);
  }
  return (
    under,
    under == ReadLimit.backdropOnly ? _Apart.limited : null,
  );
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
  _Apart.overBackdropGlass => LiquidGlassBackdropCause.overBackdropGlass,
  _ when limit != ReadLimit.none => LiquidGlassBackdropCause.undrawableUnder,
  _ => LiquidGlassBackdropCause.fades,
};

bool _seesBackdropGlass(SiteFacts site, List<GlassRead> reads) => reads.any(
  (read) =>
      read.source is BackdropRead &&
      read.members.any(
        (member) => meets(member.ask.drawn, site.ask.reads),
      ),
);

// Whether [below]'s glass lies under [read]'s rather than beside it: glass
// beside it stays out of what it reads, NEAR: it does not show a neighbour in
// what it reads at its rim. Glass draws nothing past its clip.
bool _under(GlassRead below, GlassRead read) {
  for (final held in below.members) {
    final heldDrawn = held.drawnInClip;
    for (final member in read.members) {
      if (meets(heldDrawn, member.drawnInClip)) return true;
    }
  }
  return false;
}

/// Whether [read]'s copy holds the glass under it at the copy's own pixels,
/// the glass's shader drawing a fragment for each of them, rather than at
/// the screen's: glass holding more glass in turn takes its fragments for
/// device pixels.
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
bool _nestsAtOwnGrid(GlassRead read) => read.nested.every(
  (inner) =>
      inner.nested.isEmpty &&
      inner.members.every((m) => m.ask.look.glass != null),
);

// An image draws each read it holds as that read shows in the frame it is
// drawn ([ReadMemo.nested]): one held over a read that reads otherwise now,
// the budget's choice included, or that draws its image again, is drawn
// again where it lies, with every read that draws from it
// ([GlassRead.imageOf]). Reads hold only reads before them, and reads that
// share an image hold the same ones, so they are settled together where
// the first of them is reached.
void _settleNested(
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
        edits.writes[drawn.lead.id]!.boughtAt = frame;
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

Rect _withRoom(GlassRead read, ReadMemo? memo, int rent, Rect screen) {
  if (read.changed || read.lead.ask.look.imageRead?.clip != null) {
    return read.footprint;
  }
  final travel = switch (memo?.lastFootprint) {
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
      .intersect(screen);
}
