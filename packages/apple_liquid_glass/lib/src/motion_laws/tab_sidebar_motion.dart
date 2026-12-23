import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/liquid_morph_tuning.dart';

/// How a tab scaffold's chrome on a regular width moves: the glass of the
/// sidebar's button becoming the tab sidebar and back, and the side folding
/// into its rail.
///
/// Its commands move its own values at an explicit time and open no
/// transaction, so the layout of the frame they run in keeps the spring and
/// the start the app's change gave it.
///
/// See also:
///
///  * `ColumnFold`, the drag that folds a side.
///  * `GlassTabScaffold`, the scaffold that runs it, under a `MotionScope`
///    that gives it the traits of its place.
final class TabSidebarMotion({
  super.clock,
  required double side,
  double Function()? acrossRest,
  double Function()? downRest,
}) extends Motion {
  /// Creates the motion at rest with the glass at the sidebar's button and
  /// the side [side] wide.
  ///
  /// [acrossRest] and [downRest] answer how far [across] and [down] may
  /// still swing where the glass they move stops moving on screen.
  this {
    _across = own(MotionValue<double>(0, restDistance: acrossRest));
    _down = own(MotionValue<double>(0, restDistance: downRest));
    _side = own(MotionValue<double>(side));
  }

  late final MotionValue<double> _across;
  late final MotionValue<double> _down;
  late final MotionValue<double> _side;

  /// How far the glass's place and width have gone from the button's to the
  /// sidebar's, 0 at the button and 1 at the sidebar.
  MotionValue<double> get across => _across;

  /// How far the glass's top and height have gone from the button's to the
  /// sidebar's, 0 at the button and 1 at the sidebar.
  MotionValue<double> get down => _down;

  /// The side's width.
  MotionValue<double> get side => _side;

  /// Moves the glass between the sidebar's button and the sidebar at time
  /// [t].
  ///
  /// As UIKit moves it from its bar at the top on an iPad: to the sidebar it
  /// widens across first and grows down 0.105 s later, back to the bar it
  /// shrinks up first and narrows 0.13 s later. A change before a stage starts
  /// drops that stage. Under Reduce Motion each stage runs on the liquid
  /// morph's reduced form, critically damped at 0.15 s.
  ///
  /// Fitted to the iOS 27.2 simulator (tab-sidebar-api passport, "A split view
  /// in each tab"). Measured: the Reduce Motion spring
  /// (liquid-morph-transitions passport, "Spec").
  void morph(double t, {required bool toSidebar}) {
    final to = toSidebar ? 1.0 : 0.0;
    void aim(MotionValue<double> value, Spring spring, [double delay = 0]) =>
        value.retarget(t, to, spring: spring, delay: delay);
    if (toSidebar) {
      aim(_across, _showAcross);
      aim(_down, _showDown, _showDelay);
    } else {
      aim(_down, _hideDown);
      aim(_across, _hideAcross, _hideDelay);
    }
  }

  /// Puts the glass at the sidebar or its button at once at time [t]: a
  /// window laid out anew moves it as UIKit lays out a rotated one.
  void jump(double t, {required bool toSidebar}) {
    final to = toSidebar ? 1.0 : 0.0;
    _across.snap(t, to);
    _down.snap(t, to);
  }

  /// Moves the side's width to [to] at time [t] as it folds into the rail or
  /// out of it: the package's own spring, critically damped with a 0.2 s
  /// response.
  ///
  /// A hand that moves on while it runs aims it again on the same spring.
  void fold(double t, {required double to}) =>
      _side.retarget(t, to, spring: _fold);

  /// Puts the side's width at [to] at once at time [t]: under a hand while
  /// no fold runs, or a width the app gives.
  void jumpSide(double t, {required double to}) => _side.snap(t, to);
}

const Spring _fold = Spring.response(0.2, dampingRatio: 1);

const Spring _showAcross = Spring.response(
  0.198,
  dampingRatio: 1,
  reduced: LiquidMorphTuning.reduced,
);
const Spring _showDown = Spring.response(
  0.4,
  dampingRatio: 0.9,
  reduced: LiquidMorphTuning.reduced,
);
const double _showDelay = 0.105;
const Spring _hideDown = Spring.response(
  0.287,
  dampingRatio: 0.83,
  reduced: LiquidMorphTuning.reduced,
);
const Spring _hideAcross = Spring.response(
  0.447,
  dampingRatio: 1,
  reduced: LiquidMorphTuning.reduced,
);
const double _hideDelay = 0.13;
