import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/motion_laws/selector_motion.dart';
import 'package:apple_liquid_glass/src/raw/mirror.dart';
import 'package:apple_liquid_glass/src/raw/selector_values.dart';
import 'package:apple_liquid_glass/src/raw/tooltip_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion_laws.dart'
    show SegmentedSelectorLayout, SelectorLayout, TabBarSelectorLayout;

part 'package:apple_liquid_glass/src/raw/selector_frames.dart';
part 'package:apple_liquid_glass/src/raw/selector_inputs.dart';
part 'package:apple_liquid_glass/src/raw/selector_nodes.dart';
part 'package:apple_liquid_glass/src/raw/selector_render.dart';
part 'package:apple_liquid_glass/src/raw/selector_row.dart';

/// A pick-one control with the measured selection lens of iOS 27 and no
/// look of its own: [builder] decides how it looks.
///
/// UIKit: `UISegmentedControl`, `UITabBar`. SwiftUI: `Picker` with
/// `.segmented`, `TabView`. Flutter: `CupertinoSlidingSegmentedControl`,
/// `NavigationBar`.
///
/// [layout] picks the UIKit control whose motion and geometry it takes,
/// with what only that control reads: a [SegmentedSelectorLayout] or a
/// [TabBarSelectorLayout], the values `GlassSegmentedControl` and
/// `GlassTabBar` pass. A tap selects on release; a finger that drags lifts
/// the lens into glass and carries it, and the release selects where it
/// lands. A momentary segmented layout
/// ([SegmentedSelectorLayout.momentary]) keeps no selection: a touch calls
/// at its down and the lens flashes on its item. Everything the lens does
/// reaches the look through [GlassSelectorDetails.lens], so its motion
/// rebuilds neither builder; [itemBuilder] runs again for an item whose own
/// states change.
///
/// Each item is a target of its own for the keyboard and assistive
/// technology, 44 points tall at least: a button in a group of one choice
/// on a segmented control, a tab on a tab bar, read by [itemLabels]. The
/// group is one Tab stop, entered at the selected item; an arrow key moves
/// focus to the neighbouring item and selects it, mirrored in a
/// right-to-left context and skipping [disabledItems], and Home and End
/// move to the first and last item and select it. Space and Enter on the
/// focused item, which is the selected one, report [onReselected]; on a
/// momentary layout the arrows only move the focus, and Space and Enter
/// call [onChanged] with the focused item and flash it. A tap in an item's
/// 44 point extension above or below the look reaches that item.
/// [focusNode] stands for the selector: focusing it focuses the selected
/// item. In a right-to-left context the items run from the right.
/// Under a `GlassTooltip` the selector's own node carries the tooltip.
///
/// A look of its own: a glass body with the items over it and iOS's glass
/// lens on the selected one, which a finger drags.
///
/// ```dart
/// RawGlassSelector(
///   itemCount: 3,
///   selectedIndex: tab,
///   onChanged: (index) => setState(() => tab = index),
///   itemBuilder: (context, item) =>
///       Text(const ['Day', 'Week', 'Month'][item.index]),
///   builder: (context, details) => Stack(
///     children: [
///       Positioned.fill(child: GlassSelectorBody(details: details)),
///       details.items(lens: GlassSelectorLens(details: details)),
///     ],
///   ),
/// )
/// ```
///
/// See also:
///
///  * `GlassSegmentedControl` and `GlassTabBar`, the iOS controls built on it.
///  * `GlassSelectorBody` and `GlassSelectorLens`, the parts of their look a
///    builder may keep.
///  * [SegmentedSelectorLayout] and [TabBarSelectorLayout], the two layouts.
class const RawGlassSelector({
  /// The number of items.
  required final int itemCount,

  /// The selected item, clamped to the items, or null for none
  /// (`UISegmentedControl.noSegment`): the lens is hidden, and a tap selects on
  /// release and shows the lens at rest on its item, without travel or lift, as
  /// the iOS 27.2 simulator shows a first selection (not checked on a device).
  /// Always null on a momentary layout.
  required final int? selectedIndex,

  /// Called with the item the user selects; with [onReselected] null too, the
  /// selector is disabled.
  ///
  /// A selector whose [selectedIndex] does not follow returns to it.
  required final ValueChanged<int>? onChanged,

  /// Builds each item.
  required final GlassSelectorItemBuilder itemBuilder,

  /// Builds the selector's look.
  required final GlassSelectorBuilder builder,

  /// The UIKit control whose motion and geometry the selector takes, with
  /// what only that control reads; a segmented control's by default.
  ///
  /// A change to a layout of the other kind starts the selector's motion
  /// anew at its selection; a change within a kind lays the items out
  /// again, and a layout equal to the last one changes nothing.
  final SelectorLayout layout = const SegmentedSelectorLayout(),

  /// Called with the selected item when the user selects it again (UIKit's
  /// `tabBarController(_:didSelect:)` for the selected tab): a touch that
  /// lifts on it (on a tab bar, one that also went down on it), Space,
  /// Enter, or an accessibility tap.
  final ValueChanged<int>? onReselected,

  /// The items a touch, a key or accessibility cannot select (UIKit
  /// `setEnabled(_:forSegmentAt:)`).
  final Set<int> disabledItems = const {},

  /// What identifies each item across changes of the items, or null to
  /// identify them by position.
  ///
  /// When the items change inside `withSpring`, the items that stay slide to
  /// their new slots, new ones fade in, the gone ones fade out and the lens
  /// moves with its item; outside one the change jumps. A segmented control
  /// inserts and removes segments as UIKit's `insertSegment` and
  /// `removeSegment` animate them, over 0.25 s whatever the spring; a tab bar
  /// changes tabs as UIKit's `setTabs(_:animated:)` does.
  ///
  /// Measured: a segmented control's insert and remove (segmented control
  /// passport, "Insert, remove and control sizes"). Fitted to the iOS 27.2
  /// simulator's frames: a tab bar's change of tabs (tab bar passport, "Hiding,
  /// tabs, prominence and badges").
  final List<Object>? itemKeys,

  /// Where the selector publishes its states, or null for its own.
  ///
  /// The selector writes the states it keeps: disabled and the states of
  /// its touch, pointer and focus. A state another writer puts there, such
  /// as an app's selected or error, stays, as on Flutter's buttons; one of
  /// the selector's own that another writer sets is written over at the
  /// next change.
  final WidgetStatesController? statesController,

  /// The selector's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the selector takes focus when it first appears.
  final bool autofocus = false,

  /// What accessibility reads for the selector as a whole.
  final String? semanticLabel,

  /// What accessibility reads for each item, or null for none; the items'
  /// own semantics are not read.
  final List<String?>? itemLabels,

  /// What collapses a tab bar into a circle, or null; a bar under one draws
  /// its glass where the collapse says. Only a [TabBarSelectorLayout] takes
  /// one.
  final GlassSelectorCollapse? collapse,

  /// Whether an arrow key that moves the focus also selects the item it
  /// moves to, as a segmented control's does; false leaves the selection
  /// to Space and Enter, as for items that act rather than stay selected.
  /// A momentary layout's arrows never select.
  final bool selectionFollowsFocus = true,
  super.key,
}) extends StatefulWidget {
  /// Creates a selector of [itemCount] items.
  this
    : assert(
        itemKeys == null || itemKeys.length == itemCount,
        'One key per item.',
      ),
      assert(
        itemLabels == null || itemLabels.length == itemCount,
        'One label per item.',
      ),
      assert(
        collapse == null || layout is TabBarSelectorLayout,
        'A collapse turns a tab bar into a circle.',
      );

  // The app's selection among the items; what the selector shows is its
  // motion's.
  int? get _selected {
    final index = selectedIndex;
    if (index == null || itemCount == 0) return null;
    return index.clamp(0, itemCount - 1);
  }

  @override
  State<RawGlassSelector> createState() => _RawGlassSelectorState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('itemCount', itemCount))
      ..add(IntProperty('selectedIndex', selectedIndex, defaultValue: null))
      ..add(ObjectFlagProperty<ValueChanged<int>>.has('onChanged', onChanged))
      ..add(DiagnosticsProperty<SelectorLayout>('layout', layout))
      ..add(
        ObjectFlagProperty<ValueChanged<int>>.has('onReselected', onReselected),
      )
      ..add(IterableProperty<int>('disabledItems', disabledItems))
      ..add(IterableProperty<Object>('itemKeys', itemKeys, defaultValue: null))
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(
        IterableProperty<String?>('itemLabels', itemLabels, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<GlassSelectorCollapse>(
          'collapse',
          collapse,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'selectionFollowsFocus',
          selectionFollowsFocus,
          defaultValue: true,
        ),
      );
  }
}

