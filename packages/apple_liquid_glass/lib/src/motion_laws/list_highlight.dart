import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:flutter/animation.dart';

/// The highlight of a tappable list row (UIKit `UITableViewCell` in a
/// table).
///
/// Inside a scroll view the highlight waits [touchDelay] after the touch
/// went down; a tap released sooner shows it at the release. It appears
/// at full strength, without a fade. A scroll that takes the touch removes
/// it at once. A tap's release fades it out over [fadeDuration] on
/// [fadeCurve]: UIKit keeps the tapped row selected until the app
/// deselects it, and this is `deselectRow(at:animated: true)`, the fade of
/// the standard tap handler.
///
/// As a [PointerFollower] it shows at the touch's arrival: a region inside
/// a scroll view delivers the touch once the scroll's delay has passed, or
/// at its release if that comes sooner.
///
/// Times are seconds.
///
/// Measured on the iOS 27 simulator: the highlight shows the scroll view's
/// touch delay, 0.15 s, after the touch, a frame later; the fade is the
/// row's own animation (lists passport, "Not reproduced / open").
///
/// A selected row ([setSelected]) shows its highlight at full strength
/// whatever touches do, as UIKit draws the selected row of a table that
/// keeps its selection, and fades out as after a tap when it stops being
/// selected.
///
/// See also:
///
///  * `GlassListRow`, the row that shows it.
final class ListRowHighlightMotion({super.clock})
    extends Motion
    implements PointerFollower {
  /// Creates a highlight that does not show.
  this;

  /// The delay between a touch and the highlight inside a scroll view.
  static const double touchDelay = InteractionSession.scrollDelay;

  /// The duration of the fade after a tap.
  static const double fadeDuration = 0.5;

  /// The curve of the fade after a tap: UIKit's ease-in-ease-out.
  static const Curve fadeCurve = Curves.easeInOut;

  late final _opacity = own(MotionValue<double>(0));
  bool _shown = false;
  bool _selected = false;

  /// How strongly the row shows highlighted, 0 to 1.
  double get opacity => _opacity.valueAt(now);

  /// At [t] the touch that went down at [contact] becomes a tap: the
  /// highlight shows [delay] after the contact, or at once when that has
  /// passed.
  void press(double t, {required double contact, double delay = touchDelay}) {
    advance(t);
    _shown = true;
    if (_selected) return;
    final at = contact + delay;
    _opacity.animate(
      t,
      1,
      animation: const TimingCurve.linear(duration: 0),
      delay: at > t ? at - t : 0,
    );
  }

  /// The tap was released at [t]: a highlight not shown yet shows now, and
  /// it fades out.
  void fadeOut(double t) {
    advance(t);
    if (!_shown) return;
    _shown = false;
    if (_selected) return;
    _opacity.snap(t, 1);
    _opacity.animate(
      t,
      0,
      animation: const TimingCurve(duration: fadeDuration),
    );
  }

  /// The touch went to a scroll at [t]: the highlight goes at once.
  void clear(double t) {
    advance(t);
    _shown = false;
    if (!_selected) _opacity.snap(t, 0);
  }

  /// At [t] the row becomes [selected] (UIKit `setSelected(_:animated:)`):
  /// the highlight shows at once and stays, or fades out over
  /// [fadeDuration] on [fadeCurve].
  void setSelected(double t, {required bool selected}) {
    advance(t);
    if (_selected == selected) return;
    _selected = selected;
    _shown = false;
    if (selected) {
      _opacity.snap(t, 1);
      return;
    }
    _opacity.animate(
      t,
      0,
      animation: const TimingCurve(duration: fadeDuration),
    );
  }

  @override
  void down(PointerDownInput input) =>
      press(input.time, contact: input.contactTime, delay: 0);

  @override
  void move(PointerMoveInput input) {}

  @override
  void up(PointerUpInput input) => fadeOut(input.time);

  @override
  void cancel(PointerCancelInput input) => clear(input.time);

  @override
  void hover(PointerHoverInput input) {}
}
