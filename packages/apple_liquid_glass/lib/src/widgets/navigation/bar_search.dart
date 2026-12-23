part of 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';

// A toolbar's search field on its capsule. It hosts the field's search: as
// the search turns to the focus or back, the bar heads to the other
// configuration on the search's spring ([_Bar.searchTurned]), and between
// the turns the field rides on the keyboard ([_Bar.searchKeyboard]). The
// bar draws the field's glass, and a touch on the field lifts its capsule.
class const _SearchSlot({
  required final _Bar bar,
  required final Object id,
  required final GlassBarSearchItem item,
}) extends StatefulWidget {
  @override
  State<_SearchSlot> createState() => _SearchSlotState();
}

class _SearchSlotState() extends State<_SearchSlot> with SearchLaw {
  late final MotionClock _clock = widget.bar.motion.clock;
  late final _motion = SearchMotion(clock: _clock);
  late final _turned = _motion.select((m) => m.isTurnedToFocus);
  @override
  late final ValueListenable<bool> returned = _motion.select(
    (m) => m.progress == 0,
  );

  // How far the field has come into focus for the navigation bar, which
  // rises out of the way with the page as the field takes the focus and
  // stands back at once when it lets it go.
  late final _rise = MotionValue<double>(
    0,
    spring: SearchMotionInternal.toolbarBarSpring,
    converter: MotionConverter.opacity,
    clock: _clock,
  );

  // The field draws no glass of its own: its capsule is the bar's.
  final _glass = MotionValue<double>(0);

  ValueListenable<double>? _keyboard;
  VoidCallback? _end;

  GlassPageBarLink? get _page => _pageOf(widget.id);

  @override
  void initState() {
    super.initState();
    _rise.addListener(_rose);
    _turned.addListener(_turn);
    returned.addListener(_back);
    if (_page?._search case final search?) {
      search.slot = this;
      if (search.focused) {
        final t = _clock.now;
        _motion.snap(t, focused: true);
        _rise.snap(t, 1);
      }
    }
  }

  @override
  void didUpdateWidget(_SearchSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _attach();
  }

  @override
  void dispose() {
    _rise.removeListener(_rose);
    _turned.removeListener(_turn);
    returned.removeListener(_back);
    _keyboard?.removeListener(_keyboardMoved);
    final page = _page;
    if (page?._search case final search? when identical(search.slot, this)) {
      search
        ..slot = null
        ..end = null;
      if (!widget.item.controller.isOpen) {
        search.searching?.value = 0;
        widget.bar.searchGone(page!);
      }
    }
    super.dispose();
  }

  // Gives the page's search what the bar asks of the field's: how far the
  // navigation bar rises, and the end its close button calls. An open
  // search outlives its field: built again, the field starts where it
  // stands ([_Bar.standAsControlled]).
  void _attach() {
    _page?._search
      ?..slot = this
      ..end = _end;
    _rose();
  }

  // The page's search holds its lift only while the page lives
  // ([GlassBarClient.dispose]): the field may leave after it.
  void _rose() => _page?._search?.searching?.value = _rise.value;

  void _turn() {
    final page = _page;
    if (page == null || _motion.turnedAt == null) return;
    widget.bar.searchTurned(
      page,
      focused: _turned.value,
      keyboard: _keyboard?.value ?? 0,
    );
  }

  void _back() {
    final page = _page;
    if (page != null && returned.value) widget.bar.searchReturned(page);
  }

  void _keyboardMoved() {
    final page = _page;
    if (page != null && _turned.value) {
      widget.bar.searchKeyboard(page, _keyboard!.value);
    }
  }

  @override
  void begin(double t, {required double keyboard}) {
    _rise.retarget(t, 1);
    if (_motion.isFocused) return;
    if (keyboard > 0) {
      _motion.focus(t);
    } else {
      _motion.focusAfterKeyboard(t);
    }
  }

  @override
  void end(double t) {
    _rise.snap(t, 0);
    _motion.unfocus(t);
  }

  @override
  void keyboardRose(double t) =>
      _motion.keyboardRose(t, lag: SearchMotion.keyboardLag);

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final field = item.field;
    assert(
      field is! GlassSearchField ||
          identical(field.controller, item.controller),
      "A search item's GlassSearchField takes the item's controller.",
    );
    return MotionScope(
      motion: _motion,
      child: SearchHost(
        law: this,
        field: field ?? GlassSearchField(controller: item.controller),
        controller: item.controller,
        fieldHeight: widget.bar.metrics.capsuleHeight,
        fieldGlass: _glass,
        fieldPress: widget.bar.inputOf(widget.id).island.press,
        builder: (context, parts) {
          if (!identical(parts.keyboard, _keyboard)) {
            _keyboard?.removeListener(_keyboardMoved);
            _keyboard = parts.keyboard..addListener(_keyboardMoved);
          }
          _end = parts.end;
          _attach();
          return parts.field;
        },
      ),
    );
  }
}
