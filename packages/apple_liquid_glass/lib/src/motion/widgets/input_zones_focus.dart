part of 'input_zones.dart';

/// Tab order of the zones: every target in the order of the zones, or,
/// for a host of one stop, the entry alone besides the focused node.
class _ZonesTraversal<T extends Object>(final _InputZonesState<T> host)
    extends OrderedTraversalPolicy {
  @override
  Iterable<FocusNode> sortDescendants(
    Iterable<FocusNode> descendants,
    FocusNode currentNode,
  ) {
    final sorted = super.sortDescendants(descendants, currentNode);
    if (host.widget.stops == InputZoneStops.each) return sorted;
    final zones = {for (final zone in host._zones.values) zone.node};
    final entry = host._entry();
    return [
      for (final node in sorted)
        if (!zones.contains(node) || node == entry || node == currentNode) node,
    ];
  }
}

/// How focus moves among a host's zones: the zone Tab enters, the arrows,
/// Home and End.
extension _ZonesFocus<T extends Object> on _InputZonesState<T> {
  /// The node Tab enters a host of one stop at: the current zone's, else
  /// the one focused last, else the first target's.
  FocusNode? _entry() {
    _ZoneState<T>? first;
    _ZoneState<T>? last;
    for (final zone in widget.zones) {
      final state = _zones[zone.id];
      if (state == null || !_traversable(state)) continue;
      if (zone.id == widget.current) return state.node;
      first ??= state;
      if (zone.id == _lastFocused) last = state;
    }
    return (last ?? first)?.node;
  }

  // What can take focus for the keys, whether or not Tab visits it.
  bool _traversable(_ZoneState<T> zone) =>
      zone.node.canRequestFocus && zone.target.acts;

  void _moveTo(_ZoneState<T> zone) {
    zone.node.requestFocus();
    if (widget.activatesOnMove &&
        zone.target.takes.contains(InputKind.activation)) {
      zone.target.activate(InputSource.keyboard);
    }
  }

  void _moveFocus(_ZoneState<T> from, TraversalDirection direction) {
    final next = switch (widget.arrows) {
      InputZoneArrows.horizontal => _along(from, direction, Axis.horizontal),
      InputZoneArrows.vertical => _along(from, direction, Axis.vertical),
      InputZoneArrows.grid => _nearest(from, direction),
    };
    if (next != null) {
      _moveTo(next);
      return;
    }
    if (widget.onEdge?.call(from.id, direction) ?? false) return;
    from.node.focusInDirection(direction);
  }

  _ZoneState<T>? _along(
    _ZoneState<T> from,
    TraversalDirection direction,
    Axis axis,
  ) {
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final step = switch ((axis, direction)) {
      (Axis.horizontal, TraversalDirection.right) => rtl ? -1 : 1,
      (Axis.horizontal, TraversalDirection.left) => rtl ? 1 : -1,
      (Axis.vertical, TraversalDirection.down) => 1,
      (Axis.vertical, TraversalDirection.up) => -1,
      _ => 0,
    };
    if (step == 0) return null;
    final zones = widget.zones;
    final start = zones.indexWhere((zone) => zone.id == from.id);
    if (start < 0) return null;
    for (var i = start + step; i >= 0 && i < zones.length; i += step) {
      final zone = _zones[zones[i].id];
      if (zone != null && _traversable(zone)) return zone;
    }
    return null;
  }

