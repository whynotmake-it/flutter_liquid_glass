part of 'bar.dart';

/// One item's input: a press that lifts its capsule under the finger and
/// calls the item, or, for an item with a menu, the lift alone (the menu's
/// source takes the touch) and the keys that open the menu.
final class _ItemInput(final Object id) {
  /// What a tap, Space or Enter calls; for an item with a menu, null opens
  /// the menu.
  VoidCallback? onPressed;

  /// Opens the item's menu from the keyboard and assistive technology.
  final menu = GlassMenuController();

  /// Drives the item's island: a touch on the item lifts its capsule's body.
  final island = GlassIslandController();

  late final List<Interaction> press = [
    PressInteraction(onTap: (_) => onPressed?.call()),
    FollowInteraction(island.press),
  ];

  late final List<Interaction> menuSource = [
    CommandInteraction(onActivate: (_) => (onPressed ?? menu.open)()),
    FollowInteraction(island.press),
  ];

  // The item's statesController, and what it hears: the states of the
  // item's zone in [_zones], its overflow row's highlight, and what the item
  // says.
  WidgetStatesController? _states;
  InputZonesController<Object>? _zones;
  ValueListenable<Set<WidgetState>>? _zone;
  var _enabled = true;
  var _selected = false;
  var _highlighted = false;

  /// Writes the item's states into [controller] as its zone in [zones]
  /// changes, and as it is [enabled] and [selected] now.
  void follow(
    WidgetStatesController? controller,
    InputZonesController<Object> zones, {
    required bool enabled,
    required bool selected,
  }) {
    if (controller == null || !identical(zones, _zones)) _stopStates();
    if (controller != null && _zone == null) {
      _zones = zones;
      _zone = zones.states(id)..addListener(_write);
    }
    _states = controller;
    _enabled = enabled;
    _selected = selected;
    _write();
  }

  /// The item's row in the overflow menu gains or loses the highlight.
  void highlight(bool highlighted) {
    _highlighted = highlighted;
    _write();
  }

  // The view that shows the item's zoom source at its capsule.
  _CapsuleSource? _zoom;

  /// Shows [source] where [bar] draws the item's capsule
  /// ([GlassBarButton.zoomSource]), or no source for null.
  void zoomFrom(_Bar bar, MotionSource? source) {
    if (source == null) {
      _zoom?.leave();
      _zoom = null;
      return;
    }
    final zoom = _zoom ??= _CapsuleSource(bar, id, source: source);
    zoom.source = source;
    zoom.join();
  }

  /// Whether a page or sheet zoomed out of the item holds its zoom source.
  bool get zoomHeld => _zoom?.source.isHidden ?? false;

  /// Stops writing the item's states and showing its zoom source: the bar
  /// no longer builds it, or its zones go.
  void detach() {
    _stopStates();
    _zoom?.leave();
    _zoom = null;
  }

  void _stopStates() {
    _zone?.removeListener(_write);
    _zone = null;
    _zones = null;
    _states = null;
    _highlighted = false;
  }

  void _write() {
    final controller = _states;
    if (controller == null) return;
    final states = _itemStates(
      _zone?.value ?? const {},
      enabled: _enabled,
      selected: _selected,
      highlighted: _highlighted,
    );
    if (!setEquals(controller.value, states)) controller.value = states;
  }
}

// An item's states: what its zone hears but disabled and selected, pressed
// while its overflow row is [highlighted], and disabled and selected as the
// item says.
Set<WidgetState> _itemStates(
  Set<WidgetState> zone, {
  required bool enabled,
  required bool selected,
  bool highlighted = false,
}) => {
  for (final state in zone)
    if (state != WidgetState.disabled && state != WidgetState.selected) state,
  if (highlighted) WidgetState.pressed,
  if (!enabled) WidgetState.disabled,
  if (selected) WidgetState.selected,
};

/// Shows a [GlassBarButton.zoomSource] where its bar draws the button's
/// capsule: a page or sheet zoomed out of the button grows out of the
/// capsule and lands in it, and the bar hides the capsule while the
/// presentation holds the source, which draws the capsule's glass and
/// glyphs in its place.
final class _CapsuleSource(
  final _Bar bar,
  final Object item, {
  required super.source,
}) extends MotionSourceView {
  @override
  SourceGeometry? get geometry => bar.capsuleGeometryOf(item);

  @override
  void leaseChanged() => bar._heldChanged();
}
