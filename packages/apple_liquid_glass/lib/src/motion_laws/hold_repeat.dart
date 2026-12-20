/// UIKit's autorepeat of a control held down: the first repeat 0.5 s after
/// the touch, then every 0.5 s for five repeats, every 0.1 s up to the
/// twentieth and every 0.05 s after.
///
/// Measured on a device and the iOS 27.2 simulator (stepper passport, "Device"
/// and "Behaviour with real touches").
///
/// See also:
///
///  * `GlassStepper`, which repeats by it.
final class HoldRepeat() {
  /// Creates a repeat that has not started.
  this;

  /// The wait before the next repeat after [count] repeats in a row.
  static double interval(int count) => count <= 5
      ? 0.5
      : count < 20
      ? 0.1
      : 0.05;

  double? _due;
  int _count = 0;
  bool _repeated = false;

  /// When the next repeat is due, or null while no touch holds.
  double? get due => _due;

  /// Whether the current touch has repeated.
  bool get repeated => _repeated;

  /// Starts the clock for a touch that came down at [t].
  void start(double t) {
    reset();
    _due = t + interval(0);
  }

  /// Stops the clock and forgets the touch.
  void reset() {
    _due = null;
    _count = 0;
    _repeated = false;
  }

  /// Moves the clock to [time]: whether a repeat fires now.
  ///
  /// Where the finger is off the control or it cannot step ([fires] false), a
  /// due repeat is skipped and the cadence goes back to where the first
  /// repeat left it: half a second between repeats up to the sixth.
  bool advance(double time, {required bool fires}) {
    final due = _due;
    if (due == null || time < due) return false;
    if (fires) {
      _repeated = true;
      _count++;
    } else if (_count > 0) {
      _count = 1;
    }
    _due = due + interval(_count);
    return fires;
  }
}
