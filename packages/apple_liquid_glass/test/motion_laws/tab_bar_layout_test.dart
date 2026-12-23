import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/motion_laws/tab_bar_layout.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

// The bars of an iPhone 16 Pro (402 pt, 360 available): the title widths,
// the bar's width and each button's leading edge and width in the bar.
const _device = <(String, List<double>, double, List<(double, double)>)>[
  ('en 2', [29, 35], 188, [(4, 94), (90, 94)]),
  ('en 3', [29, 35, 28], 274, [(4, 94), (90, 94), (176, 94)]),
  (
    'en 4',
    [29, 35, 28, 36.33],
    360,
    [(4, 98), (88.67, 98), (173.33, 98), (258, 98)],
  ),
  (
    'en 5',
    [29, 35, 28, 36.33, 34.33],
    360,
    [(4, 77), (72.75, 77), (141.5, 77), (210.25, 77), (279, 77)],
  ),
  ('ru 2', [40.67, 56.33], 192.67, [(4, 96.33), (92.33, 96.33)]),
  (
    'ru 3',
    [40.67, 56.33, 56],
    281,
    [(4, 96.33), (92.33, 96.33), (180.67, 96.33)],
  ),
  (
    'ru 4',
    [40.67, 56.33, 56, 32],
    360,
    [(4, 96.33), (89.22, 96.33), (174.44, 96.33), (259.67, 96.33)],
  ),
  (
    'ru 5',
    [40.67, 56.33, 56, 32, 57],
    360,
    [
      (4, 77.22),
      (61.22, 92.4),
      (133.62, 92.05),
      (205.67, 77.22),
      (262.89, 93.11),
    ],
  ),
  ('long 2', [118.67, 119.33], 318.67, [(4, 159.33), (155.33, 159.33)]),
  (
    'long 3',
    [130, 130, 130],
    360,
    [(4, 122.67), (118.67, 122.67), (233.33, 122.67)],
  ),
];

typedef _Field = (
  Object? Function(GlassTabBarMetrics m),
  GlassTabBarMetrics Function(GlassTabBarMetrics from),
);

