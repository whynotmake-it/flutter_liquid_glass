import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion_laws.dart' show GlassPickerCylinder;

/// Builds what a [RawGlassWheel] draws over its selected row, such as the
/// focus ring and the hover wash, from the wheel's states.
typedef GlassWheelSelectionBuilder = Widget Function(
  BuildContext context,
  GlassWheelSelectionDetails details,
);

/// What a [GlassWheelSelectionBuilder] builds the selected row's overlay
/// from.
///
/// See also:
///
///  * [RawGlassWheel], which describes its selected row with these.
///  * [GlassWheelSelectionBuilder], which builds from them.
@immutable
final class const GlassWheelSelectionDetails({
  /// The wheel's states as they change, such as focused, hovered and dragged.
  ///
  /// A look hands it to what draws the focus ring and the hover wash, which
  /// follow it without a rebuild.
  required final ValueListenable<Set<WidgetState>> statesListenable,
}) {
  /// Describes the overlay of a wheel in [statesListenable].
  this;
}

/// One of iOS 27's picker wheels with no look of its own: a column of
/// rows on a cylinder that a finger turns and that comes to rest on a row.
///
/// UIKit: one component of `UIPickerView`, as `UIDatePicker` with `.wheels`
/// shows it. SwiftUI: `Picker` with `.wheel`. Flutter:
/// `ListWheelScrollView`.
///
/// A finger turns the wheel with a fling that snaps to a row. The user's
/// turn runs from a finger's touch, a mouse wheel's scroll, a key or a
/// screen reader's command until no finger is down, the glide or the snap
/// has stopped and the last key's step has run: each row the turn comes
/// to plays a selection haptic and calls [onRowChanged], and once it ends
/// on another row, or a full lap of a looping wheel away, [onChanged] hears
/// that row, once, as UIKit's picker calls
/// `pickerView(_:didSelectRow:inComponent:)` once a gesture settles. A
/// wheel whose [value] does not follow returns to it once the turn ends.
/// A new [value] from the app, and a move the app makes through
/// [scrollController], turn the wheel (in a short step with
/// [animatesValue]) without calling anything or playing a haptic.
///
/// It is a value control: one Tab stop whose arrows step a row, Page Up and
/// Page Down a quarter of the rows, Home and End go to the first and last
/// row, and whose accessibility increase and decrease step a row; a key
/// turns the wheel in a 0.3 s step. Screen readers read [semanticLabel]
/// and [rowLabel] of the value, with the rows on either side as the
/// increased and decreased values. A wheel that does not loop stops at its
/// ends.
///
/// The rows turn on [cylinder], UIKit's law for a wheel of its height and
/// rows, whatever height the wheel is laid out at. A looping wheel has no
/// end either way.
///
/// Fidelity. Measured: the cylinder and the 0.3 s of a scroll the code asks for
/// (picker passport, "Wheel geometry"). Measured on the iOS 27.2 simulator: one
/// selection a swipe (picker passport, "Row height, custom views, disabled").
/// NEAR, ours: the curve of a key's step, not measured.
///
/// A wheel of its own rows: the cylinder, the turn and the rest come from
/// the core.
///
/// ```dart
/// RawGlassWheel(
///   count: 12,
///   value: row,
///   onChanged: (value) => setState(() => row = value),
///   cylinder: const GlassPickerCylinder(height: 216, row: 34),
///   rowBuilder: (context, row) => Center(child: Text('${row + 1}')),
/// )
/// ```
///
/// See also:
///
///  * `GlassPicker`, the iOS picker built on it.
///  * `GlassTimePicker` and `GlassCountDownPicker`, date wheels built on it.
///  * [GlassPickerCylinder], the cylinder its rows turn on.
///  * [ListWheelScrollView], Flutter's wheel.
class const RawGlassWheel({
  /// How many rows the wheel has.
  required final int count,

  /// The selected row, from 0 to [count] less one.
  required final int value,

  /// Called with the row the wheel rests on once the user's turn ends on
  /// another row than it began on, or a full lap away; null disables the
  /// wheel.
  required final ValueChanged<int>? onChanged,

  /// Builds each row, from 0 to the count less one; it runs when the wheel's
  /// rows are built, never on a frame of its turn.
  required final IndexedWidgetBuilder rowBuilder,

  /// The cylinder the rows turn on, and how far apart they are; a 216 point
  /// picker's by default.
  ///
  /// Measured (picker passport, "Wheel geometry").
  final GlassPickerCylinder cylinder = const GlassPickerCylinder(
    height: 216,
    row: 32,
  ),

  /// Whether the rows repeat past the last one, as an hour wheel's do.
  final bool looping = true,

  /// Called with each row the user's turn comes to, and how many times a
  /// looping wheel passed from its last row to its first (positive) or back
  /// (negative) on its way there, as the row arrives.
  ///
  /// For what follows the wheel as it turns, such as the 12-hour wheel's
  /// day period or a unit's plural; [onChanged] is the value at rest.
  final void Function(int row, int laps)? onRowChanged,

  /// How much larger the selected row draws than the others.
  final double magnification = 1,

  /// The opacity of the rows outside the selected one.
  final double overAndUnderCenterOpacity = 1,

  /// What the rows show, or null to build them each time the wheel builds:
  /// while it stays equal, along with [count], [looping] and the cylinder,
  /// a new [value] or a rebuild of the wheel builds no row.
  final Object? rowsKey,

  /// Whether a new [value] turns the wheel in a short step instead of
  /// jumping to it.
  final bool animatesValue = false,

  /// Builds what the wheel draws over its selected row, or null for
  /// nothing.
  final GlassWheelSelectionBuilder? selectionBuilder,

  /// What accessibility reads for the wheel.
  final String? semanticLabel,

  /// What accessibility reads for a row, or null for no value.
  final String Function(int row)? rowLabel,

  /// Where the wheel publishes its states, or null for its own.
  ///
  /// The wheel writes focused, hovered, disabled, and dragged while a
  /// finger drags it; a state the app writes there, such as selected or
  /// error, stays.
  final WidgetStatesController? statesController,

  /// The wheel's focus node, or null for its own.
  final FocusNode? focusNode,

  /// Whether the wheel takes focus when it first appears.
  final bool autofocus = false,

  /// The wheel's scroll position, or null for its own; a wheel never
  /// disposes one it is given.
  ///
  /// The wheel moves it to [value] as it first lays out; one swapped in
  /// later takes the wheel's position as it stands. A move the app
  /// makes through it is the app's: it calls nothing and plays no haptic,
  /// and the wheel returns to [value] when it next rebuilds.
  ///
  /// Flutter: `CupertinoPicker.scrollController`.
  final FixedExtentScrollController? scrollController,
  super.key,
}) extends StatefulWidget {
  /// Creates a wheel of [count] rows showing [value].
  this : assert(count > 0, 'A wheel has a row.');

  @override
  State<RawGlassWheel> createState() => _RawGlassWheelState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('count', count))
      ..add(IntProperty('value', value))
      ..add(DiagnosticsProperty<GlassPickerCylinder>('cylinder', cylinder))
      ..add(ObjectFlagProperty<ValueChanged<int>>.has('onChanged', onChanged))
      ..add(DiagnosticsProperty<bool>('looping', looping, defaultValue: true))
      ..add(
        ObjectFlagProperty<void Function(int row, int laps)>.has(
          'onRowChanged',
          onRowChanged,
        ),
      )
      ..add(DoubleProperty('magnification', magnification, defaultValue: 1))
      ..add(
        DoubleProperty(
          'overAndUnderCenterOpacity',
          overAndUnderCenterOpacity,
          defaultValue: 1,
        ),
      )
      ..add(DiagnosticsProperty<Object>('rowsKey', rowsKey, defaultValue: null))
      ..add(
        FlagProperty(
          'animatesValue',
          value: animatesValue,
          ifTrue: 'animatesValue',
        ),
      )
      ..add(
        ObjectFlagProperty<GlassWheelSelectionBuilder>.has(
          'selectionBuilder',
          selectionBuilder,
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(
        ObjectFlagProperty<String Function(int row)>.has('rowLabel', rowLabel),
      )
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
      ..add(
        DiagnosticsProperty<FixedExtentScrollController>(
          'scrollController',
          scrollController,
          defaultValue: null,
        ),
      );
  }
}