  // The nearest zone the arrow points at in the row or the column of
  // [from]: one that overlaps it across the arrow by more than half of the
  // smaller of the two. A zone further along in another row is not the next
  // one in reading order, so the arrow finds nothing there and the host is
  // asked ([InputZones.onEdge]).
  _ZoneState<T>? _nearest(_ZoneState<T> from, TraversalDirection direction) {
    final origin = from.frame?.rect;
    if (origin == null) return null;
    final horizontal =
        direction == TraversalDirection.left ||
        direction == TraversalDirection.right;
    _ZoneState<T>? best;
    var bestAlong = double.infinity;
    var bestAcross = double.infinity;
    for (final zone in _zones.values) {
      if (identical(zone, from) || !_traversable(zone)) continue;
      final rect = zone.frame?.rect;
      if (rect == null) continue;
      final shared = horizontal
          ? math.min(rect.bottom, origin.bottom) -
                math.max(rect.top, origin.top)
          : math.min(rect.right, origin.right) -
                math.max(rect.left, origin.left);
      final smaller = horizontal
          ? math.min(rect.height, origin.height)
          : math.min(rect.width, origin.width);
      if (shared <= smaller / 2) continue;
      final d = rect.center - origin.center;
      final (along, across) = switch (direction) {
        TraversalDirection.up => (-d.dy, d.dx.abs()),
        TraversalDirection.down => (d.dy, d.dx.abs()),
        TraversalDirection.left => (-d.dx, d.dy.abs()),
        TraversalDirection.right => (d.dx, d.dy.abs()),
      };
      if (along <= precisionErrorTolerance) continue;
      if (along < bestAlong || (along == bestAlong && across < bestAcross)) {
        best = zone;
        bestAlong = along;
        bestAcross = across;
      }
    }
    return best;
  }

  void _toEnd(_ZoneState<T> from, {required bool last}) {
    final order = [
      for (final zone in widget.zones)
        if (_zones[zone.id] case final state? when _traversable(state)) state,
    ];
    final target = last ? order.lastOrNull : order.firstOrNull;
    if (target != null && !identical(target, from)) _moveTo(target);
  }

  void _hostFocused(bool focused) {
    if (!focused || !(widget.focusNode?.hasPrimaryFocus ?? false)) return;
    _entry()?.requestFocus();
  }
}

/// The keys that move focus among the zones, below a zone's own.
const Map<ShortcutActivator, Intent> _zoneMoves = {
  SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(
    TraversalDirection.left,
  ),
  SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(
    TraversalDirection.right,
  ),
  SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
    TraversalDirection.up,
  ),
  SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
    TraversalDirection.down,
  ),
  SingleActivator(LogicalKeyboardKey.home): _ZoneEndIntent(last: false),
  SingleActivator(LogicalKeyboardKey.end): _ZoneEndIntent(last: true),
};

/// Moves focus to the first or the last zone: Home and End.
class const _ZoneEndIntent({required final bool last}) extends Intent {}

class _ZoneMove<T extends Object>(final _ZoneState<T> zone)
    extends Action<DirectionalFocusIntent> {
  @override
  Object? invoke(DirectionalFocusIntent intent) {
    zone.host._moveFocus(zone, intent.direction);
    return null;
  }
}

class _ZoneEnd<T extends Object>(final _ZoneState<T> zone)
    extends Action<_ZoneEndIntent> {
  @override
  Object? invoke(_ZoneEndIntent intent) {
    zone.host._toEnd(zone, last: intent.last);
    return null;
  }
}

/// Type select: a printable character typed while a zone has the focus.
extension _ZoneTyping<T extends Object> on _ZoneState<T> {
  KeyEventResult _typed(FocusNode node, KeyEvent event) {
    final onType = host.widget.onType;
    if (onType == null ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final character = event.character;
    final keyboard = HardwareKeyboard.instance;
    if (character == null ||
        character.trim().isEmpty ||
        KeyboardUse.isShortcut(keyboard) ||
        _bound(event, keyboard)) {
      return KeyEventResult.ignored;
    }
    final clock = target.clock;
    final time = clock.stamp(event.timeStamp);
    var handled = false;
    clock.input(time, () => handled = onType(id, character, time));
    return handled ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  // Whether a Shortcuts above the zone binds the key: the app's intent, or
  // the zone's own, goes first.
  bool _bound(KeyEvent event, HardwareKeyboard keyboard) {
    var bound = false;
    context.visitAncestorElements((element) {
      final widget = element.widget;
      if (widget is Shortcuts &&
          widget.shortcuts.keys.any(
            (activator) => activator.accepts(event, keyboard),
          )) {
        bound = true;
      }
      return !bound;
    });
    return bound;
  }
}
