import 'package:apple_liquid_glass/src/raw/caret_drag.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('down, the caret holds its line for 39 points and then follows the '
      'line 39 above the finger both ways; the loupe drops at 33.15', () {
    final drag = CaretDrag(start: const Offset(100, 50));
    expect(drag.align(const Offset(110, 60)), const Offset(110, 50));
    expect(drag.lineBreakProgress, closeTo(10 / 39, 1e-12));
    expect(drag.dropped, isFalse);
    expect(drag.align(const Offset(110, 83.1)).dy, 50);
    expect(drag.dropped, isFalse);
    drag.align(const Offset(110, 83.2));
    expect(drag.dropped, isTrue);
    drag.align(const Offset(110, 60));
    expect(drag.dropped, isTrue);
    expect(drag.align(const Offset(110, 89)).dy, 50);
    expect(drag.align(const Offset(110, 90)).dy, 51);
    expect(drag.align(const Offset(110, 70)).dy, 31);
    expect(drag.lineBreakProgress, closeTo(20 / 39, 1e-12));
  });

  test('up, past 2 points the start moves to the finger at every step of '
      'more than 2, so the caret follows the finger a step behind', () {
    final drag = CaretDrag(start: const Offset(100, 50));
    expect(drag.align(const Offset(100, 48)).dy, 50);
    expect(drag.align(const Offset(100, 47.9)).dy, 50);
    expect(drag.align(const Offset(100, 44)).dy, 47.9);
    expect(drag.align(const Offset(100, 43)).dy, 44);
    expect(drag.lineBreakProgress, 0);
  });

  test("a grabbed caret moves by the finger's travel, and follows it up "
      'only past the depth it was grabbed at below its top', () {
    // The caret of a 28 point line, centre (90, 50), grabbed at (100, 60).
    final drag = CaretDrag(
      start: const Offset(100, 60),
      offset: const Offset(10, 10),
      startFromTop: 24,
    );
    expect(drag.align(const Offset(100, 60)), const Offset(90, 50));
    expect(drag.align(const Offset(130, 40)), const Offset(120, 50));
    expect(drag.align(const Offset(130, 33)), const Offset(120, 50));
    expect(drag.align(const Offset(130, 30)), const Offset(120, 23));
  });

  test("the caret stays a point inside the text's box", () {
    expect(
      CaretDrag(
        start: const Offset(100, 5),
        offset: const Offset(0, 10),
      ).align(const Offset(100, 5), bottom: 30),
      const Offset(100, 1),
    );
    expect(
      CaretDrag(
        start: const Offset(100, 40),
        offset: const Offset(0, -20),
      ).align(const Offset(100, 40), bottom: 30),
      const Offset(100, 29),
    );
    expect(
      CaretDrag(
        start: const Offset(100, 5),
      ).align(const Offset(100, 5), top: -20, bottom: 30).dy,
      5,
    );
  });
}
