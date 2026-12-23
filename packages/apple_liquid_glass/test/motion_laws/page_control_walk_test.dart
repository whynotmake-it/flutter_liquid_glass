import 'package:apple_liquid_glass/src/motion_laws/page_control_motion.dart';
import 'package:flutter/painting.dart' show AxisDirection;
import 'package:flutter_test/flutter_test.dart';

// How far from a dot's center a scrub goes before the page changes.
const _reach = (9.67 + 8) / 2 + PageControlTuning.scrubHysteresis;

(PageControlMotion, List<(double, int)>) _recorded({
  int count = 5,
  int page = 2,
  bool showsProgress = false,
}) {
  late final PageControlMotion motion;
  final picks = <(double, int)>[];
  motion = PageControlMotion(
    count: count,
    page: page,
    showsProgress: showsProgress,
    onEvent: (event) {
      if (event is PageControlPicked) picks.add((motion.now, event.page));
    },
  );
  return (motion, picks);
}

// A finger rests on the current page's dot until it scrubs.
double _scrub(PageControlMotion motion) {
  final x = motion.center(motion.page);
  motion.pointerDown(0, x);
  motion.advance(0.2);
  expect(motion.isScrubbing, isTrue);
  return x;
}

List<int> _pages(List<(double, int)> picks) => [
  for (final (_, page) in picks) page,
];

