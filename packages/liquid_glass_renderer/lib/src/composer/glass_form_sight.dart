part of 'glass_form.dart';

// Walks what a copy replays (`_Replay`) from a ground to a stop, and takes
// each thing it draws with what is done to it on the way.
final class _SightWalk {
  _SightWalk(this.start, this.stop, this.seen, this.glass);

  final int start;
  final int stop;
  final Rect seen;

  // The facts of the glass a slot shows.
  final Map<PlanSite, SiteFacts> glass;

  final _marks = <Object?>[];
  final _places = <Offset>[];
  final _asks = <SiteAsk>[];

  ReadSight from(OpenNode top) {
    _places
      ..add(seen.topLeft)
      ..add(seen.bottomRight);
    _children(top);
    return ReadSight(_marks, _places, _asks);
  }

  // False once the walk reached the stop.
  bool _children(OpenNode node) {
    for (var child = node.first; child != null; child = child.next) {
      if (child.order >= stop) return false;
      if (child is! OpenNode) {
        if (child.order >= start) _leaf(child, node.world);
        continue;
      }
      if (child.end <= start) continue;
      if (!child.holdsComposed &&
          child.end <= stop &&
          !meets(child.bounds, seen)) {
        continue;
      }
      final (marks, places) = (_marks.length, _places.length);
      _effectsOf(child, node.world);
      final (outer, asks) = (_marks.length, _asks.length);
      if (child case SiteNode(facts: SiteFacts(:final id, :final ask))
          when ask.paintsIn(seen)) {
        _marks.add(id);
        _asks.add(ask);
      }
      final goesOn = _children(child);
      if (child is! VolatileZone && _marks.length == outer) {
        assert(_asks.length == asks, 'Glass a sight holds has its mark.');
        _marks.length = marks;
        _places.length = places;
      }
      if (!goesOn) return false;
    }
    return true;
  }

  void _leaf(FormNode leaf, FormWorld world) {
    switch (leaf) {
      // Below it nothing shows, and it is one color all over.
      case GroundNode(:final order, :final color) when order == start:
        _marks.add(color);
      case PictureNode(:final picture?, :final screen):
        if (!meets(screen, seen)) return;
        _marks.add(picture);
        _placeOf(world);
      case OutputNode(:final site):
        if (glass[site]?.ask.paintsIn(seen) ?? true) _marks.add(site);
      case VolatileNode(:final screen):
        if (meets(screen, seen)) _marks.add(Object());
      case PictureNode() || OpenNode():
        break;
    }
  }

  void _effectsOf(OpenNode node, FormWorld outside) {
    if (node is VolatileZone) _marks.add(Object());
    if (identical(node.world.state, outside.state)) return;
    // What clips the ground cuts nothing a copy over it shows.
    if (node is ClipNode && (node.order < start || node.holds(seen))) return;
    for (
      StateChain? link = node.world.state;
      link != null && !identical(link, outside.state);
      link = link.parent
    ) {
      _marks.add(link.token);
    }
    _placeOf(outside);
  }

  void _placeOf(FormWorld world) {
    final m = world.base.storage;
    final FormWorld(:dx, :dy) = world;
    _places.add(
      Offset(m[0] * dx + m[4] * dy + m[12], m[1] * dx + m[5] * dy + m[13]),
    );
    final turns = m[3] != 0 || m[7] != 0 || m[15] != 1;
    if (turns || m[0] != 1 || m[1] != 0 || m[4] != 0 || m[5] != 1) {
      _marks
        ..add(m[0])
        ..add(m[1])
        ..add(m[4])
        ..add(m[5]);
    }
    if (turns) _marks.add(Object());
  }
}
