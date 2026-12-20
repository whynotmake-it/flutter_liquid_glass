import 'package:apple_liquid_glass/motion/input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a release reads a fifth of the last move and four fifths of the one '
      'before', () {
    final pan = PanVelocityTracker()
      ..addPosition(0, Offset.zero)
      ..addPosition(0.010, const Offset(0, 10))
      ..addPosition(0.018, const Offset(0, 14));
    // The last move 4 / 0.008 = 500, the one before 10 / 0.010 = 1000.
    expect(pan.velocity.dy, closeTo(0.2 * 500 + 0.8 * 1000, 1e-9));
  });

  test('a single move reads its own velocity', () {
    final pan = PanVelocityTracker()
      ..addPosition(0, Offset.zero)
      ..addPosition(0.010, const Offset(6, 0));
    expect(pan.velocity.dx, closeTo(600, 1e-9));
  });

  test('a hold keeps the speed of the moves before it, and the lift adds '
      'none', () {
    final pan = PanVelocityTracker();
    for (var ms = 0; ms <= 40; ms += 8) {
      pan.addPosition(ms / 1000, Offset(2.0 * ms, 0));
    }
    expect(pan.velocity.dx, closeTo(2000, 1e-9));
    expect(pan.heldStillAt(0.4), isTrue);
    expect(pan.heldStillAt(0.072), isFalse);
  });

  test('a move shorter than a millisecond reads nothing, and positions at '
      'the same time add no move', () {
    final pan = PanVelocityTracker()
      ..addPosition(0, Offset.zero)
      ..addPosition(0.0005, const Offset(0, 5));
    expect(pan.velocity, Offset.zero);
    pan
      ..addPosition(0.0005, const Offset(0, 50))
      ..addPosition(0.0105, const Offset(0, 15));
    expect(pan.velocity.dy, closeTo(0.2 * 1000, 1e-9));
  });
}