void main() {
  test('a finger that jumps past the last dot from the third of five walks '
      'the pages one at a time, at 67 and 184 ms as the iOS 27.2 simulator '
      'does, however coarse the frames', () {
    for (final frame in [1 / 120, 1 / 30, 1.0]) {
      final (motion, picks) = _recorded();
      final x = _scrub(motion);
      motion.pointerMove(1, x + 98.83);
      expect(motion.page, 2);
      expect(motion.walksAt, moreOrLessEquals(1.067, epsilon: 0.001));
      for (var t = 1.0; t < 2; t += frame) {
        motion.advance(t);
      }
      motion.advance(2);
      expect(_pages(picks), [3, 4]);
      expect(picks[0].$1 - 1, moreOrLessEquals(0.067, epsilon: 0.001));
      expect(picks[1].$1 - 1, moreOrLessEquals(0.184, epsilon: 0.001));
      expect(motion.walksAt, isNull);
    }
  });

  test('a late frame shows the page the clock reached', () {
    final (motion, picks) = _recorded();
    final x = _scrub(motion);
    motion.pointerMove(1, x + 98.83);
    motion.advance(1.1);
    expect(motion.page, 3);
    expect(_pages(picks), [3]);
    motion.advance(1.3);
    expect(motion.page, 4);
    expect(_pages(picks), [3, 4]);
  });

  test('a move across one threshold changes the page at its own time, either '
      'way', () {
    final (motion, picks) = _recorded();
    final x = _scrub(motion);
    motion.pointerMove(0.5, x + _reach - 0.2);
    expect(picks, isEmpty);
    motion.pointerMove(0.6, x + _reach + 0.2);
    expect(picks, [(0.6, 3)]);
    expect(motion.walksAt, isNull);
    motion.pointerMove(0.7, x + 9.67 + 8 - _reach - 0.2);
    expect(picks, [(0.6, 3), (0.7, 2)]);
  });

  test('within the dots a move steps the page one dot toward the finger, '
      'however many thresholds it crosses, as UIKit does per touch sample, '
      'and walks nothing', () {
    final (motion, picks) = _recorded(count: 7, page: 1);
    final x = _scrub(motion);
    const pitch = 9.67 + 8;
    motion.pointerMove(1, x + 4.5 * pitch);
    expect(_pages(picks), [2]);
    expect(motion.walksAt, isNull);
    motion.pointerMove(1.016, x + 4.5 * pitch);
    motion.pointerMove(1.033, x + 4.5 * pitch);
    expect(_pages(picks), [2, 3, 4]);
    motion.advance(3);
    expect(_pages(picks), [2, 3, 4]);
    motion.pointerMove(3, x + 2 * pitch);
    expect(_pages(picks), [2, 3, 4, 3]);
  });

  test('a walk past the last dot stops as the finger comes back within the '
      'dots, which step the page per move from there', () {
    final (motion, picks) = _recorded(count: 7, page: 1);
    final x = _scrub(motion);
    const pitch = 9.67 + 8;
    motion.pointerMove(1, x + 8 * pitch);
    expect(motion.walksAt, isNotNull);
    motion.advance(1.15);
    expect(picks, isNotEmpty);
    final walked = motion.page;
    expect(walked, inInclusiveRange(2, 5));
    motion.pointerMove(1.15, x + pitch);
    expect(motion.walksAt, isNull);
    expect(motion.page, walked - 1);
    final steps = picks.length;
    motion.advance(3);
    expect(picks.length, steps);
  });

  test('a walk ends with the touch: a jump lifted before its first step '
      'picks nothing', () {
    final (motion, picks) = _recorded();
    final x = _scrub(motion);
    motion.pointerMove(1, x + 98.83);
    motion.pointerUp(1.03, x + 98.83);
    expect(motion.walksAt, isNull);
    motion.advance(2);
    expect(picks, isEmpty);
    expect(motion.isSettled, isTrue);
  });

  test('a new count keeps the scrub going and the indicators that stay on '
      'their springs', () {
    PageControlMotion progressing() =>
        PageControlMotion(count: 5, page: 1, showsProgress: true);
    final (motion, picks) = _recorded(page: 1, showsProgress: true);
    final twin = progressing();
    for (final m in [motion, twin]) {
      m
        ..setPage(0, 2)
        ..pointerDown(0.05, m.center(2))
        ..advance(0.2);
    }
    motion.count = 7;
    expect(motion.isScrubbing, isTrue);
    expect(motion.width(5), 9.67);
    expect(motion.width(6), 9.67);
    for (final t in [0.2, 0.25, 0.4, 1.0]) {
      motion.advance(t);
      twin.advance(t);
      for (var i = 0; i < 5; i++) {
        expect(motion.width(i), twin.width(i), reason: 'indicator $i at $t');
      }
    }
    motion.pointerMove(1.1, motion.center(2) + _reach + 0.5);
    expect(picks, [(1.1, 3)]);
  });

  test('a count that shrinks under the page clamps it, drops the indicators '
      'past it and moves the window at once; grown again, the new ones rest '
      'as dots', () {
    final (motion, picks) = _recorded(count: 12, page: 9);
    motion.count = 5;
    expect(motion.page, 4);
    expect(
      motion.indicatorRects(direction: AxisDirection.right),
      hasLength(5),
    );
    expect([for (var i = 0; i < 5; i++) motion.scaleOf(i)], everyElement(1));
    expect(
      motion.size.width,
      moreOrLessEquals(PageControlMotion.sizeFor(5).width, epsilon: 0.01),
    );
    motion.count = 12;
    expect(motion.page, 4);
    expect(motion.width(11), 9.67);
    expect(motion.scaleOf(11), 0);
    expect(picks, isEmpty);
  });

  test('a count that shrinks while a scrub walks clamps the walk', () {
    final (motion, picks) = _recorded();
    final x = _scrub(motion);
    motion.pointerMove(1, x + 98.83);
    motion.advance(1.03);
    motion.count = 4;
    motion.advance(2);
    expect(_pages(picks), [3]);
    expect(motion.walksAt, isNull);

    final (under, underPicks) = _recorded();
    final from = _scrub(under);
    under.pointerMove(1, from + 98.83);
    under.advance(1.1);
    expect(under.page, 3);
    under.count = 3;
    expect(under.page, 2);
    under.advance(2);
    expect(_pages(underPicks), [3]);
    expect(under.walksAt, isNull);
    expect(under.isScrubbing, isTrue);
  });

  test('showsProgress set on a running motion puts the indicators at their '
      'widths at once', () {
    final motion = PageControlMotion(count: 5, page: 2);
    final plain = motion.contentWidth;
    motion.showsProgress = true;
    expect(motion.width(2), PageControlTuning.progressIndicatorWidth);
    expect(
      motion.contentWidth,
      moreOrLessEquals(plain + 27.33 - 9.67, epsilon: 1e-9),
    );
    motion
      ..setPage(1, 3)
      ..advance(1.05);
    expect(motion.width(3), inExclusiveRange(9.67, 27.33));
    expect(motion.fillOpacity(2), inExclusiveRange(0, 1));
    motion.showsProgress = false;
    for (var i = 0; i < 5; i++) {
      expect(motion.width(i), 9.67);
    }
    expect(motion.fillOpacity(2), 0);
    expect(motion.contentWidth, moreOrLessEquals(plain, epsilon: 1e-9));
  });
}
