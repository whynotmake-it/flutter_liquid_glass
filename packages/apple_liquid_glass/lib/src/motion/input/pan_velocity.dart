import 'dart:ui' show Offset;

/// The velocity a touch releases at, as UIKit's pan recognizer reports it:
/// a fifth of the velocity of its last move and four fifths of the move
/// before, each move's distance over its time.
///
/// The lift adds no move, and nothing decays while the finger holds still:
/// a finger that stops and then lifts releases at the speed of its last
/// moves, however long it stopped.
///
/// UIKit: `UIPanGestureRecognizer.velocity(in:)`.
///
/// Measured (navigation pages passport, "Zoom dismiss release: which space,
/// which velocity").
///
/// See also:
///
///  * `PointerUpInput.velocity`, where the velocity of a lift arrives.
///  * `Projection`, which turns a release velocity into where it lands.
final class PanVelocityTracker() {
  /// Creates a tracker that has seen no move.
  this;

  // A move shorter than this reads no velocity.
  static const double _shortestMove = 0.001;
  static const double _stopped = 0.04;

  (double, Offset)? _last;
  (Offset, double) _move = (Offset.zero, 0);
  (Offset, double)? _before;

  /// Adds the touch's [position] at [time], in seconds: its down and each
  /// move.
  void addPosition(double time, Offset position) {
    if (_last case (final at, final from)) {
      final dt = time - at;
      if (dt <= 0) return;
      _before = _move;
      _move = (position - from, dt);
    }
    _last = (time, position);
  }

  /// The velocity, in logical pixels per second, of a touch that lifts now.
  Offset get velocity {
    final last = _velocityOf(_move);
    return switch (_before) {
      final before? when before.$2 > 0 =>
        last * 0.2 + _velocityOf(before) * 0.8,
      _ => last,
    };
  }

  /// Whether the touch stayed still for longer than 40 ms before [time], in
  /// seconds, as a finger that stops before it lifts does.
  ///
  /// NEAR, ours: not measured.
  bool heldStillAt(double time) => switch (_last) {
    (final at, _) => time - at > _stopped,
    null => false,
  };

  static Offset _velocityOf((Offset, double) move) {
    final (distance, dt) = move;
    return dt < _shortestMove ? Offset.zero : distance / dt;
  }
}