class _RawGlassWheelState()
    extends State<RawGlassWheel>
    with ControlStates<RawGlassWheel>, ControlledValue<RawGlassWheel> {
  // A scroll the code asks for takes 0.3 s in UIKit (picker passport,
  // "Wheel geometry"). NEAR, ours: the curve, not measured.
  static const Duration _step = Duration(milliseconds: 300);
  static const Curve _stepCurve = Curves.ease;

  FixedExtentScrollController? _own;
  late final ValueNotifier<AdjustRange> _range = ValueNotifier(_rangeNow());
  late final List<Interaction> _interactions = [
    _WheelInput(onCommand: _command, onDown: _down, onUp: _up, drags: _drags),
  ];
  // The item the wheel last came to; a looping wheel's items run past its
  // rows both ways.
  late int _item = _controller.initialItem;
  // The item the user's turn began on, or null while no turn runs.
  int? _turnFrom;
  final ValueNotifier<bool> _turning = ValueNotifier(false);
  int _pointers = 0;
  int _keyRun = 0;
  // The item the last key's step heads to, while it runs: a key held down
  // steps on from there, not from the row the step has reached.
  int? _keyTarget;
  bool _endAsked = false;
  // The item a new value from the app animates the wheel to.
  int? _heading;
  // Whether a controller the app passed still waits to be moved to the
  // value, as the wheel lays out for the first time.
  late bool _givenUnaligned = widget.scrollController != null;
  Widget? _cylinder;
  Object? _cylinderKey;

  int get _count => widget.count;

  FixedExtentScrollController get _controller =>
      widget.scrollController ??
      (_own ??= FixedExtentScrollController(initialItem: widget.value));

  // The lap of [item], counted down past zero.
  int _lapOf(int item) => (item - item % _count) ~/ _count;

  AdjustRange _rangeNow() => AdjustRange(
    canIncrease: widget.looping || widget.value + 1 < _count,
    canDecrease: widget.looping || widget.value > 0,
  );

  @override
  WidgetStatesController? get statesController => widget.statesController;

  @override
  MotionClock get valueClock => MotionClockScope.of(context);

  @override
  ValueListenable<bool> get userDriving => _turning;

  @override
  void didUpdateWidget(RawGlassWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _range.value = _rangeNow();
    if (widget.count != oldWidget.count ||
        widget.looping != oldWidget.looping) {
      _heading = null;
      _item = widget.value;
      if (_controller.hasClients) _controller.jumpToItem(_item);
    }
  }

  @override
  void dispose() {
    _own?.dispose();
    _range.dispose();
    _turning.dispose();
    super.dispose();
  }

  @override
  void syncFromWidget() {
    if (!_controller.hasClients) return;
    final item = _controller.selectedItem;
    final to = _nearest(item, widget.value);
    if (to == (_heading ?? item)) return;
    if (widget.animatesValue) {
      _heading = to;
      _controller
          .animateToItem(to, duration: _step, curve: _stepCurve)
          .whenComplete(() {
            if (_heading == to) _heading = null;
          });
    } else {
      _heading = null;
      _controller.jumpToItem(to);
    }
  }

  // The item showing [row] closest to [item], in the lap of [item] or the
  // one beside it.
  int _nearest(int item, int row) {
    if (!widget.looping) return row;
    final base = item - item % _count + row;
    var best = base;
    for (final c in [base - _count, base + _count]) {
      if ((c - item).abs() < (best - item).abs()) best = c;
    }
    return best;
  }

  void _beginTurn() {
    if (widget.onChanged == null) return;
    _heading = null;
    if (_turnFrom != null) return;
    _turnFrom = _item;
    _turning.value = true;
  }

  // Ends the turn once no finger is down, the wheel has stopped and the
  // last key's step has run, checked after the event that may end it: a
  // lift that leaves a snap, or a mouse wheel's notch that restarts one,
  // keeps the turn.
  void _askEnd() {
    if (_turnFrom == null || _endAsked) return;
    _endAsked = true;
    scheduleMicrotask(() {
      _endAsked = false;
      final from = _turnFrom;
      if (!mounted || from == null || _pointers > 0 || _keyTarget != null) {
        return;
      }
      final controller = _controller;
      if (controller.hasClients &&
          controller.position.isScrollingNotifier.value) {
        return;
      }
      _turnFrom = null;
      _turning.value = false;
      final item = controller.hasClients ? controller.selectedItem : _item;
      if (item == from) return;
      final row = item % _count;
      notifyChanged(() => widget.onChanged?.call(row));
    });
  }

  void _selected(int item) {
    final laps = _lapOf(item) - _lapOf(_item);
    _item = item;
    if (_turnFrom == null) return;
    // A row's detent is no event of the region's interactions: the wheel's
    // own scrolling turns it, so it plays as the row arrives.
    MotionHaptic.selection.play(context);
    final onRowChanged = widget.onRowChanged;
    if (onRowChanged != null) {
      runOutsideBuild(() => onRowChanged(item % _count, laps));
    }
  }

  bool _drags(PointerDeviceKind kind) =>
      ScrollConfiguration.of(context).dragDevices.contains(kind);

  void _down() {
    _pointers++;
    _beginTurn();
  }

  void _up() {
    if (_pointers > 0) _pointers--;
    _askEnd();
  }

  bool _scrolled(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    switch (notification) {
      case ScrollUpdateNotification(:final FixedExtentMetrics metrics)
          when metrics.itemIndex != _item:
        _selected(metrics.itemIndex);
      case UserScrollNotification(:final direction)
          when direction != ScrollDirection.idle:
        _beginTurn();
      case ScrollEndNotification():
        _askEnd();
      default:
    }
    return false;
  }

  // A controller the app passes stands on its own initial item when the
  // wheel's scroll view attaches it, which is built in the wheel's layout:
  // its offset is corrected to the value before the view lays out on it.
  void _alignGiven() {
    if (!_givenUnaligned) return;
    final controller = widget.scrollController;
    if (controller == null || !controller.hasClients) return;
    _givenUnaligned = false;
    final position = controller.position;
    final row = widget.cylinder.row;
    final from = (position.pixels / row).round();
    final to = _nearest(from, widget.value);
    _item = to;
    if (to != from) position.correctBy((to - from) * row);
  }

  void _command(ValueCommand command) {
    if (!_controller.hasClients) return;
    final item = _keyTarget ?? _controller.selectedItem;
    final first = widget.looping ? item - item % _count : 0;
    final large = math.max(2, _count ~/ 4);
    final target = switch (command) {
      ValueCommand.increase => item + 1,
      ValueCommand.decrease => item - 1,
      ValueCommand.increaseLarge => item + large,
      ValueCommand.decreaseLarge => item - large,
      ValueCommand.toMinimum => first,
      ValueCommand.toMaximum => first + _count - 1,
    };
    final to = widget.looping ? target : target.clamp(0, _count - 1);
    if (to == item) return;
    _beginTurn();
    final run = ++_keyRun;
    _keyTarget = to;
    _controller
        .animateToItem(to, duration: _step, curve: _stepCurve)
        .whenComplete(() {
          if (run != _keyRun) return;
          _keyTarget = null;
          _askEnd();
        });
  }

  Widget _cylinderOf(double extent) {
    final rowsKey = widget.rowsKey;
    final cylinder = widget.cylinder;
    final controller = _controller;
    final enabled = widget.onChanged != null;
    final key = (
      rowsKey,
      controller,
      enabled,
      _count,
      widget.looping,
      cylinder,
      extent,
      widget.magnification,
      widget.overAndUnderCenterOpacity,
    );
    final kept = _cylinder;
    if (rowsKey != null && kept != null && key == _cylinderKey) return kept;
    _cylinderKey = key;
    final rowBuilder = widget.rowBuilder;
    return _cylinder = _BeforeLayout(
      onLayout: _alignGiven,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: cylinder.row,
        diameterRatio: cylinder.diameterRatioIn(extent),
        perspective: GlassPickerCylinder.perspective,
        squeeze: cylinder.squeezeIn(extent),
        useMagnifier: widget.magnification != 1,
        magnification: widget.magnification,
        overAndUnderCenterOpacity: widget.overAndUnderCenterOpacity,
        physics: enabled
            ? const FixedExtentScrollPhysics(
                parent: BouncingScrollPhysics(
                  decelerationRate: ScrollDecelerationRate.fast,
                ),
              )
            : const NeverScrollableScrollPhysics(),
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: widget.looping ? null : _count,
          builder: (context, i) => rowBuilder(context, i % _count),
        ),
      ),
    );
  }

  @override
  Widget buildControl(BuildContext context) {
    final value = widget.value;
    final rowLabel = widget.rowLabel;
    final range = _range.value;
    final selection = widget.selectionBuilder;
    return InputRegion(
      interactions: _interactions,
      statesController: widgetStates,
      enabled: widget.onChanged != null,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      adjustRange: _range,
      semantics: SemanticsProperties(
        label: widget.semanticLabel,
        value: rowLabel?.call(value),
        increasedValue: range.canIncrease
            ? rowLabel?.call((value + 1) % _count)
            : null,
        decreasedValue: range.canDecrease
            ? rowLabel?.call((value - 1) % _count)
            : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _scrolled,
            child: ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) => _cylinderOf(
                  constraints.hasBoundedHeight && constraints.maxHeight > 0
                      ? constraints.maxHeight
                      : widget.cylinder.height,
                ),
              ),
            ),
          ),
          if (selection != null)
            Center(
              child: SizedBox(
                height: widget.cylinder.row,
                child: IgnorePointer(
                  child: selection(
                    context,
                    GlassWheelSelectionDetails(
                      statesListenable: widgetStates,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A wheel's value commands, for the keyboard and accessibility, and the
/// touches on it, heard beside the wheel's own scrolling, which takes them:
/// the first touch, of a kind that [drags] the wheel, drags it once it moves
/// past the slop of a drag.
final class _WheelInput({
  required final ValueChanged<ValueCommand> onCommand,
  required final VoidCallback onDown,
  required final VoidCallback onUp,
  required final bool Function(PointerDeviceKind kind) drags,
}) extends Interaction {
  this : super(role: InteractionRole.observer);

  int? _pointer;
  Offset _from = Offset.zero;
  double _slop = 0;
  bool _drags = false;
  bool _dragged = false;

  @override
  bool get dragged => _dragged;

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.adjustment};

  @override
  bool accepts(PointerDownInput down) => true;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case AdjustInput(:final command):
        onCommand(command);
      case PointerDownInput(:final pointer, :final position, :final kind):
        if (_pointer == null) {
          _pointer = pointer;
          _from = position;
          _slop = computeHitSlop(kind, null);
          _drags = drags(kind);
        }
        onDown();
      case PointerMoveInput(:final pointer, :final position)
          when pointer == _pointer && _drags && !_dragged:
        _dragged = (position.dy - _from.dy).abs() > _slop;
      case PointerUpInput(:final pointer) || PointerCancelInput(:final pointer):
        if (pointer == _pointer) {
          _pointer = null;
          _dragged = false;
        }
        onUp();
      default:
        break;
    }
    return InteractionUpdate.none;
  }
}

/// Runs [onLayout] as it lays out, before [child] does: a scroll view in
/// [child] built in the same layout reads an offset corrected there.
class const _BeforeLayout({
  required final VoidCallback onLayout,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderBeforeLayout createRenderObject(BuildContext context) =>
      _RenderBeforeLayout(onLayout);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderBeforeLayout renderObject,
  ) {
    renderObject.onLayout = onLayout;
  }
}

class _RenderBeforeLayout(var VoidCallback onLayout) extends RenderProxyBox {
  @override
  void performLayout() {
    onLayout();
    super.performLayout();
  }
}
