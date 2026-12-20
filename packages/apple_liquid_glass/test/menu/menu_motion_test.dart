import 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_values.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const _button = Rect.fromLTWH(24, 80, 44, 44);

MenuMotion _motion() => MenuMotion(
  source: MenuSource(_button),
  bounds: const Size(402, 874),
  itemCount: 3,
);

void main() {
  test("a menu's motion asks for every vsync of a 120 Hz display: the "
      "device's rows step at 120 Hz (menu-button.md)", () {
    expect(_motion().needsFullFrameRate, isTrue);
  });

  test('a close from code starts at the time it is given, and the menu is '
      'gone once the close has run', () {
    final motion = _motion();
    motion.open(0);
    motion.advance(1);
    motion.close(1.1);
    expect(motion.now, 1.1);
    expect(motion.isClosing, isTrue);
    motion.advance(3);
    expect(motion.isPresented, isFalse);
  });
}
