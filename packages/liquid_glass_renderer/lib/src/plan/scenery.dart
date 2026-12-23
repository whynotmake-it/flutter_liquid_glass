import 'dart:math' as math;
import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/rects.dart' as rects;
import 'package:liquid_glass_renderer/src/plan/compile.dart';
import 'package:liquid_glass_renderer/src/plan/plan_result.dart';
import 'package:liquid_glass_renderer/src/plan/site_ask.dart';
import 'package:meta/meta.dart';

/// All [compilePlan] needs of a frame. A form answers from a layer tree; a test
/// answers from a generated scene, ten thousand scenes in seconds.
abstract interface class PlanScenery {
  /// The frame's sites in paint order.
  List<SiteFacts> get sites;

  /// Whether [sites] are the last frame's, in that order, each asking what
  /// it asked under the same clips and state, over the same glass: what a
  /// plan of the last frame needs to stand for this one.
  bool get sitesAsBefore;

  /// What changed this frame.
  DirtyLog get dirty;

  /// What the content under [site] allows a read over it to be.
  ReadLimit limitUnder(SiteFacts site);

  /// What makes [limitUnder] of [site] what it is, for a person, if anything.
  String? whyLimited(SiteFacts site);

  /// The last ground painted before [order] that glass which draws [drawn] and
  /// reads [footprint] lies on, or null: the [PlanGround.isPage] of that
  /// glass, the last of it at [glass] in paint order, or a ground that hides
  /// all under it inside [copied] and that no clip around it cuts inside
  /// [footprint].
  PlanGround? groundUnder(
    int order,
    Rect copied,
    Rect footprint, {
    required int glass,
    required Rect drawn,
  });

  /// What a copy of [seen] shows of what lies in it from [ground] to before
  /// [order].
  ReadSight sightOver(PlanGround ground, int order, Rect seen);

  /// The frame something meeting [footprint] before [order] last changed, or
  /// the frame the scenery began: nothing below [ground] counts, if any.
  int lastChangedUnder(int order, Rect footprint, {PlanGround? ground});

  /// Where on the screen lies what the copy of [read] leaves out
  /// ([GlassRead.leavesOut]).
  Iterable<Rect> leftOutOf(GlassRead read);

  /// The passes a copy of [footprint] takes for what lies in it before [order],
  /// beyond its own: each opacity, filter or mask there is a layer drawn
  /// apart. A [flat] copy leaves out what its glass's blur hides, and one
  /// over a [ground] what lies below it.
  int passesUnder(
    int order,
    Rect footprint, {
    required bool flat,
    PlanGround? ground,
  });
}

/// An opaque ground glass lies on (`LiquidGlassGroundLayer`): the page, sheet
/// or card that hides all below it.
abstract interface class PlanGround {
  /// Its place in paint order.
  int get order;

  /// Where on the screen, in whole device pixels, nothing below it shows, in
  /// logical pixels: of a page, wherever it is, the part off the screen and
  /// what a clip around it hides included.
  Rect get shown;

  /// Whether it is as large as the screen, and the glass on it is held by all
  /// that holds it.
  ///
  /// Such a page covers the screen at rest, and its glass shows the page and
  /// nothing else. NEAR: it goes on to as the page slides, though the glass
  /// near an edge of it then lies as near to what lies past that edge, and
  /// near a corner to what shows where the corner is round: it mirrors the
  /// page there, as it does at the edge of the screen.
  bool get isPage;

  /// The clips around it on the screen, or null for none.
  Rect? get clip;
}

/// What a copy shows, in values two frames compare: the same but for a move
/// of all of it, it draws the same pixels as far aside.
final class ReadSight {
  /// A sight of [marks] and the glass that asks for [asks], drawn where
  /// [places] say, in paint order, all of it [moved] since.
  const ReadSight(
    this.marks,
    this.places,
    this.asks, {
    this.moved = Offset.zero,
  });

  /// What it holds and what is done to it, each equal while it draws the
  /// same: the pictures, and the clips, fades and filters around them.
  final List<Object?> marks;

  /// Where on the screen that lay as the sight was taken, in logical pixels.
  final List<Offset> places;

  /// What the glass it holds asked for as the sight was taken.
  final List<SiteAsk> asks;

  /// How far all of it moved since the sight was taken, in logical pixels.
  final Offset moved;

  static const double _slack = 1e-3;

  static bool _near(Offset a, Offset b) =>
      (a.dx - b.dx).abs() <= _slack && (a.dy - b.dy).abs() <= _slack;

