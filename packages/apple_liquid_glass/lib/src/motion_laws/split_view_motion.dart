import 'package:apple_liquid_glass/motion/animation.dart';

/// How a split view moves: its primary column sliding in and out, and its
/// columns moving to widths given from code.
///
/// The split view passport captures it at rest only: the sidebar's showing and
/// hiding and a drag between the columns are not measured, so its springs are
/// this package's own.
///
/// Its commands move its own values at an explicit time and open no
/// transaction, so a `MotionLayout` changed in the same frame keeps the
/// spring the app gave it, or jumps without one.
///
/// See also:
///
///  * `GlassSplitView`, the widget that runs it, under a `MotionScope` that
///    gives it the traits of its place.
final class SplitViewMotion({super.clock, bool shown = true}) extends Motion {
  /// Creates the motion of a split view at rest, its primary column [shown]
  /// or hidden.
  this {
    _reveal = own(MotionValue<double>(shown ? 1 : 0));
    _share = own(MotionValue<double>(1));
  }

  late final MotionValue<double> _reveal;
  late final MotionValue<double> _share;

  /// How far the primary column shows, from 0 to 1.
  MotionValue<double> get reveal => _reveal;

  /// How far the columns have moved from their last widths to the ones
  /// given from code, from 0 to 1.
  MotionValue<double> get share => _share;

  /// Slides the primary column in or out at time [t]: from the sidebar
  /// button or from code.
  void show(double t, {required bool shown}) =>
      _reveal.retarget(t, shown ? 1 : 0, spring: _toggle);

  /// Puts the primary column on [shown] at once at time [t]: a change of
  /// the view's mode moves it as UIKit's moves on a rotation.
  void jump(double t, {required bool shown}) => _reveal.snap(t, shown ? 1 : 0);

  /// Starts the columns' move from their last widths to new ones given from
  /// code at time [t]: a return to the preferred width or a step of the
  /// keyboard.
  void resize(double t) {
    _share.snap(t, 0);
    _share.retarget(t, 1, spring: _resize);
  }
}

const Spring _toggle = Spring.smooth;
const Spring _resize = Spring.smooth;
