part of 'input_zones.dart';

// A sliding host moves the touch off a zone as the finger leaves it, so its
// hit test is the one test of inside: a zone's interactions hold the finger
// for as long as they hear it.
const _whileHeard = PressReach(holdMargin: double.infinity);

class const _Zone<T extends Object>({
  required final _InputZonesState<T> host,
  required final InputZone<T> zone,
  required final int order,
  super.key,
}) extends StatefulWidget {
  @override
  State<_Zone<T>> createState() => _ZoneState<T>();
}

/// One zone's session, focus node, hit target and semantics anchor.
///
/// The zone keeps none of its states. They live in the host's
/// [InputZonesController], by zone id, and the zone writes them through its
/// host.
class _ZoneState<T extends Object>() extends State<_Zone<T>> {
  late final _ZoneTarget<T> target = _ZoneTarget<T>(this);
  FocusNode? _own;
  _RenderZoneAnchor<T>? _anchor;
  Offset _origin = Offset.zero;
  Size _size = Size.zero;

  // Whether the zone was live when the frames last changed.
  bool _described = false;

  InputZone<T> get zone => widget.zone;

  FocusNode get node =>
      zone.focusNode ?? (_own ??= FocusNode(debugLabel: 'InputZone $id'));

  T get id => zone.id;

  _InputZonesState<T> get host => widget.host;

  InputZonesController<T> get _controller => host.controller;

  InputZoneFrame? get frame => host._frameOf(id);

  /// Whether the zone is there for input and accessibility now.
  bool get live => frame?.live ?? false;

  /// Whether the zone takes input now.
  bool get takesInput => zone.enabled && live;

  MouseCursor get cursor =>
      target.cursor(zone.mouseCursor, _controller._statesOf(id));

  @override
  void initState() {
    super.initState();
    host._zones[id] = this;
    _syncNode();
  }

  @override
  void didUpdateWidget(_Zone<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    target.update(
      interactions: zone.interactions,
      enabled: zone.enabled,
      adjustRange: zone.adjustRange,
    );
    _syncNode();
  }

  @override
  void dispose() {
    target.dispose();
    if (identical(host._zones[id], this)) host._zones.remove(id);
    _controller._forget(host, id);
    if (target.hasFocus) _controller._focus(host, id, focused: false);
    _own?.dispose();
    super.dispose();
  }

  // Whether the zone may take focus, as of the last time its frame could
  // be read: the semantics are described inside a layout, where it cannot.
  bool _focusable = false;

  void _syncNode() {
    _focusable = zone.focusable && takesInput;
    node.canRequestFocus = _focusable;
    node.skipTraversal = target.skipsTraversal;
  }

  void _publish() {
    host._write(zone, inputStates: target.inputStates, notify: true);
    _anchor?.cursorChanged();
  }

  // Whether the next focus is the one the zone takes as it appears.
  late bool _autofocuses = zone.autofocus;

  void _focusChanged(bool focused) {
    target.hasFocus = focused;
    _controller._focus(host, id, focused: focused);
    if (focused) {
      host._lastFocused = id;
      if (!_autofocuses && KeyboardUse.inUse) host._reveal(this);
    }
    _autofocuses = false;
    _anchor?.markNeedsSemanticsUpdate();
  }

  /// [input], given in the host's coordinates, in the zone's: its rect's
  /// top left is the origin, read at this input.
  InteractionInput _local(InteractionInput input) {
    if (frame case final frame?) {
      _origin = frame.rect.topLeft;
      _size = frame.rect.size;
    }
    final local = input.shifted(-_origin);
    return switch (local) {
      PointerDownInput() => local.copyWith(
        regionSize: _size,
        reach: host.widget.slides ? _whileHeard : zone.reach,
      ),
      PointerMoveInput() => local.copyWith(
        regionBox: _inHostBox(local.regionBox),
      ),
      PointerUpInput() => local.copyWith(
        regionBox: _inHostBox(local.regionBox),
      ),
      _ => local,
    };
  }

  Rect _inHostBox(Rect hostBox) => (hostBox.topLeft + _origin) & _size;

  /// The zone's hit rectangle now, in the host's coordinates.
  Rect get bounds {
    final frame = this.frame;
    if (frame == null) return Rect.zero;
    return zone.reach.hitRect(frame.rect);
  }

  @override
  Widget build(BuildContext context) {
    if (!zone.focusable) return _ZoneAnchor<T>(state: this);
    final own = target.shortcuts(
      Directionality.maybeOf(context) ?? TextDirection.ltr,
    );
    return Actions(
      actions: target.actions,
      child: Shortcuts(
        includeSemantics: false,
        // The zone's own keys win over the arrows that move between zones.
        shortcuts: own.isEmpty ? _zoneMoves : {..._zoneMoves, ...own},
        child: FocusTraversalOrder(
          order: NumericFocusOrder(widget.order.toDouble()),
          child: Focus(
            focusNode: node,
            autofocus: zone.autofocus,
            includeSemantics: false,
            onFocusChange: _focusChanged,
            onKeyEvent: host.widget.onType == null ? null : _typed,
            child: _ZoneAnchor<T>(state: this),
          ),
        ),
      ),
    );
  }
}
