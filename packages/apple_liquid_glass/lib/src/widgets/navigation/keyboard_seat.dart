import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/raw/keyboard_guide.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A box's tight constraints that carry how far from the box's edge the
/// content keeps clear of a bar at that edge, measured in the same layout,
/// as a `Scaffold`'s body learns its bars' heights: the content builds in
/// layout with its padding grown to it.
@internal
final class const BarRoomConstraints._(
  double width,
  double height, {

  /// How far the content keeps clear of the bar.
  required final double room,
}) extends BoxConstraints {
  this : super.tightFor(width: width, height: height);

  /// Constraints tight to [size] that carry [room].
  factory BarRoomConstraints.tight(Size size, {required double room}) =>
      BarRoomConstraints._(size.width, size.height, room: room);

  @override
  bool operator ==(Object other) =>
      super == other && other is BarRoomConstraints && other.room == room;

  @override
  int get hashCode => Object.hash(super.hashCode, room);
}

/// Seats [bar] at the bottom of its box on the keyboard: [gap] above the
/// keyboard in the box, where it rides ([GlassKeyboardGuide]), and [rest] above
/// the box's bottom where that stands higher, as it does with no keyboard.
///
/// With [content] the seat fills its box and lays the content out under
/// the bar, built in layout with how far above the box's bottom the bar's
/// top stands; without, it is as tall as the bar stands above its bottom.
/// The bar takes the box's width and lays out as tall as it is.
@internal
class const KeyboardSeat({
  /// The space between the keyboard and the bar.
  required final double gap,

  /// How far the bar stands above the box's bottom at the least.
  required final double rest,

  /// The bar.
  required final Widget bar,

  /// Builds what lies under the bar, given how far above the box's bottom
  /// the bar's top stands; null for a seat as tall as the bar stands.
  final Widget Function(BuildContext context, double room)? content,
  super.key,
}) extends StatefulWidget {
  /// Seats [bar] [gap] above the keyboard, at least [rest] above the bottom.
  this;

  /// How far above its box's bottom a bar seated [gap] above a keyboard
  /// [keyboard] high stands, at least [rest] above it.
  static double barBottom({
    required double keyboard,
    required double gap,
    required double rest,
  }) => math.max(keyboard + gap, rest);

  @override
  State<KeyboardSeat> createState() => _KeyboardSeatState();
}

class _KeyboardSeatState() extends State<KeyboardSeat> {
  late final _ride = GlassKeyboardGuide(clock: MotionClockScope.of(context));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ride.read(context);
  }

  @override
  void dispose() {
    _ride.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    return _Seat(
      ride: _ride,
      gap: widget.gap,
      rest: widget.rest,
      following: followsMotion(context),
      bar: widget.bar,
      content: content == null
          ? null
          : LayoutBuilder(
              builder: (context, constraints) =>
                  content(context, (constraints as BarRoomConstraints).room),
            ),
    );
  }
}

enum _SeatSlot() {
  content,
  bar,
}

class const _Seat({
  required final ValueListenable<double> ride,
  required final double gap,
  required final double rest,
  required final bool following,
  required final Widget bar,
  required final Widget? content,
}) extends SlottedMultiChildRenderObjectWidget<_SeatSlot, RenderBox> {
  @override
  Iterable<_SeatSlot> get slots => _SeatSlot.values;

  @override
  Widget? childForSlot(_SeatSlot slot) => switch (slot) {
    _SeatSlot.content => content,
    _SeatSlot.bar => bar,
  };

  @override
  _RenderSeat createRenderObject(BuildContext context) => _RenderSeat(
    ride: ride,
    gap: gap,
    rest: rest,
  )..following = following;

  @override
  void updateRenderObject(BuildContext context, _RenderSeat renderObject) =>
      renderObject
        ..ride = ride
        ..gap = gap
        ..rest = rest
        ..following = following;
}

class _RenderSeat({
  required var ValueListenable<double> _ride,
  required var double _gap,
  required var double _rest,
}) extends RenderBox
    with
        SlottedContainerRenderObjectMixin<_SeatSlot, RenderBox>,
        RenderMotionFollowMixin {
  this {
    motionFollow.hear([(_ride, markNeedsLayout)]);
  }

  ValueListenable<double> get ride => _ride;
  set ride(ValueListenable<double> value) {
    if (identical(value, _ride)) return;
    _ride = value;
    motionFollow.hear([(value, markNeedsLayout)]);
    markNeedsLayout();
  }

  double get gap => _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  double get rest => _rest;
  set rest(double value) {
    if (value == _rest) return;
    _rest = value;
    markNeedsLayout();
  }

  RenderBox? get _bar => childForSlot(_SeatSlot.bar);
  RenderBox? get _content => childForSlot(_SeatSlot.content);

  double get _barBottom =>
      KeyboardSeat.barBottom(keyboard: _ride.value, gap: _gap, rest: _rest);

  static BoxConstraints _barConstraints(BoxConstraints constraints) =>
      BoxConstraints(
        minWidth: constraints.maxWidth,
        maxWidth: constraints.maxWidth,
        maxHeight: constraints.maxHeight,
      );

  @override
  double computeMinIntrinsicWidth(double height) =>
      _bar?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _bar?.getMaxIntrinsicWidth(height) ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _barBottom + (_bar?.getMinIntrinsicHeight(width) ?? 0);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _barBottom + (_bar?.getMaxIntrinsicHeight(width) ?? 0);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    if (_content != null) return constraints.biggest;
    final bar = _bar?.getDryLayout(_barConstraints(constraints)).height ?? 0;
    return constraints.constrain(
      Size(constraints.maxWidth, _barBottom + bar),
    );
  }

  @override
  void performLayout() {
    final constraints = this.constraints;
    final bar = _bar;
    var height = 0.0;
    if (bar != null) {
      bar.layout(_barConstraints(constraints), parentUsesSize: true);
      height = bar.size.height;
    }
    final bottom = _barBottom;
    final content = _content;
    size = content != null
        ? constraints.biggest
        : constraints.constrain(Size(constraints.maxWidth, bottom + height));
    if (bar != null) {
      (bar.parentData! as BoxParentData).offset = Offset(
        0,
        size.height - bottom - height,
      );
    }
    if (content != null) {
      content.layout(BarRoomConstraints.tight(size, room: bottom + height));
      (content.parentData! as BoxParentData).offset = Offset.zero;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in [_content, _bar]) {
      if (child == null) continue;
      context.paintChild(
        child,
        offset + (child.parentData! as BoxParentData).offset,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in [_bar, _content]) {
      if (child == null) continue;
      final hit = result.addWithPaintOffset(
        offset: (child.parentData! as BoxParentData).offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }
}