  /// This sight with all of it moved on by [by], in logical pixels.
  ///
  /// The places stay those it was taken at, so what each move rounds off
  /// never adds up.
  ReadSight movedBy(Offset by) => by == Offset.zero
      ? this
      : ReadSight(marks, places, asks, moved: moved + by);

  /// Whether this, just taken, shows what [other] does.
  bool shows(ReadSight other) {
    if (marks.length != other.marks.length ||
        places.length != other.places.length ||
        asks.length != other.asks.length) {
      return false;
    }
    final by = other.moved;
    for (var i = 0; i < places.length; i++) {
      if (!_near(places[i], other.places[i] + by)) return false;
    }
    for (var i = 0; i < marks.length; i++) {
      if (marks[i] != other.marks[i]) return false;
    }
    for (var i = 0; i < asks.length; i++) {
      final step = asks[i].movedFrom(other.asks[i]);
      if (step == null || !_near(step, by)) return false;
    }
    return true;
  }
}

/// Order and rect of what changed this frame: old and new bounds of a changed
/// leaf, every volatile leaf and a site whose output moved.
///
/// Past [capacity] spans merge, which only ever says more changed than did.
final class DirtyLog {
  /// Spans kept before they merge.
  static const int capacity = 16;

  final _orders = List<int>.filled(capacity, 0);
  final _rects = List<Rect>.filled(capacity, Rect.zero);
  int _count = 0;

  /// Whether nothing changed.
  bool get isEmpty => _count == 0;

  /// How many spans are kept.
  int get length => _count;

  /// The kept spans: the first order each holds and its rect.
  @visibleForTesting
  List<(int, Rect)> get debugSpans => [
    for (var i = 0; i < _count; i++) (_orders[i], _rects[i]),
  ];

  /// Forgets the last frame.
  void clear() => _count = 0;

  /// Notes that what lies at [order] changed inside [rect].
  ///
  /// A rect a span of no later order holds says nothing [meets] does not
  /// already answer, and is not kept. Past [capacity], [rect] joins the span
  /// it grows least.
  void add(int order, Rect rect) {
    if (rect.isEmpty) return;
    for (var i = 0; i < _count; i++) {
      if (_orders[i] <= order && rects.encloses(_rects[i], rect)) return;
    }
    if (_count < capacity) {
      _orders[_count] = order;
      _rects[_count] = rect;
      _count++;
      return;
    }
    var least = 0;
    var leastGrowth = double.infinity;
    for (var i = 0; i < _count; i++) {
      final span = _rects[i];
      final growth = _area(span.expandToInclude(rect)) - _area(span);
      if (growth < leastGrowth) {
        least = i;
        leastGrowth = growth;
      }
    }
    _orders[least] = math.min(_orders[least], order);
    _rects[least] = _rects[least].expandToInclude(rect);
  }

  static double _area(Rect rect) => rect.width * rect.height;

  /// What is left of [room] once every span before [before] that meets it is
  /// cut off, each along the side that leaves the most: a rect around [keep].
  /// A span that [meets] [keep] cuts nothing.
  Rect cut(int before, Rect room, {required Rect keep}) {
    var left = room;
    for (var i = 0; i < _count; i++) {
      final span = _rects[i];
      if (_orders[i] >= before ||
          !rects.meets(span, left) ||
          rects.meets(span, keep)) {
        continue;
      }
      final Rect(left: l, top: t, right: r, bottom: b) = left;
      left = [
        if (span.right <= keep.left) Rect.fromLTRB(span.right, t, r, b),
        if (span.left >= keep.right) Rect.fromLTRB(l, t, span.left, b),
        if (span.bottom <= keep.top) Rect.fromLTRB(l, span.bottom, r, b),
        if (span.top >= keep.bottom) Rect.fromLTRB(l, t, r, span.top),
      ].fold(keep, (most, part) => _area(part) > _area(most) ? part : most);
    }
    return left;
  }

  /// Whether a span before [before] meets [footprint].
  bool meets(int before, Rect footprint) {
    for (var i = 0; i < _count; i++) {
      if (_orders[i] >= before) continue;
      if (rects.meets(_rects[i], footprint)) return true;
    }
    return false;
  }

  /// The spans before [before] that meet [footprint].
  List<Rect> under(int before, Rect footprint) => [
    for (var i = 0; i < _count; i++)
      if (_orders[i] < before && rects.meets(_rects[i], footprint)) _rects[i],
  ];
}
