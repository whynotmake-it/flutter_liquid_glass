import 'package:apple_liquid_glass/src/widgets/controls/wheel_frame.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The type of an iOS picker wheel's rows, the date picker's and
/// `UIPickerView`'s alike.
///
/// Measured (picker passport, "Wheel geometry").
@internal
abstract final class WheelLook() {
  /// The size of a row's title.
  static const double titleSize = 21;

  /// The size of the title in the band.
  static const double selectedTitleSize = 23.5;
}

/// A part of a picker that shows the keyboard focus and the pointer over it
/// in [highlights]: the ring inside its [shape], the hover's wash over it.
@internal
Widget glassPickerHighlight(
  GlassHighlightLook highlights, {
  required ValueListenable<Set<WidgetState>> states,
  required Widget child,
  LiquidShape shape = LiquidRoundedSuperellipse.capsule,
}) => GlassHighlightPaint(
  focusColor: highlights.focusColor,
  hoverColor: highlights.hoverColor,
  states: states,
  shape: shape,
  inside: true,
  wash: true,
  child: child,
);

/// A 216 point picker's fade, over rows faded to 0.4; a `UIPickerView` fades
/// by the same mask over its own 0.447.
///
/// Measured on an iPhone 16 Pro: the calendar's month and year wheels, light
/// and dark (date picker passport, "Spec - time wheels").
@internal
const pickerWheelFade = GlassWheelFade([
  GlassWheelFadeStop(17, 1),
  GlassWheelFadeStop(31.3, 0.9),
  GlassWheelFadeStop(58.3, 0.81),
  GlassWheelFadeStop(77.6, 0.475),
  GlassWheelFadeStop(87.1, 0.23),
  GlassWheelFadeStop(96, 0),
]);
