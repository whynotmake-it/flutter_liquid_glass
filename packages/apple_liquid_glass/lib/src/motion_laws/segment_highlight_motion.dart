import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/animation.dart';

/// The dimming of a segmented control's labels under the finger (UIKit
/// `UISegmentedControl`'s segment labels).
///
/// A touch on a segment that is not selected dims its label to [dimmedOpacity]
/// in light, [darkDimmedOpacity] in dark, over [dimDuration]. While the finger
/// slides, the dimming follows the segment under it: that one dims and the
/// one it left returns, both over [dimDuration] from where they are; a finger
/// that leaves the control's reach returns the label the same way, and one
/// that comes back dims it again ([move]). The release or a cancel returns
/// it over [restoreDuration]. All on [curve]. Times are seconds.
///
/// Fidelity: a value from another source says so on itself. The selected
/// segment and a finger sliding to another segment are not measured.
///
/// Measured on the iOS 27 simulator: the dim, its time and the curve of the
/// animations UIKit adds to the label (segmented-control passport, "Spec").
///
/// See also:
///
///  * `SelectorMotion`, which holds one.
///  * `GlassSegmentedControl`, the widget that shows it.
final class SegmentHighlightMotion() extends Motion {
  /// Creates a highlight at rest, undimmed.
  this;

  /// The opacity a pressed label dims to in light.
  static const double dimmedOpacity = 0.2;

  /// The opacity a pressed label dims to in dark.
  ///
  /// Measured.
  static const double darkDimmedOpacity = 0.4;

  /// The duration of a dimming, and of a return while the finger is down.
  static const double dimDuration = 0.47;

  /// The duration of the return to full opacity on release.
  ///
  /// Measured on the iOS 27 simulator (segmented-control passport, "Spec").
  static const double restoreDuration = 0.2;

  /// The curve of both: Core Animation's default timing function.
  static const Curve curve = Curves.ease;

  late final _dim = own(MotionValue<double>(1));
  late final _restore = own(MotionValue<double>(1));
  int? _index;
  int? _restoring;
  double _dimmed = dimmedOpacity;

  /// The segment whose label is dimmed, or dims, if any.
  int? get index => _index;

  /// A touch went down on segment [index] at [t]; its label dims to
  /// [dimmed].
  void press(double t, int index, {double dimmed = dimmedOpacity}) {
    advance(t);
    _dimmed = dimmed;
    _index = null;
    _move(t, index, startFrom: 1);
  }

  /// At [t] the finger is over segment [index], or over no segment the
  /// dimming follows (out of reach, or on the selected segment) for null.
  void move(double t, int? index) {
    advance(t);
    if (index == _index) return;
    _move(t, index);
  }

  void _move(double t, int? index, {double? startFrom}) {
    final from =
        startFrom ??
        (index != null && index == _restoring ? _restore.valueAt(t) : 1.0);
    final left = _index;
    if (left != null) {
      _restoring = left;
      _restore.snap(t, _dim.valueAt(t));
      _restore.animate(
        t,
        1,
        animation: const TimingCurve(duration: dimDuration, curve: curve),
      );
    } else if (index == _restoring) {
      _restoring = null;
    }
    _index = index;
    if (index == null) return;
    _dim.snap(t, from);
    _dim.animate(
      t,
      _dimmed,
      animation: const TimingCurve(duration: dimDuration, curve: curve),
    );
  }

  /// The touch ended, or was cancelled, at [t].
  void release(double t) {
    advance(t);
    final index = _index;
    if (index == null) return;
    _index = null;
    _restoring = index;
    _restore.snap(t, _dim.valueAt(t));
    _restore.animate(
      t,
      1,
      animation: const TimingCurve(duration: restoreDuration, curve: curve),
    );
  }

  /// The opacity of segment [index]'s label.
  double opacity(int index) => index == _index
      ? _dim.valueAt(now)
      : index == _restoring
      ? _restore.valueAt(now)
      : 1;

  @override
  void didAdvance(double t) {
    if (_restoring != null && _restore.restsAt(t)) _restoring = null;
  }
}