void main() {
  for (final (name, naturals, width, buttons) in _device) {
    test('$name lays out as on the device', () {
      final layout = TabBarLayout.of(naturals, available: 360);
      expect(layout.width, closeTo(width, 0.02));
      for (final (i, (left, buttonWidth)) in buttons.indexed) {
        final button = layout.buttons[i];
        expect(button.width, closeTo(buttonWidth, 0.04), reason: 'width $i');
        expect(
          button.center - button.width / 2,
          closeTo(left, 0.04),
          reason: 'left $i',
        );
      }
    });
  }

  test('four tabs keep the bar across languages; their tabs adapt', () {
    final short = TabBarLayout.of(const [29, 35, 28, 36], available: 360);
    final long = TabBarLayout.of(const [120, 130, 140, 150], available: 360);
    expect(long.width, short.width);
    expect(long.buttons.last.center, lessThan(360));
  });

  test('a bar hosting an accessory fills its room with two tabs; one '
      'hosting a search tab only from three', () {
    double width(List<double> tabs, TabBarHost host) =>
        TabBarLayout.of(tabs, available: 290, host: host).width;
    expect(width(const [29, 35], TabBarHost.accessory), 290);
    expect(width(const [29, 35], TabBarHost.circle), 188);
    expect(width(const [29, 35, 30], TabBarHost.circle), 290);
  });

  test('a circle counts as a tab for the inset: four tabs beside it are '
      '76 point buttons at a 68.67 pitch in a 290 point platter', () {
    final layout = TabBarLayout.of(
      const [30, 32, 31, 29],
      available: 290,
      host: TabBarHost.circle,
    );
    expect(layout.width, 290);
    for (final (i, button) in layout.buttons.indexed) {
      expect(button.width, closeTo(76, 0.01), reason: 'width $i');
      if (i > 0) {
        expect(
          button.center - layout.buttons[i - 1].center,
          closeTo(68.67, 0.01),
          reason: 'pitch $i',
        );
      }
    }
  });

  test('tabs too long for the bar end up inside it', () {
    final layout = TabBarLayout.of(
      const [200, 200, 200, 200, 200],
      available: 360,
    );
    final last = layout.buttons.last;
    expect(last.center + last.width / 2, lessThanOrEqualTo(360 - 4 + 1e-6));
    expect(layout.buttons.first.center - layout.buttons.first.width / 2, 4);
  });

  group('wide', () {
    const wide = GlassTabBarMetrics.wide;

    test('a bar hosting nothing is as wide as its tabs, 4 points between '
        'their buttons (iPhone in landscape, iOS 27.2 simulator)', () {
      const buttons = [80.67, 73, 86.33, 86, 73.67];
      final layout = TabBarLayout.of(
        [for (final button in buttons) button - 12],
        available: 674,
        metrics: wide,
      );
      expect(layout.width, closeTo(423.67, 0.01));
      var left = 4.0;
      for (final (i, width) in buttons.indexed) {
        final button = layout.buttons[i];
        expect(button.width, closeTo(width, 0.01), reason: 'width $i');
        expect(
          button.center - button.width / 2,
          closeTo(left, 0.01),
          reason: 'left $i',
        );
        left += width + 4;
      }
    });

    test('a bar hosting a circle shares 588 points among its tabs: four '
        'buttons 148 wide at a pitch of 144 (iOS 27.2 simulator rows)', () {
      final layout = TabBarLayout.of(
        const [62.67, 60.33, 65, 70],
        available: 874 - 2 * 62 - 2 * 38,
        host: TabBarHost.circle,
        metrics: wide,
      );
      expect(layout.width, 588);
      for (final (i, left) in const [4.0, 148, 292, 436].indexed) {
        final button = layout.buttons[i];
        expect(button.width, closeTo(148, 0.01), reason: 'width $i');
        expect(
          button.center - button.width / 2,
          closeTo(left, 0.01),
          reason: 'left $i',
        );
      }
    });

    test('a bar hosting an accessory is at most 640 wide', () {
      final layout = TabBarLayout.of(
        const [62.67, 60.33],
        available: 900,
        host: TabBarHost.accessory,
        metrics: wide,
      );
      expect(layout.width, 640);
    });

    test('tabs whose content does not fit share the room, inside it', () {
      final layout = TabBarLayout.of(
        const [300, 300, 300],
        available: 600,
        metrics: wide,
      );
      expect(layout.width, 600);
      final last = layout.buttons.last;
      expect(last.center + last.width / 2, lessThanOrEqualTo(596 + 1e-6));
      expect(layout.buttons.first.center - layout.buttons.first.width / 2, 4);
    });

    test('the buttons are 36 tall, the bar 44', () {
      expect(wide.height, 44);
      expect(wide.buttonHeight, 36);
      expect(GlassTabBarMetrics.compact.buttonHeight, 54);
    });
  });

  test('a bar lays out wide where the window is regular across, or short '
      'and the bar at least 568 wide', () {
    GlassTabBarMetrics of(
      GlassSizeClass horizontal,
      GlassSizeClass vertical,
      double width,
    ) => GlassTabBarMetrics.of(
      GlassEnvironment(
        horizontalSizeClass: horizontal,
        verticalSizeClass: vertical,
      ),
      width,
    );
    const compact = GlassSizeClass.compact;
    const regular = GlassSizeClass.regular;
    expect(of(compact, regular, 402), GlassTabBarMetrics.compact);
    expect(of(compact, regular, 669), GlassTabBarMetrics.compact);
    expect(of(compact, compact, 874), GlassTabBarMetrics.wide);
    expect(of(compact, compact, 567), GlassTabBarMetrics.compact);
    expect(of(regular, compact, 956), GlassTabBarMetrics.wide);
    expect(of(regular, regular, 834), GlassTabBarMetrics.wide);
  });

  test("tab bar metrics copy, lerp and compare every field by name, and the "
      "tab's own numbers default to what iOS 27.2 draws", () {
    const a = GlassTabBarMetrics.compact;
    const b = GlassTabBarMetrics(
      height: 70,
      bottomInset: 30,
      sideInset: 25,
      titlesBeside: true,
      glyphSize: 28,
      glyphCenter: 28,
      slotInset: 20,
      crowdedSlotInset: 12,
      gap: 24,
      fillAdjustment: 6,
      sizesToContent: true,
      hostedMaximum: 600,
      unboundWidth: 400,
      circleSize: 70,
      minimizedSize: 56,
      minimizedInset: 9,
      inlineAccessoryHeight: 56,
      searchFieldHeight: 52,
      searchFieldShare: 0.8,
      titleBottom: 59,
      badgeInset: 6,
      badgeDrop: 3,
      circleBadgeInset: 9,
      circleBadgeDrop: 4,
      besideGap: 10,
      besideBadgeOverlap: 7,
      accessoryPadding: EdgeInsetsDirectional.fromSTEB(20, 10, 12, 6),
    );
    final fields = <String, _Field>{
      'height': ((m) => m.height, (f) => a.copyWith(height: f.height)),
      'bottomInset': (
        (m) => m.bottomInset,
        (f) => a.copyWith(bottomInset: f.bottomInset),
      ),
      'sideInset': (
        (m) => m.sideInset,
        (f) => a.copyWith(sideInset: f.sideInset),
      ),
      'titlesBeside': (
        (m) => m.titlesBeside,
        (f) => a.copyWith(titlesBeside: f.titlesBeside),
      ),
      'glyphSize': (
        (m) => m.glyphSize,
        (f) => a.copyWith(glyphSize: f.glyphSize),
      ),
      'glyphCenter': (
        (m) => m.glyphCenter,
        (f) => a.copyWith(glyphCenter: f.glyphCenter),
      ),
      'slotInset': (
        (m) => m.slotInset,
        (f) => a.copyWith(slotInset: f.slotInset),
      ),
      'crowdedSlotInset': (
        (m) => m.crowdedSlotInset,
        (f) => a.copyWith(crowdedSlotInset: f.crowdedSlotInset),
      ),
      'gap': ((m) => m.gap, (f) => a.copyWith(gap: f.gap)),
      'fillAdjustment': (
        (m) => m.fillAdjustment,
        (f) => a.copyWith(fillAdjustment: f.fillAdjustment),
      ),
      'sizesToContent': (
        (m) => m.sizesToContent,
        (f) => a.copyWith(sizesToContent: f.sizesToContent),
      ),
      'hostedMaximum': (
        (m) => m.hostedMaximum,
        (f) => a.copyWith(hostedMaximum: f.hostedMaximum),
      ),
      'unboundWidth': (
        (m) => m.unboundWidth,
        (f) => a.copyWith(unboundWidth: f.unboundWidth),
      ),
      'circleSize': (
        (m) => m.circleSize,
        (f) => a.copyWith(circleSize: f.circleSize),
      ),
      'minimizedSize': (
        (m) => m.minimizedSize,
        (f) => a.copyWith(minimizedSize: f.minimizedSize),
      ),
      'minimizedInset': (
        (m) => m.minimizedInset,
        (f) => a.copyWith(minimizedInset: f.minimizedInset),
      ),
      'inlineAccessoryHeight': (
        (m) => m.inlineAccessoryHeight,
        (f) => a.copyWith(inlineAccessoryHeight: f.inlineAccessoryHeight),
      ),
      'searchFieldHeight': (
        (m) => m.searchFieldHeight,
        (f) => a.copyWith(searchFieldHeight: f.searchFieldHeight),
      ),
      'searchFieldShare': (
        (m) => m.searchFieldShare,
        (f) => a.copyWith(searchFieldShare: f.searchFieldShare),
      ),
      'titleBottom': (
        (m) => m.titleBottom,
        (f) => a.copyWith(titleBottom: f.titleBottom),
      ),
      'badgeInset': (
        (m) => m.badgeInset,
        (f) => a.copyWith(badgeInset: f.badgeInset),
      ),
      'badgeDrop': (
        (m) => m.badgeDrop,
        (f) => a.copyWith(badgeDrop: f.badgeDrop),
      ),
      'circleBadgeInset': (
        (m) => m.circleBadgeInset,
        (f) => a.copyWith(circleBadgeInset: f.circleBadgeInset),
      ),
      'circleBadgeDrop': (
        (m) => m.circleBadgeDrop,
        (f) => a.copyWith(circleBadgeDrop: f.circleBadgeDrop),
      ),
      'besideGap': (
        (m) => m.besideGap,
        (f) => a.copyWith(besideGap: f.besideGap),
      ),
      'besideBadgeOverlap': (
        (m) => m.besideBadgeOverlap,
        (f) => a.copyWith(besideBadgeOverlap: f.besideBadgeOverlap),
      ),
      'accessoryPadding': (
        (m) => m.accessoryPadding,
        (f) => a.copyWith(accessoryPadding: f.accessoryPadding),
      ),
    };
    expect(fields, hasLength(27));
    final quarter = GlassTabBarMetrics.lerp(a, b, 0.25)!;
    final threeQuarters = GlassTabBarMetrics.lerp(a, b, 0.75)!;
    for (final MapEntry(key: name, value: (get, copy)) in fields.entries) {
      expect(get(b), isNot(get(a)), reason: name);
      final one = copy(b);
      for (final MapEntry(key: other, value: (otherGet, _)) in fields.entries) {
        expect(
          otherGet(one),
          other == name ? get(b) : otherGet(a),
          reason: '$name copied, $other read',
        );
      }
      expect(one, isNot(a), reason: name);
      expect(one.hashCode, isNot(a.hashCode), reason: name);
      expect(copy(a), a, reason: name);
      expect(copy(a).hashCode, a.hashCode, reason: name);
      switch ((get(a), get(b))) {
        case (final double start, final double end):
          expect(
            get(quarter),
            moreOrLessEquals(start + (end - start) / 4),
            reason: name,
          );
        case (
          final EdgeInsetsDirectional start,
          final EdgeInsetsDirectional end,
        ):
          expect(
            get(quarter),
            EdgeInsetsDirectional.lerp(start, end, 0.25),
            reason: name,
          );
        case (final bool start, final bool end):
          expect(get(quarter), start, reason: name);
          expect(get(threeQuarters), end, reason: name);
        case (null, final double end):
          expect(get(quarter), isNull, reason: name);
          expect(get(threeQuarters), end, reason: name);
        default:
          fail('$name: no lerp rule for ${get(a).runtimeType}');
      }
    }
    for (final metrics in [a, GlassTabBarMetrics.wide]) {
      expect(metrics.titleBottom, 51);
      expect((metrics.badgeInset, metrics.badgeDrop), (5, 2));
      expect((metrics.circleBadgeInset, metrics.circleBadgeDrop), (7, 2));
      expect((metrics.besideGap, metrics.besideBadgeOverlap), (8, 6));
      expect(
        metrics.accessoryPadding,
        const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
      );
    }
  });
}
