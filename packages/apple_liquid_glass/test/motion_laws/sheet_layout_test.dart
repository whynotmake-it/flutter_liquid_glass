import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/sheet_detent.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_layout.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/onset.dart';

const _layout = SheetLayout(
  size: Size(402, 874),
  padding: EdgeInsets.only(top: 62, bottom: 34),
  detents: [GlassSheetDetent.large, GlassSheetDetent.medium],
  selected: GlassSheetDetent.medium,
);

SheetMotion _shown() {
  final motion = SheetMotion.presented();
  motion.open(0);
  motion.layout(0, _layout);
  motion.advance(3);
  return motion;
}

void main() {
  test('a full-screen placement lays the sheet out as a full-screen sheet '
      'was: hung from the bottom edge, every detent the container, the '
      'large one docked, no capsule', () {
    const layout = SheetLayout(
      size: Size(874, 402),
      padding: EdgeInsets.only(bottom: 21),
      detents: [GlassSheetDetent.height(80), GlassSheetDetent.large],
      selected: GlassSheetDetent.large,
      stance: FullScreenSheetStance(),
    );
    expect(layout.fullScreen, isTrue);
    expect(layout.edgeAttached, isTrue);
    expect(layout.form, isFalse);
    final resolved = layout.resolve();
    expect(resolved.heights, [402, 402]);
    expect(resolved.capsules, [false, false]);
    expect(resolved.docked, 1);
    expect(layout.keyboardOverSheet, 0);
    expect(
      layout.copyWith(keyboard: 120).keyboardOverSheet,
      120,
      reason: 'the keyboard is not lifted by a bottom safe area',
    );

    const card = FormSheetStance(Rect.fromLTWH(117, 107, 580, 660));
    expect(
      card,
      isNot(const FloatingSheetStance(Rect.fromLTWH(117, 107, 580, 660))),
    );
    expect(card.toString(), startsWith('FormSheetStance(Rect.'));
    const floating = SheetLayout(
      size: Size(580, 874),
      detents: [GlassSheetDetent.large],
      selected: GlassSheetDetent.large,
      stance: card,
    );
    expect(floating.edgeAttached, isFalse);
    expect(floating.form, isTrue);
    expect(floating.copyWith(keyboard: 10).stance, card);
    expect(
      floating,
      isNot(
        const SheetLayout(
          size: Size(580, 874),
          detents: [GlassSheetDetent.large],
          selected: GlassSheetDetent.large,
          stance: FloatingSheetStance(Rect.fromLTWH(117, 107, 580, 660)),
        ),
      ),
    );
  });

  test('a resize that reorders the detents moves the docked and the '
      'undimmed detent with them', () {
    const detents = [GlassSheetDetent.large, GlassSheetDetent.height(700)];
    SheetLayout at(double height) => SheetLayout(
      size: Size(402, height),
      padding: const EdgeInsets.only(top: 62, bottom: 34),
      detents: detents,
      selected: GlassSheetDetent.large,
      largestUndimmed: detents.first,
    );
    final motion = SheetMotion.presented();
    motion.open(0);
    motion.layout(0, at(874));
    motion.advance(3);
    expect(motion.dockedIndex, 1);
    expect(motion.undimmedIndex, 1);
    motion.layout(3, at(700));
    expect(motion.dockedIndex, 0);
    expect(motion.undimmedIndex, 0);
  });

  test('a press swells a floating sheet, and not under Reduce Motion', () {
    final motion = _shown();
    final rest = motion.scale;
    motion.traits = const MotionTraits(reduceMotion: true);
    motion.press(3);
    motion.advance(4);
    expect(motion.scale, rest);
    motion.unpress(4);
    motion.traits = const MotionTraits();
    motion.press(5);
    motion.advance(6);
    expect(motion.scale, greaterThan(rest));
  });

  test("UIKit's top offset is 10 on a phone with a home indicator in "
      'compact width, 8 compact in height, and 20 elsewhere', () {
    double offset({
      bool phone = true,
      bool homeIndicator = true,
      bool compactWidth = true,
      bool compactHeight = false,
    }) => SheetLayout.topOffsetFor(
      phone: phone,
      homeIndicator: homeIndicator,
      compactWidth: compactWidth,
      compactHeight: compactHeight,
    );
    expect(offset(), 10);
    expect(offset(compactHeight: true, compactWidth: false), 8);
    expect(offset(homeIndicator: false), 20);
    expect(offset(phone: false, compactWidth: false), 20);
  });

  test('the medium detent is 0.56 of the maximum in a container taller than '
      '568 points, and 0.63 in one as tall or shorter', () {
    double medium(Size size, EdgeInsets padding) {
      final layout = SheetLayout(
        size: size,
        padding: padding,
        detents: const [GlassSheetDetent.medium],
        selected: GlassSheetDetent.medium,
      );
      return layout.resolve().heights.single - padding.bottom;
    }

    expect(
      medium(const Size(402, 874), const EdgeInsets.only(top: 62, bottom: 34)),
      closeTo(0.56 * 778, 1e-9),
    );
    expect(
      medium(const Size(320, 568), const EdgeInsets.only(top: 20)),
      closeTo(0.63 * 548, 1e-9),
    );
  });

  test('GlassSheetDetent resolves medium to 0.56 of the maximum, large to '
      'the whole maximum, and a height clamped to it', () {
    expect(GlassSheetDetent.medium.resolve(778), closeTo(435.68, 0.01));
    expect(GlassSheetDetent.large.resolve(778), 778);
    expect(const GlassSheetDetent.height(200).resolve(778), 200);
    expect(const GlassSheetDetent.height(900).resolve(778), 778);
  });

  group('before its first layout', () {
    test('an opened sheet is opening, an unopened one hidden', () {
      final motion = SheetMotion.presented();
      expect(motion.isLaidOut, isFalse);
      expect(motion.presence, PresenceStatus.hidden);
      motion.open(0);
      expect(motion.presence, PresenceStatus.opening);
    });

    test('a leave ends the presentation and the sheet never shows', () {
      final motion = SheetMotion.presented();
      motion.open(0);
      expect(motion.leave(0.1), isFalse);
      expect(motion.presence, PresenceStatus.hidden);
      motion.layout(0.2, _layout);
      motion.advance(3);
      expect(motion.offset, motion.hiddenOffset);
    });

    test('the first layout presents an opened sheet', () {
      final motion = SheetMotion.presented();
      motion.open(0);
      motion.layout(0, _layout);
      expect(motion.presence, PresenceStatus.opening);
      motion.advance(3);
      expect(motion.presence, PresenceStatus.shown);
      expect(motion.offset, closeTo(0, 1e-9));
      // Medium is the smaller of the two: the layout sorts them.
      expect(motion.index, 0);
      expect(motion.detentAt(0), 1);
      expect(motion.dockedIndex, 1);
    });
  });

  group('a keyboard', () {
    test('raises every detent by its height, up to the maximum', () {
      final motion = _shown();
      const maximum = 874.0 - 62 - 34;
      final medium = motion.heights[0];
      motion.layout(3, _layout.copyWith(keyboard: 300));
      expect(motion.heights, [medium + 300, maximum + 34]);
    });

    test('takes the sheet to its largest detent, unreported', () {
      final motion = _shown();
      motion.layout(3, _layout.copyWith(keyboard: 300));
      expect(motion.index, 1);
      motion.advance(5);
      expect(motion.drainEvents(), isEmpty);
      expect(motion.height, closeTo(motion.heights[1], 1e-9));
    });

    test("moves the sheet on the keyboard's own spring, critically damped "
        'at a response of 0.2667 s, where UIKit announces the keyboard, '
        'and at once where the keyboard comes frame by frame', () {
      final motion = _shown();
      final from = motion.height;
      motion.layout(
        3,
        _layout.copyWith(keyboard: 300),
        keyboardSprings: true,
      );
      final to = motion.heights[1];
      motion.advance(3.1);
      final share = criticalStep(0.2667, 0.1);
      expect(
        motion.height,
        moreOrLessEquals(from + (to - from) * share, epsilon: 0.5),
      );

      final live = _shown();
      live.layout(3, _layout.copyWith(keyboard: 300));
      expect(live.height, live.heights[1]);
      live.advance(3.1);
      expect(live.height, live.heights[1]);
    });

    test('hiding returns the sheet to the selected detent, unreported', () {
      final motion = _shown();
      motion.layout(3, _layout.copyWith(keyboard: 300));
      motion.advance(5);
      motion.layout(5, _layout);
      expect(motion.index, 0);
      motion.advance(7);
      expect(motion.drainEvents(), isEmpty);
      expect(motion.height, closeTo(motion.heights[0], 1e-9));
    });

    test('tall enough to raise a detent to the maximum, docks the sheet as '
        'the large detent does, whatever order the app lists them in', () {
      final motion = _shown();
      final dimming = motion.dimming;
      motion.layout(3, _layout.copyWith(keyboard: 700));
      motion.advance(6);
      expect(motion.heights[0], motion.heights[1]);
      expect(motion.dock, 1);
      expect(motion.fill, 1);
      expect(motion.dimming, dimming);
    });

    test('a layout that changes only the selected detent does nothing', () {
      final motion = _shown();
      motion.layout(3, _layout.copyWith(selected: GlassSheetDetent.large));
      expect(motion.index, 0);
      expect(motion.isSettled, isTrue);
    });
  });

  test('a form sheet leaves on a release at 1000 pt/s down or 450 points '
      'down, each on its own: the iPad Pro 11 releases (iOS 27.2 simulator, '
      'a 580 x 660 card)', () {
    const dismissed = [
      (200.5, 1032.0),
      (240.0, 1116.0),
      (255.0, 1302.0),
      (292.0, 1104.0),
      (328.0, 1674.0),
      (450.0, 1230.0),
      (346.0, 1944.0),
      (560.0, 953.0),
      (570.0, 901.0),
      (477.5, 318.0),
      (580.0, 372.0),
    ];
    const stayed = [
      (189.5, 978.0),
      (212.0, 984.0),
      (216.0, 967.0),
      (220.0, 980.0),
      (200.0, 932.0),
      (180.0, 846.0),
      (150.0, 931.0),
      (140.0, 660.0),
      (109.0, 558.0),
      (53.0, 474.0),
      (429.5, 288.0),
      (382.0, 240.0),
      (315.0, 210.0),
      (286.5, 186.0),
      (184.5, 132.0),
    ];
    for (final (travel, velocity) in dismissed) {
      expect(
        SheetLayout.formReleaseDismisses(travel: travel, velocity: velocity),
        isTrue,
        reason: '$travel points at $velocity pt/s dismissed',
      );
    }
    for (final (travel, velocity) in stayed) {
      expect(
        SheetLayout.formReleaseDismisses(travel: travel, velocity: velocity),
        isFalse,
        reason: '$travel points at $velocity pt/s returned',
      );
    }
  });

  group('clear of the window', () {
    const safe = EdgeInsets.only(top: 32, bottom: 20);

    test('a page sheet stands clear where the window has room for it, at '
        'the frames of the iPad windows (iOS 27.2 simulator, detents medium '
        'and large)', () {
      const frames = [
        (Size(1210, 834), Rect.fromLTWH(137, 76, 936, 738)),
        (Size(1180, 820), Rect.fromLTWH(122, 76, 936, 724)),
        (Size(1024, 1366), Rect.fromLTWH(44, 32, 936, 1314)),
        (Size(1366, 1024), Rect.fromLTWH(219, 76, 928, 928)),
        (Size(1032, 1376), Rect.fromLTWH(48, 32, 936, 1324)),
        (Size(1134, 1032), Rect.fromLTWH(103, 76, 928, 936)),
      ];
      for (final (window, frame) in frames) {
        expect(
          SheetLayout.detachedFrame(window, safe),
          rectMoreOrLessEquals(frame, epsilon: 1e-9),
          reason: '$window',
        );
      }
      expect(SheetLayout.detachedFrame(const Size(834, 1210), safe), isNull);
      expect(SheetLayout.detachedFrame(const Size(820, 1180), safe), isNull);
    });

    test('the side safe areas narrow the room and center the sheet in what '
        'is left; with both sides safe, the margins are 16', () {
      expect(
        SheetLayout.detachedFrame(
          const Size(1032, 1376),
          safe.copyWith(left: 50),
        ),
        isNull,
      );
      expect(
        SheetLayout.detachedFrame(
          const Size(1032, 1376),
          safe.copyWith(left: 20, right: 20),
        ),
        rectMoreOrLessEquals(
          const Rect.fromLTWH(52, 32, 928, 1324),
          epsilon: 1e-9,
        ),
      );
      expect(
        SheetLayout.detachedFrame(
          const Size(1210, 834),
          safe.copyWith(left: 40),
        ),
        rectMoreOrLessEquals(
          const Rect.fromLTWH(157, 76, 936, 738),
          epsilon: 1e-9,
        ),
      );
    });

    // The Pro 11 in landscape: the sheet's column of the window, from its
    // top to its bottom.
    const layout = SheetLayout(
      size: Size(936, 834),
      padding: EdgeInsets.only(top: 76, bottom: 20),
      detents: [GlassSheetDetent.medium, GlassSheetDetent.large],
      selected: GlassSheetDetent.medium,
      stance: FloatingSheetStance(Rect.fromLTWH(0, 76, 936, 738)),
    );

    SheetMotion shown(SheetLayout layout) {
      final motion = SheetMotion.presented();
      motion.open(0);
      motion.layout(0, layout);
      motion.advance(3);
      return motion;
    }

    test('rests at its own height on the bottom safe area, never docks and '
        'keeps glass and corners of 32 at every detent', () {
      final motion = shown(layout);
      expect(motion.heights[0], moreOrLessEquals(0.56 * 738, epsilon: 1e-9));
      expect(motion.heights[1], 738);
      expect(motion.dockedIndex, isNull);
      expect(
        motion.visibleRect(834),
        rectMoreOrLessEquals(
          const Rect.fromLTRB(0, 814 - 0.56 * 738, 936, 814),
          epsilon: 1e-6,
        ),
      );
      expect(motion.bottomRadius, 32);
      expect(motion.topRadiusFor(32), 32);
      motion.animateTo(3, 1);
      motion.advance(6);
      expect(
        motion.visibleRect(834),
        rectMoreOrLessEquals(
          const Rect.fromLTRB(0, 76, 936, 814),
          epsilon: 1e-6,
        ),
      );
      expect(motion.fill, 0);
      expect(motion.dock, 0);
      expect(motion.bottomRadius, 32);
    });

    test('hides below the window, past the safe area it stands on', () {
      final motion = shown(layout);
      motion.dismiss(3);
      motion.advance(6);
      expect(motion.isDismissed, isTrue);
      expect(motion.visibleRect(834).top, moreOrLessEquals(834, epsilon: 0.5));
    });

    test('a window turned wide lets a docked sheet go clear of its edges: '
        'it leaves the fill for glass and stops docking', () {
      final motion = shown(
        const SheetLayout(
          size: Size(834, 1210),
          padding: EdgeInsets.only(top: 32, bottom: 20),
          detents: [GlassSheetDetent.medium, GlassSheetDetent.large],
          selected: GlassSheetDetent.large,
        ),
      );
      expect(motion.dockedIndex, 1);
      expect(motion.fill, 1);
      motion.layout(3, layout.copyWith(selected: GlassSheetDetent.large));
      motion.advance(6);
      expect(motion.dockedIndex, isNull);
      expect(motion.fill, 0);
      expect(
        motion.visibleRect(834),
        rectMoreOrLessEquals(
          const Rect.fromLTRB(0, 76, 936, 814),
          epsilon: 1e-6,
        ),
      );
    });
  });
}
