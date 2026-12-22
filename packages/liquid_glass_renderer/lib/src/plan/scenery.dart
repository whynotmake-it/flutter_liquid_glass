import 'dart:math' as math;
import 'dart:ui';

import 'package:liquid_glass_renderer/src/painting/rects.dart' as rects;
import 'package:liquid_glass_renderer/src/plan/compile.dart';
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

  /// The frame something meeting [footprint] before [order] last changed, or
  /// the frame the scenery began.
  int lastChangedUnder(int order, Rect footprint);

  /// The passes a copy of [footprint] takes for what lies in it before [order],
  /// beyond its own: each opacity, filter or mask there is a layer drawn
  /// apart. A [flat] copy leaves out what its glass's blur hides.
  int passesUnder(int order, Rect footprint, {required bool flat});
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
  /// cut off, each along the side that leaves the most: a rect around [keep],
  /// which none of them [meets].
  Rect cut(int before, Rect room, {required Rect keep}) {
    var left = room;
    for (var i = 0; i < _count; i++) {
      final span = _rects[i];
      if (_orders[i] >= before || !rects.meets(span, left)) continue;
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
}
