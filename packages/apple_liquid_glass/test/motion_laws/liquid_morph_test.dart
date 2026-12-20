import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/liquid_morph_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_morph_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/tab_minimize.dart';
import 'package:apple_liquid_glass/src/motion_laws/tab_sidebar_motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("iOS 27's liquid morph: 0.3 at damping 0.8, 0.15 critically damped "
      'under Reduce Motion; a menu opens on 0.5 / 0.75 and closes on '
      '0.7 / 0.8 at speed 0.7, and the tab bar morphs on it', () {
    const morph = LiquidMorphTuning.morph;
    expect(morph.response, 0.3);
    expect(morph.dampingRatio, 0.8);
    expect(morph.resolve(reduceMotion: true), const Spring.response(0.15));
    expect(TabBarMinimizeTuning.morphSpring, morph);
    expect(MenuMorphSpec.standard.eject, LiquidMorphTuning.eject);
    expect(MenuMorphSpec.standard.absorb, LiquidMorphTuning.absorb);
    expect(MenuMorphSpec.standard.speed, 0.7);
  });

  test('under Reduce Motion the sidebar morph runs each stage on the '
      "liquid morph's reduced form", () {
    double downAt({required bool reduceMotion}) {
      final clock = ManualMotionClock();
      final glass = TabSidebarMotion(clock: clock, side: 320)
        ..traits = MotionTraits(reduceMotion: reduceMotion)
        ..morph(clock.now, toSidebar: true);
      clock.advanceTo(0.105 + 0.15);
      glass.advance(clock.now);
      return glass.down.valueAt(glass.now);
    }

    expect(downAt(reduceMotion: true), greaterThan(0.98));
    expect(downAt(reduceMotion: false), lessThan(0.9));
  });
}
