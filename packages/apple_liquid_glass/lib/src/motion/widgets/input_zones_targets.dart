part of 'input_zones.dart';

final class _ZoneTarget<T extends Object>(final _ZoneState<T> zone)
    extends InputTarget {
  this
    : super(
        zone.zone.interactions,
        enabled: zone.zone.enabled,
        adjustRange: zone.zone.adjustRange,
      );

  @override
  BuildContext get context => zone.context;

  @override
  bool get mounted => zone.mounted;

  @override
  PointerLine<InputTarget> get line => zone.host._line;

  @override
  InteractionInput local(InteractionInput input) => zone._local(input);

  @override
  void publish() => zone._publish();

  @override
  MotionHaptic? feedback(InteractionEvent event) =>
      zone.host.widget.feedback?.call(zone.id, event);

  @override
  void describedChanged() => zone._anchor?.markNeedsSemanticsUpdate();

  @override
  Offset get centre => zone.bounds.center;

  @override
  FocusNode get focusNode => zone.node;

  @override
  bool get focusable => zone._focusable;

  @override
  NavigationMode? get navigation => zone.host._navigation;

  @override
  Map<Type, Action<Intent>> get moreActions => {
    DirectionalFocusIntent: _ZoneMove<T>(zone),
    _ZoneEndIntent: _ZoneEnd<T>(zone),
  };
}

// The host's own interactions: its box as one more target, which hears
// every touch on it.
final class _HostTarget<T extends Object>(final _InputZonesState<T> host)
    extends InputTarget {
  this : super(host.widget.interactions);

  @override
  BuildContext get context => host.context;

  @override
  bool get mounted => host.mounted;

  @override
  PointerLine<InputTarget> get line => host._line;

  // The host's box has no states of its own.
  @override
  void publish() {}

  @override
  MotionHaptic? feedback(InteractionEvent event) => null;
}

final class _ZonesLine<T extends Object>(final _InputZonesState<T> host)
    extends PointerLine<_ZoneTarget<T>> {
  @override
  RenderBox? get box => host._box;

  @override
  InputTarget get base => host._base;

  @override
  _ZoneTarget<T>? partAt(Offset position) =>
      host._inputZoneAt(position)?.target;

  @override
  Iterable<_ZoneTarget<T>> get parts =>
      host._zones.values.map((zone) => zone.target);

  @override
  bool get slides => host.widget.slides;

  @override
  bool slidesFrom(Offset position) =>
      host.widget.slidesFrom?.call(position) ?? false;

  @override
  void slidOnto(_ZoneTarget<T> part, double time) =>
      part.play(ScrubChangeEvent(time: time));
}