class _RawGlassSelectorState()
    extends State<RawGlassSelector>
    with
        ControlStates<RawGlassSelector>,
        ControlledValue<RawGlassSelector>,
        RawTooltipClaim<RawGlassSelector> {
  late SelectorMotion _motion = _create(widget.selectedIndex ?? 0);
  late _SelectorFrames _frames = _SelectorFrames(
    _motion,
    mirrored: false,
    collapse: widget.collapse,
  );
  late Listenable _zoneFrames = _zoneFramesOf(_frames);
  bool _fingerOnCircle = false;
  late final _SelectorInput _input = _SelectorInput(this);
  late final List<Interaction> _interactions = [_input];
  final _zones = InputZonesController<Object>();
  final Map<Object, List<Interaction>> _presses = {};
  bool _rtl = false;
  final _lensContent = ValueNotifier<GlassLensContent?>(null);
  late List<Object> _keys = _keysOf(widget);
  // Items gone from the widget that still fade out where they were, and
  // the last children each item built, which a fading item keeps.
  final List<Object> _ghosts = [];
  final Map<Object, List<Widget>> _built = {};
  bool _noneDown = false;
  PressReach _reach = PressReach.box;
  // Whether the touch dims the segment under the finger: it went down on a
  // segment that is not selected.
  bool _dimming = false;
  int? _downSlot;
  int? _downSelected;

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  MotionClock get valueClock => _motion.clock;

  // The widget's selection the selector last returned to: from none it is
  // placed, from another one chosen.
  late int? _given = widget.selectedIndex;

  @override
  ValueListenable<bool> get userDriving => _input.active;

  @override
  void syncFromWidget() {
    final given = _given;
    _given = widget.selectedIndex;
    final selected = widget._selected;
    if (!_momentary) {
      _motion.showLens(
        _now,
        shown: selected != null,
        animated: _hasBuilt && !_segmented,
      );
    }
    if (selected == null) return;
    if (given == null) {
      _motion.place(_now, selected);
    } else if (_motion.selected != selected) {
      _motion.choose(_now, selected, notify: false);
    }
  }

  bool get _segmented => widget.layout is SegmentedSelectorLayout;

  bool get _momentary => _momentaryOf(widget);

  static bool _momentaryOf(RawGlassSelector widget) => switch (widget.layout) {
    SegmentedSelectorLayout(:final momentary) => momentary,
    TabBarSelectorLayout() => false,
  };

  // Whether the selector has built, so a change of its selection animates.
  bool _hasBuilt = false;

  bool _selectable(int index) =>
      enabled &&
      index >= 0 &&
      index < widget.itemCount &&
      !widget.disabledItems.contains(index);

  static List<Object> _keysOf(RawGlassSelector widget) =>
      widget.itemKeys ?? [for (var i = 0; i < widget.itemCount; i++) i];

  static GlassSelectorMotion _kindOf(SelectorLayout layout) => switch (layout) {
    SegmentedSelectorLayout() => GlassSelectorMotion.segmented,
    TabBarSelectorLayout() => GlassSelectorMotion.tabBar,
  };

  SelectorMotion _create(int selected) => SelectorMotionInternal.create(
    kind: _kindOf(widget.layout),
    selected: selected,
    isSelectable: _selectable,
    onEvent: _deliver,
    clock: MotionClockScope.of(context),
  );

  static Listenable _zoneFramesOf(_SelectorFrames frames) => Listenable.merge([
    _HeardInResolve(frames.items),
    ?frames.collapse?.morph,
    ?frames.collapse?.takesFingerChanges,
  ]);

  double get _now => _motion.clock.now;

  @override
  void initState() {
    super.initState();
    _zones.addListener(_zonesChanged);
    _frames.placed.addListener(_placedChanged);
  }

  @override
  void didUpdateWidget(RawGlassSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_kindOf(widget.layout) != _motion.kind) {
      _motion = _create(_motion.selected);
      _setFrames(_frames.mirrored);
    } else if (!identical(widget.collapse, _frames.collapse)) {
      _setFrames(_frames.mirrored);
    }
    if (_momentary != _momentaryOf(oldWidget)) {
      _motion.showLens(
        _now,
        shown: !_momentary && widget._selected != null,
        animated: false,
      );
    }
    final keys = _keysOf(widget);
    if (!listEquals(keys, _keys)) {
      final present = keys.toSet();
      for (final key in _keys) {
        if (!present.contains(key) &&
            _built.containsKey(key) &&
            !_ghosts.contains(key)) {
          _ghosts.add(key);
        }
      }
      _ghosts.removeWhere(present.contains);
      _built.removeWhere(
        (key, _) => !present.contains(key) && !_ghosts.contains(key),
      );
      _presses.removeWhere((key, _) => !present.contains(key));
      _keys = keys;
      final selected = widget._selected;
      if (selected != null && oldWidget.selectedIndex != null) {
        _motion.selected = selected;
      }
    }
  }

  @override
  void dispose() {
    _zones.removeListener(_zonesChanged);
    _zones.dispose();
    _frames.placed.removeListener(_placedChanged);
    _lensContent.dispose();
    _input.active.dispose();
    super.dispose();
  }

  bool get enabled => widget.onChanged != null || widget.onReselected != null;

  // The selector shows focus while one of its items does: its own region
  // takes no keys.
  bool _itemFocused = false;

  void _zonesChanged() {
    final focused = _zones.showsFocus;
    if (focused != _itemFocused) setState(() => _itemFocused = focused);
  }

  // An item that faded out leaves the children it kept: once, when the
  // motion lets it go, not each frame.
  void _placedChanged() {
    if (_ghosts.any((key) => !_motion.items.contains(key))) setState(() {});
  }

  void _setFrames(bool mirrored) {
    _frames.placed.removeListener(_placedChanged);
    _frames = _SelectorFrames(
      _motion,
      mirrored: mirrored,
      collapse: widget.collapse,
    );
    _zoneFrames = _zoneFramesOf(_frames);
    _frames.placed.addListener(_placedChanged);
  }

  void _deliver(LensEvent event) {
    switch (event) {
      case LensSelected(:final index):
        _chosen(index);
    }
  }

  void _chosen(int index) => notifyChanged(() {
    if (index != widget.selectedIndex) widget.onChanged?.call(index);
  });

  void _flash(double t, int index) {
    if (!_selectable(index)) return;
    _motion.flash(t, index);
    _chosen(index);
  }

  void _select(int index) {
    if (!_selectable(index)) return;
    final selected = widget._selected;
    if (selected == null) {
      _motion.place(_now, index);
      _chosen(index);
    } else if (index == selected) {
      widget.onReselected?.call(index);
    } else {
      _motion.choose(_now, index);
    }
  }

  // Mirrored about the items' row, not the region: the region holds the
  // look the app builds around the row.
  double _x(Offset position) =>
      _rtl ? _motion.size.width - position.dx : position.dx;

  bool _releaseSelects(PointerUpInput input) =>
      !_segmented || _reach.contains(input.regionBox, input.position);

  void _down(PointerDownInput input) {
    _reach = input.reach;
    final collapse = widget.collapse;
    if (collapse != null && collapse.takesFinger) {
      _fingerOnCircle = true;
      collapse.pressDown(input.time, input.position.dx);
      return;
    }
    final x = _x(input.position);
    final slot = _motion.slotAt(x);
    if (_momentary) {
      _flash(input.time, slot);
      return;
    }
    final selected = widget._selected;
    _dimming = _segmented && _selectable(slot) && slot != selected;
    if (_dimming) {
      final dark = GlassTraits.of(context).brightness == Brightness.dark;
      _motion.highlight.press(
        input.time,
        slot,
        dimmed: dark
            ? SegmentHighlightMotion.darkDimmedOpacity
            : SegmentHighlightMotion.dimmedOpacity,
      );
    }
    if (selected == null) {
      _noneDown = true;
      return;
    }
    _downSlot = slot;
    _downSelected = _motion.selected;
    _motion.down(input.time, x, input.position, glows: _selectable(slot));
  }

  void _move(PointerMoveInput input) {
    if (_momentary) return;
    if (_fingerOnCircle) {
      if (!widget.collapse!.pressMove(input.time, input.position.dx)) return;
      _fingerOnCircle = false;
      if (widget._selected == null) {
        _motion.showLens(input.time, shown: true, animated: true);
      }
      _motion.drag(input.time, _x(input.position), input.position);
    }
    if (_dimming) {
      final slot = _reach.contains(input.regionBox, input.position)
          ? _motion.slotAt(_x(input.position))
          : null;
      _motion.highlight.move(
        input.time,
        slot != null && _selectable(slot) && slot != widget._selected
            ? slot
            : null,
      );
    }
    if (_noneDown) return;
    _motion.move(input.time, _x(input.position), input.position);
  }

  void _up(PointerUpInput input) {
    if (_momentary) return;
    if (_fingerOnCircle) {
      _fingerOnCircle = false;
      widget.collapse!.pressUp(input.time);
      return;
    }
    final x = _x(input.position);
    final slot = _motion.slotAt(x);
    final before = _downSelected;
    final down = _downSlot;
    _downSlot = null;
    _downSelected = null;
    if (_noneDown) {
      _noneDown = false;
      _motion.cancel(input.time);
      if (_releaseSelects(input)) _select(slot);
      return;
    }
    if (!_releaseSelects(input)) {
      _motion.cancel(input.time);
      return;
    }
    _motion.up(input.time, x);
    final reselected =
        before != null &&
        slot == before &&
        _motion.selected == before &&
        (_segmented || down == before);
    if (reselected && _selectable(before)) widget.onReselected?.call(before);
  }

  void _cancel(double time) {
    if (_momentary) return;
    if (_fingerOnCircle) {
      _fingerOnCircle = false;
      widget.collapse!.pressCancel(time);
      return;
    }
    _noneDown = false;
    _downSlot = null;
    _downSelected = null;
    if (!_segmented && widget._selected == null) {
      _motion.showLens(time, shown: false, animated: true);
    }
    _motion.cancel(time);
  }

  void _activate(Object key) {
    final collapse = widget.collapse;
    if (collapse != null && collapse.takesFinger) {
      collapse.activate();
      return;
    }
    final index = _keys.indexOf(key);
    if (index < 0) return;
    if (_momentary) {
      _flash(_now, index);
    } else {
      _select(index);
    }
  }

  // The selected item is the one the lens shows; when a collapse holds the
  // finger, it is the circle and the only item there is.
  InputZoneFrame? _zoneFrame(Object key) {
    final collapse = widget.collapse;
    if (collapse != null && collapse.takesFinger) {
      final selected = widget._selected;
      if (selected == null || _keys[selected] != key) return null;
      return InputZoneFrame(collapse.circleIn(_motion.size));
    }
    final drawn = _motion.drawn(key);
    if (drawn == null) return null;
    final (rect, opacity) = drawn;
    return InputZoneFrame(rect, opacity: opacity);
  }

  List<InputZone<Object>> _zoneList() {
    final selected = widget._selected;
    return [
      for (final (i, key) in _keys.indexed)
        InputZone<Object>(
          id: key,
          interactions: _presses[key] ??= [_ItemPress(() => _activate(key))],
          enabled: _selectable(i),
          reach: glassTargetReach,
          autofocus: widget.autofocus && i == (selected ?? 0),
          semantics: SemanticsProperties(
            label: widget.itemLabels?[i],
            button: _segmented ? true : null,
            selected: i == selected,
            inMutuallyExclusiveGroup: _segmented ? true : null,
            role: _segmented ? null : SemanticsRole.tab,
          ),
        ),
    ];
  }

  Widget _item(BuildContext context, int index, {required bool selected}) =>
      _zones.withStates(
        _keys[index],
        (context, states) => Center(
          child: widget.itemBuilder(
            context,
            GlassSelectorItemDetails(
              index: index,
              states: {if (selected) WidgetState.selected, ...states},
            ),
          ),
        ),
      );

  // Each look keeps its layer: a selection repaints only the looks it
  // changes, and a swelling bar or a lifted lens, which bends the copies
  // through a picture of their layers, paints none of them again.
  List<Widget> _build(BuildContext context, int index) {
    final key = _keys[index];
    return _built[key] = [
      RepaintBoundary(
        key: ValueKey((0, key)),
        child: _item(context, index, selected: false),
      ),
      RepaintBoundary(
        key: ValueKey((1, key)),
        child: _item(context, index, selected: true),
      ),
    ];
  }

  Widget _items(BuildContext context, Widget? given) {
    final selected = widget._selected;
    final lens = _segmented && selected == null && !_momentary ? null : given;
    final zones = InputZones<Object>(
      zones: _zoneList(),
      frameOf: _zoneFrame,
      frames: _zoneFrames,
      controller: _zones,
      stops: InputZoneStops.one,
      current: selected == null ? null : _keys[selected],
      focusNode: widget.focusNode,
      activatesOnMove: widget.selectionFollowsFocus && !_momentary,
      child: _SelectorRow(
        motion: _motion,
        frames: _frames,
        layout: widget.layout,
        keys: _keys,
        ghosts: List.of(_ghosts),
        collapse: widget.collapse,
        hasSelection: selected != null,
        hasLensChild: lens != null,
        lensContent: _lensContent,
        children: [
          for (var i = 0; i < _keys.length; i++) ..._build(context, i),
          for (final key in _ghosts) ..._built[key]!,
          ?lens,
        ],
      ),
    );
    if (_segmented) return zones;
    return _TabBarNode(
      frames: _zoneFrames,
      hasTabs: () => _keys.any((key) => _zoneFrame(key)?.live ?? false),
      child: zones,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rtl = context.isRightToLeft;
    if (_rtl != _frames.mirrored) _setFrames(_rtl);
  }

  @override
  Widget buildControl(BuildContext context) {
    assert(
      !_momentary || widget.selectedIndex == null,
      'A momentary layout shows no selection.',
    );
    if (!_hasBuilt) {
      _hasBuilt = true;
      if (_momentary || widget._selected == null) {
        _motion.showLens(_now, shown: false, animated: false);
      }
    }
    _ghosts.removeWhere((key) {
      if (_motion.items.contains(key)) return false;
      _built.remove(key);
      return true;
    });
    final look = withStates(
      (context, states) => widget.builder(
        context,
        GlassSelectorDetails(
          body: _frames.body,
          lens: _frames.lens,
          items: (lens) => _items(context, lens),
          selectedIndex: widget._selected,
          states: states,
          lensContent: _lensContent,
        ),
      ),
    );
    // The lens drag lies above the look, so its 44 point target reaches
    // past the look's box and hands an item the nearest point of it; it
    // takes no key, so the focused item keeps Space and Enter.
    final dragged = InputRegion(
      interactions: _interactions,
      enabled: enabled,
      isFocused: _itemFocused,
      statesController: widgetStates,
      reach: glassButtonReach,
      child: look,
    );
    return MotionScope(
      motion: _motion,
      child: _SelectorBox(
        frame: _segmented ? null : _frames.body,
        label: widget.semanticLabel,
        tooltip: tooltip,
        child: _segmented
            ? dragged
            : MotionTransition(
                offset: _frames.drift,
                scaleX: _frames.scaleX,
                scaleY: _frames.scaleY,
                child: dragged,
              ),
      ),
    );
  }
}
