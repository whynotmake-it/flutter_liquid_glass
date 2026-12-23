import 'package:apple_liquid_glass/src/motion_laws/bar_frames.dart';
import 'package:apple_liquid_glass/src/motion_laws/bar_layout.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

GlassBarCapsuleSpec _icons(List<String> ids, [double glyph = 22]) =>
    GlassBarCapsuleSpec([
      for (final id in ids)
        GlassBarButtonSpec(id, glyph, GlassBarButtonKind.icon),
    ]);

GlassBarCapsuleSpec _label(String id, double text) => GlassBarCapsuleSpec([
  GlassBarButtonSpec(id, text, GlassBarButtonKind.label),
]);

const _back = GlassBarCapsuleSpec([
  GlassBarButtonSpec('back', 0, GlassBarButtonKind.back),
]);

List<GlassBarCapsuleLayout> _nav({
  List<GlassBarCapsuleSpec> leading = const [],
  List<GlassBarCapsuleSpec> trailing = const [],
  TextDirection textDirection = TextDirection.ltr,
}) => layoutGlassBar(
  leading: leading,
  trailing: trailing,
  width: 402,
  top: 62,
  leadingInset: 16,
  trailingInset: 16,
  metrics: GlassBarMetrics.navigation,
  textDirection: textDirection,
);

void _expectCapsule(
  GlassBarCapsuleLayout capsule, {
  required double cx,
  required double w,
  double cy = 84,
  double h = 44,
}) {
  expect(capsule.rect.center.dx, closeTo(cx, 0.1));
  expect(capsule.rect.width, closeTo(w, 0.1));
  expect(capsule.rect.center.dy, closeTo(cy, 0.1));
  expect(capsule.rect.height, h);
}

void main() {
  test('the navigation bar lays its capsules out as the navseg pages read '
      'on the device', () {
    _expectCapsule(
      _nav(
        trailing: [
          _icons(['plus']),
        ],
      ).single,
      cx: 364,
      w: 44,
    );
    final page1 = _nav(
      leading: [_back],
      trailing: [
        _icons(['share']),
      ],
    );
    _expectCapsule(page1[0], cx: 38, w: 44);
    _expectCapsule(page1[1], cx: 364, w: 44);
    final page2 = _nav(
      leading: [_label('cancel', 54)],
      trailing: [
        _icons(['share2', 'heart'], 25.85),
      ],
    );
    _expectCapsule(page2[0], cx: 59, w: 86);
    _expectCapsule(page2[1], cx: 334.2, w: 103.7);
    final page4 = _nav(
      leading: [_back],
      trailing: [
        _icons(['heart4']),
        _label('done', 41.7),
      ],
    );
    _expectCapsule(page4[1], cx: 349.2, w: 73.7);
    _expectCapsule(page4[2], cx: 278.3, w: 44);
    expect(page4[1].id, (GlassBarSegment.trailing, 0));
    expect(page4[2].id, (GlassBarSegment.trailing, 1));
    expect(page4.every((c) => c.anonymous), isTrue);
  });

  test('items sit in their capsule, the back button fills its own', () {
    final page2 = _nav(
      trailing: [
        _icons(['share2', 'heart'], 25.85),
      ],
    );
    final items = page2.single.items;
    expect(items[0].rect.left, closeTo(page2.single.rect.left + 4, 1e-9));
    expect(items[1].rect.left - items[0].rect.right, closeTo(16, 1e-9));
    expect(items[0].rect.height, 36);
    final back = _nav(
      leading: [
        const GlassBarCapsuleSpec([
          GlassBarButtonSpec('back', 40, GlassBarButtonKind.back),
        ]),
      ],
    ).single;
    expect(back.rect.width, closeTo(12 + 16.33 + 6 + 40 + 17, 1e-9));
    expect(back.items.single.rect, back.rect);
  });

  test('the toolbar keeps 28 from the sides and centers the runs between '
      'flexible spaces', () {
    List<GlassBarCapsuleLayout> toolbar({
      List<GlassBarCapsuleSpec> leading = const [],
      List<GlassBarCapsuleSpec> trailing = const [],
      List<List<GlassBarCapsuleSpec>> center = const [],
    }) => layoutGlassBar(
      leading: leading,
      trailing: trailing,
      center: center,
      width: 402,
      top: 798,
      leadingInset: 28,
      trailingInset: 28,
      metrics: GlassBarMetrics.toolbar,
    );
    final ends = toolbar(
      leading: [
        _icons(['trash']),
      ],
      trailing: [
        _icons(['compose']),
      ],
    );
    _expectCapsule(ends[0], cx: 52, w: 48, cy: 822, h: 48);
    _expectCapsule(ends[1], cx: 350, w: 48, cy: 822, h: 48);
    final middle = toolbar(
      center: [
        [
          _icons(['play']),
        ],
      ],
    ).single;
    expect(middle.rect.center.dx, closeTo(201, 1e-9));
    expect(middle.segment, (GlassBarSegment.center, 0));
  });

  test('right to left mirrors the bar', () {
    final rtl = _nav(
      leading: [_back],
      trailing: [
        _icons(['share']),
      ],
      textDirection: TextDirection.rtl,
    );
    _expectCapsule(rtl[0], cx: 402 - 38, w: 44);
    _expectCapsule(rtl[1], cx: 402 - 364, w: 44);
  });

  test("an iPad's bar lays its capsules out as the iOS 27.2 simulator reads "
      'them on the 834 point iPad Pro 11 inch, 10 in from the sides', () {
    List<GlassBarCapsuleLayout> iPad({
      List<GlassBarCapsuleSpec> leading = const [],
      List<GlassBarCapsuleSpec> trailing = const [],
    }) => layoutGlassBar(
      leading: leading,
      trailing: trailing,
      width: 834,
      top: 32,
      leadingInset: 10,
      trailingInset: 10,
      metrics: GlassBarMetrics.navigation,
    );
    Rect rect(GlassBarCapsuleLayout capsule) => capsule.rect;
    Rect item(GlassBarCapsuleLayout capsule, int i) => capsule.items[i].rect;

    final one = iPad(
      trailing: [
        _icons(['share'], 24.5),
      ],
    ).single;
    expect(rect(one), const Rect.fromLTWH(780, 32, 44, 44));
    expect(item(one, 0), const Rect.fromLTWH(784, 36, 36, 36));
    // A glyph wider than the 22 point box widens its button by its width.
    final pair = iPad(
      trailing: [
        const GlassBarCapsuleSpec([
          GlassBarButtonSpec('plus', 23, GlassBarButtonKind.icon),
          GlassBarButtonSpec('share', 24.5, GlassBarButtonKind.icon),
        ]),
      ],
    ).single;
    expect(rect(pair).left, closeTo(724.5, 1e-9));
    expect(rect(pair).width, closeTo(99.5, 1e-9));
    expect(item(pair, 0).left, closeTo(728.5, 1e-9));
    expect(item(pair, 1).left, closeTo(781.5, 1e-9));
    final three = iPad(
      trailing: [
        const GlassBarCapsuleSpec([
          GlassBarButtonSpec('trash', 24, GlassBarButtonKind.icon),
          GlassBarButtonSpec('plus', 23, GlassBarButtonKind.icon),
          GlassBarButtonSpec('share', 24.5, GlassBarButtonKind.icon),
        ]),
      ],
    ).single;
    expect(rect(three).left, closeTo(670.5, 1e-9));
    expect(rect(three).width, closeTo(153.5, 1e-9));
    // Text items stand in capsules of their own, 12 apart.
    final texts = iPad(trailing: [_label('done', 41.5), _label('edit', 30.5)]);
    expect(rect(texts[0]), const Rect.fromLTWH(761.5, 32, 62.5, 44));
    expect(rect(texts[1]), const Rect.fromLTWH(676, 32, 73.5, 44));
    expect(rect(iPad(leading: [_back]).single).left, 10);
    expect(rect(iPad(leading: [_back]).single).width, 44);
    final titled = iPad(
      leading: [
        const GlassBarCapsuleSpec([
          GlassBarButtonSpec('back', 36.5, GlassBarButtonKind.back),
        ]),
      ],
    ).single;
    expect(rect(titled).left, 10);
    expect(
      rect(titled).width,
      closeTo(88, 0.2),
      reason: "the iPad's chevron is 16.5 wide, the iPhone's 16.33",
    );
  });

  test("iPhone Duo's taller bar lays its capsules out as the iOS 27.2 "
      'simulator reads them on the cover display, ending at its column', () {
    final duo = layoutGlassBar(
      leading: const [],
      trailing: [
        const GlassBarCapsuleSpec([
          GlassBarButtonSpec('select', 73, GlassBarButtonKind.label),
        ]),
        const GlassBarCapsuleSpec([
          GlassBarButtonSpec('edit', 30.33, GlassBarButtonKind.label),
        ]),
      ],
      width: 466,
      top: 24,
      leadingInset: 20,
      trailingInset: 84,
      metrics: GlassBarMetrics.tallNavigation,
    );
    expect(duo[0].rect.left, closeTo(319.67, 1e-9));
    expect(duo[0].rect.width, closeTo(62.33, 1e-9));
    expect(duo[0].rect.height, 48);
    expect(duo[0].items.single.rect.height, 40);
    expect(duo[0].items.single.rect.top, 28);
    expect(duo[1].rect.left, closeTo(202.67, 1e-9));
    expect(duo[1].rect.width, closeTo(105, 1e-9));
    final lone = layoutGlassBar(
      leading: [
        _icons(['sidebar']),
      ],
      trailing: const [],
      width: 951,
      top: 24,
      leadingInset: 20,
      trailingInset: 20,
      metrics: GlassBarMetrics.tallNavigation,
    ).single;
    expect(lone.rect, const Rect.fromLTWH(20, 24, 48, 48));
    expect(lone.items.single.rect, const Rect.fromLTWH(24, 28, 40, 40));
  });

  test("a lone icon's capsule stays round while its glyph fits its button, "
      'and a wider glyph widens the button unpadded', () {
    expect(
      _nav(
        trailing: [
          _icons(['share'], 30),
        ],
      ).single.rect.width,
      44,
    );
    final wide = _nav(
      trailing: [
        _icons(['wide'], 40),
      ],
    ).single;
    expect(wide.items.single.rect.width, 40);
    expect(wide.rect.width, 48);
  });

  test("a toolbar pads a lone icon's glyph as any other", () {
    final capsule = layoutGlassBar(
      leading: const [],
      trailing: [
        _icons(['share'], 30),
      ],
      width: 402,
      top: 0,
      leadingInset: 16,
      trailingInset: 16,
      metrics: GlassBarMetrics.toolbar,
    ).single;
    expect(capsule.items.single.rect.width, 30 + 2 * 8);
    expect(capsule.rect.width, 30 + 2 * 8 + 2 * 5);
  });

  test('a capsule is never narrower than tall', () {
    final narrow = _nav(
      trailing: [
        const GlassBarCapsuleSpec([
          GlassBarButtonSpec('dot', 10, GlassBarButtonKind.custom),
        ]),
      ],
    ).single;
    expect(narrow.rect.width, 44);
    expect(narrow.items.single.rect.center.dx, narrow.rect.center.dx);
  });

  group('a flexible capsule', () {
    GlassBarCapsuleSpec flexible(String id, double content) =>
        GlassBarCapsuleSpec([
          GlassBarButtonSpec(id, content, GlassBarButtonKind.custom),
        ], flexible: true);
    GlassBarCapsuleLayout of(List<GlassBarCapsuleLayout> out, String id) =>
        out.firstWhere((c) => c.items.any((i) => i.id == id));

    test("as a navigation bar's title item fills the room between the "
        'sides, 12 from each, its button the capsule less its padding, '
        'mirrored in right to left', () {
      List<GlassBarCapsuleLayout> bar({required TextDirection textDirection}) =>
          layoutGlassBar(
            leading: [_back],
            trailing: [
              _icons(['a', 'b']),
            ],
            center: [
              [flexible('title', 60)],
            ],
            width: 402,
            top: 62,
            leadingInset: 16,
            trailingInset: 16,
            metrics: GlassBarMetrics.navigation,
            textDirection: textDirection,
          );
      final ltr = bar(textDirection: TextDirection.ltr);
      final title = of(ltr, 'title');
      expect(title.segment, (GlassBarSegment.center, 0));
      expect(title.rect.left, closeTo(of(ltr, 'back').rect.right + 12, 1e-9));
      expect(title.rect.right, closeTo(of(ltr, 'a').rect.left - 12, 1e-9));
      expect(
        title.rect.width,
        closeTo(402 - 16 - 44 - 12 - 12 - 96 - 16, 1e-9),
      );
      expect(title.items.single.rect, title.rect.deflate(4));
      final mirrored = of(bar(textDirection: TextDirection.rtl), 'title');
      expect(mirrored.rect.left, closeTo(402 - title.rect.right, 1e-9));
      expect(mirrored.rect.width, closeTo(title.rect.width, 1e-9));
    });

    test("takes the room its run leaves beside fixed capsules, and keeps "
        "its button's width where there is none", () {
      List<GlassBarCapsuleLayout> toolbar(double width) => layoutGlassBar(
        leading: [
          _label('filter', 40),
          flexible('field', 120),
          _icons(['compose']),
        ],
        trailing: const [],
        width: width,
        top: 0,
        leadingInset: 28,
        trailingInset: 28,
        metrics: GlassBarMetrics.toolbar,
      );
      final wide = toolbar(402);
      final field = of(wide, 'field');
      expect(
        field.rect.left,
        closeTo(of(wide, 'filter').rect.right + 12, 1e-9),
      );
      expect(
        of(wide, 'compose').rect.left,
        closeTo(field.rect.right + 12, 1e-9),
      );
      expect(of(wide, 'compose').rect.right, closeTo(402 - 28, 1e-9));
      expect(field.rect.width, greaterThan(120 + 2 * 5));
      expect(
        field.items.single.rect.width,
        closeTo(field.rect.width - 10, 1e-9),
      );

      final narrow = of(toolbar(200), 'field');
      expect(narrow.rect.width, closeTo(120 + 2 * 5, 1e-9));
      expect(narrow.items.single.rect.width, closeTo(120, 1e-9));
    });

    test('two share the room left over equally, each on top of the width '
        'its button makes it, and the runs stand 12 apart', () {
      final out = layoutGlassBar(
        leading: const [],
        trailing: [
          _icons(['done']),
        ],
        center: [
          [flexible('narrow', 40)],
          [flexible('wide', 100)],
        ],
        width: 402,
        top: 0,
        leadingInset: 28,
        trailingInset: 28,
        metrics: GlassBarMetrics.toolbar,
      );
      final narrow = of(out, 'narrow').rect;
      final wide = of(out, 'wide').rect;
      final done = of(out, 'done').rect;
      const grown = (402 - 2 * 28 - 50 - 110 - 48 - 2 * 12) / 2;
      expect(narrow.left, closeTo(28, 1e-9));
      expect(narrow.width, closeTo(50 + grown, 1e-9));
      expect(wide.left, closeTo(narrow.right + 12, 1e-9));
      expect(wide.width, closeTo(110 + grown, 1e-9));
      expect(done.left, closeTo(wide.right + 12, 1e-9));
      expect(done.right, closeTo(402 - 28, 1e-9));
    });

    test('stays flexible through an overflow, and the overflow button '
        'stands beside it, never in it', () {
      final result = overflowGlassToolbar(
        leading: const [
          GlassBarCapsuleSpec([
            GlassBarButtonSpec('field', 22, GlassBarButtonKind.icon),
          ], flexible: true),
        ],
        center: const [],
        trailing: [_label('wide', 300)],
        priorities: const [
          [0],
          [0],
        ],
        more: const GlassBarButtonSpec('more', 22, GlassBarButtonKind.icon),
        width: 402,
        leadingInset: 28,
        trailingInset: 28,
        metrics: GlassBarMetrics.toolbar,
      );
      expect(result.overflowed, ['wide']);
      expect(result.leading, hasLength(2));
      expect(result.leading.first.flexible, isTrue);
      expect(result.leading.first.buttons.single.id, 'field');
      expect(result.leading.last.buttons.single.id, 'more');
      final out = layoutGlassBar(
        leading: result.leading,
        trailing: result.trailing,
        width: 402,
        top: 0,
        leadingInset: 28,
        trailingInset: 28,
        metrics: GlassBarMetrics.toolbar,
      );
      expect(of(out, 'field').rect.width, closeTo(402 - 56 - 12 - 48, 1e-9));
    });
  });

  group('overflow, as iOS 27.2 decides it (402 points, 16 insets)', () {
    // Icons as UIKit draws them: 6 make the 326 point capsule.
    const glyph = 25.67;
    const more = GlassBarButtonSpec('more', 24, GlassBarButtonKind.icon);
    List<String> ids(int n) => [for (var i = 0; i < n; i++) 'i$i'];

    int count(List<GlassBarCapsuleSpec> run) =>
        run.fold(0, (n, c) => n + c.buttons.length);

    GlassNavigationBarOverflow run(
      List<GlassBarCapsuleSpec> trailing, {
      List<GlassBarCapsuleSpec> fixed = const [],
      List<GlassBarCapsuleSpec> leading = const [],
      List<int>? priorities,
      List<int>? leadingPriorities,
      double width = 402,
      double title = 0,
      GlassBarTitleKind titleKind = GlassBarTitleKind.text,
      bool regularWidth = false,
    }) => overflowGlassNavigationBar(
      fixed: fixed,
      leading: leading,
      trailing: trailing,
      leadingPriorities: leadingPriorities ?? List.filled(count(leading), 0),
      trailingPriorities: priorities ?? List.filled(count(trailing), 0),
      more: more,
      width: width,
      leadingInset: 16,
      trailingInset: 16,
      metrics: GlassBarMetrics.navigation,
      title: title,
      titleKind: titleKind,
      regularWidth: regularWidth,
    );

    double width(List<GlassBarCapsuleSpec> trailing) =>
        _nav(trailing: trailing)
            .map((c) => c.rect)
            .reduce((a, b) => a.expandToInclude(b))
            .width;

    test('six icons fit; seven keep the five nearest the leading side and '
        'the overflow button, the trailing two go into its menu', () {
      expect(run([_icons(ids(6), glyph)]).overflowed, isEmpty);
      expect(
        width([_icons(ids(6), glyph)]),
        moreOrLessEquals(326, epsilon: 0.1),
      );
      final seven = run([_icons(ids(7), glyph)]);
      expect(seven.overflowed, ['i5', 'i6']);
      expect(seven.trailing.single.buttons.map((b) => b.id), [
        'i0',
        'i1',
        'i2',
        'i3',
        'i4',
        'more',
      ]);
      final shown = width(seven.trailing);
      expect(shown, inInclusiveRange(320, 325.33));
      expect(run([_icons(ids(10), glyph)]).overflowed, hasLength(5));
    });

    test('a high priority item stays and pushes the last kept one out; a '
        'low one goes first', () {
      final high = run(
        [_icons(ids(7), glyph)],
        priorities: [0, 0, 0, 0, 0, 0, 250],
      );
      expect(high.overflowed, ['i4', 'i5']);
      expect(high.trailing.single.buttons.last.id, 'more');
      final low = run(
        [_icons(ids(7), glyph)],
        priorities: [-250, 0, 0, 0, 0, 0, 0],
      );
      expect(low.overflowed, ['i6', 'i0']);
    });

    test('six text items keep four capsules and a round overflow button', () {
      final edits = [for (final id in ids(6)) _label(id, 30.33)];
      final result = run(edits);
      expect(result.overflowed, ['i4', 'i5']);
      expect(result.trailing, hasLength(5));
      final circle = _nav(
        trailing: result.trailing,
      ).firstWhere((c) => c.items.any((i) => i.id == 'more'));
      expect(circle.rect.width, 44);
    });

    test('three icons at the leading side leave two icons and the overflow '
        'button of six', () {
      final result = run(
        [_icons(ids(6), glyph)],
        leading: [
          _icons(['a', 'b', 'c'], 27.11),
        ],
      );
      expect(result.overflowed, ['i2', 'i3', 'i4', 'i5']);
      expect(result.leading.single.buttons, hasLength(3));
      expect(width(result.trailing), moreOrLessEquals(157.67, epsilon: 0.5));
    });

    test('the overflow button stands alone beside a button that has a '
        'capsule of its own', () {
      final result = overflowGlassNavigationBar(
        fixed: const [],
        leading: const [],
        trailing: [
          _icons(ids(6), glyph),
          const GlassBarCapsuleSpec([
            GlassBarButtonSpec('p', glyph, GlassBarButtonKind.icon),
          ]),
        ],
        leadingPriorities: const [],
        trailingPriorities: [0, 0, 0, 0, 0, 0, 250],
        more: more,
        width: 402,
        leadingInset: 16,
        trailingInset: 16,
        metrics: GlassBarMetrics.navigation,
        apart: const {'p'},
      );
      expect(result.overflowed, isNotEmpty);
      expect(
        result.trailing[result.trailing.length - 2].buttons.single.id,
        'p',
      );
      expect(result.trailing.last.buttons.single.id, 'more');
    });

    test('a single item never overflows', () {
      expect(run([_label('wide', 400)]).overflowed, isEmpty);
    });

    // The title sweep of the iOS 27.2 simulator: a back circle, "Title"
    // 34.85 points wide and four icons whose buttons make 214.33 points,
    // the two nearest the leading side 82.33 of them.
    group('a pushed page with a title and four icons', () {
      final icons = GlassBarCapsuleSpec([
        for (final (id, glyph) in [
          ('i0', 27.33),
          ('i1', 27.0),
          ('i2', 24.0),
          ('i3', 24.0),
        ])
          GlassBarButtonSpec(id, glyph, GlassBarButtonKind.icon),
      ]);
      ({
        List<GlassBarCapsuleSpec> trailing,
        List<Object> overflowed,
        double room,
      })
      sweep(double width, {double title = 34.85}) {
        final fit = run(
          [icons],
          fixed: [_back],
          width: width,
          title: title,
        );
        final layout = layoutGlassBar(
          leading: fit.leading,
          trailing: fit.trailing,
          width: width,
          top: 0,
          leadingInset: 16,
          trailingInset: 16,
          metrics: GlassBarMetrics.navigation,
        );
        return (
          trailing: fit.trailing,
          overflowed: fit.overflowed,
          room: layout[1].rect.left - 12 - layout[0].rect.right - 12,
        );
      }

      test('the title truncates in its room, then has none, and the '
          'trailing side overflows only once it is gone', () {
        expect(width([icons]), moreOrLessEquals(214.33, epsilon: 0.01));
        final at348 = sweep(348);
        expect(at348.overflowed, isEmpty);
        expect(at348.room, moreOrLessEquals(33.67, epsilon: 0.01));
        final at312 = sweep(312);
        expect(at312.overflowed, isEmpty);
        expect(at312.room, moreOrLessEquals(-2.33, epsilon: 0.01));
        final at300 = sweep(300);
        expect(at300.overflowed, ['i2', 'i3']);
        expect(width(at300.trailing), moreOrLessEquals(160.33, epsilon: 0.01));
      });

      test('a title wider than 75 points shows in a room of 75.67 and goes '
          'in 74.67; a narrower one truncates to nothing', () {
        final at390 = sweep(390, title: 120.05);
        expect(at390.overflowed, isEmpty);
        expect(at390.room, moreOrLessEquals(75.67, epsilon: 0.01));
        expect(glassBarTitleShows(120.05, at390.room), isTrue);
        final at389 = sweep(389, title: 120.05);
        expect(at389.overflowed, isEmpty);
        expect(at389.room, moreOrLessEquals(74.67, epsilon: 0.01));
        expect(glassBarTitleShows(120.05, at389.room), isFalse);
        expect(glassBarTitleShows(34.85, 33.67), isTrue);
        expect(glassBarTitleShows(34.85, 0.67), isTrue);
        expect(glassBarTitleShows(34.85, -2.33), isFalse);
        expect(glassBarTitleShows(41.72, 1), isTrue);
      });

      test('the trailing side overflows at the same width whether or not '
          'the bar knows the title', () {
        for (final width in [348.0, 312.0, 301.0, 300.0]) {
          expect(
            sweep(width, title: 0).overflowed,
            sweep(width).overflowed,
            reason: '$width',
          );
        }
      });
    });

    group('a title with a menu', () {
      // "Title" of the simulator with the menu's circle 6 points after it.
      const titled = 34.85 + 6 + 20;

      test('keeps its width while the trailing side overflows: three icons '
          'at the leading side leave one icon and the overflow button of '
          'six', () {
        final result = run(
          [_icons(ids(6), glyph)],
          leading: [
            _icons(['a', 'b', 'c'], 27.11),
          ],
          title: titled,
          titleKind: GlassBarTitleKind.menu,
        );
        expect(result.overflowed, ['i1', 'i2', 'i3', 'i4', 'i5']);
        expect(result.leading.single.buttons, hasLength(3));
        expect(result.title, titled);
      });

      test('with no room left brings the overflow button with it, even '
          'beside a lone trailing item, which then goes too', () {
        final result = run(
          [
            _icons(['t']),
          ],
          leading: [_icons(ids(6))],
          title: titled,
          titleKind: GlassBarTitleKind.menu,
        );
        expect(result.more, isTrue);
        expect(result.title, lessThanOrEqualTo(0));
        expect(result.leading.single.buttons, hasLength(6));
        expect(result.overflowed, ['t']);
        final plain = run(
          [
            _icons(['t']),
          ],
          leading: [_icons(ids(6))],
          title: titled,
        );
        expect(plain.more, isFalse);
      });

      test('wider than 75 points truncates to 75 before the trailing side '
          'overflows only in a regular width bar', () {
        final compact = run(
          [_icons(ids(6), glyph)],
          title: 120,
          titleKind: GlassBarTitleKind.menu,
        );
        expect(compact.more, isTrue);
        expect(compact.title, 120);
        final regular = run(
          [_icons(ids(6), glyph)],
          title: 120,
          titleKind: GlassBarTitleKind.menu,
          regularWidth: true,
        );
        expect(regular.more, isTrue);
        expect(regular.title, glassBarTitleMinWidth);
        expect(
          regular.overflowed.length,
          lessThan(compact.overflowed.length),
        );
      });
    });

    group('a title item', () {
      const title = 120.0;
      final lead = _icons(['a', 'b', 'c'], 27.11);
      final trail = _icons(ids(6), glyph);

      test('keeps its width until the trailing side is the overflow '
          'button alone and the leading items have gone, then narrows', () {
        var folded = false;
        var narrowed = false;
        for (var width = 900.0; width >= 150; width -= 1) {
          final result = run(
            [trail],
            fixed: [_back],
            leading: [lead],
            width: width,
            title: title,
            titleKind: GlassBarTitleKind.item,
          );
          if (result.more && result.title >= title) folded = true;
          if (result.title >= title) continue;
          narrowed = true;
          expect(result.leading.single.buttons.single.id, 'back');
          expect(result.trailing.single.buttons.single.id, 'more');
          expect(result.overflowed, hasLength(9), reason: '$width');
        }
        expect(folded, isTrue);
        expect(narrowed, isTrue);
        final plain = run(
          [trail],
          fixed: [_back],
          leading: [lead],
          width: 700,
          title: title,
        );
        expect(plain.title, lessThan(title));
        expect(plain.overflowed, isEmpty);
      });

      test('narrows beside a lone trailing button, which never overflows '
          'on its own', () {
        final result = run(
          [_label('edit', 60)],
          fixed: [_back],
          width: 220,
          title: glassBarTitleMinWidth,
          titleKind: GlassBarTitleKind.item,
        );
        expect(result.more, isFalse);
        expect(result.trailing.single.buttons.single.id, 'edit');
        expect(result.title, lessThan(glassBarTitleMinWidth));
      });
    });

    test("the leading items stay until the trailing side is the overflow "
        "button alone, then all go into its menu at once, before the "
        "trailing ones, and the back button stays", () {
      final lead = _icons(ids(6).map((id) => 'l$id').toList(), glyph);
      final trail = _icons(['t'], glyph);
      final fit = run([trail], fixed: [_back], leading: [lead]);
      expect(fit.leading.single.buttons.single.id, 'back');
      expect(fit.trailing.single.buttons.single.id, 'more');
      expect(fit.overflowed, [
        'li0',
        'li1',
        'li2',
        'li3',
        'li4',
        'li5',
        't',
      ]);
      final fewer = run(
        [trail],
        leading: [
          _icons(ids(5).map((id) => 'l$id').toList(), glyph),
        ],
      );
      expect(fewer.overflowed, isEmpty);
      expect(fewer.leading.single.buttons, hasLength(5));
      final byPriority = run(
        [trail],
        fixed: [_back],
        leading: [lead],
        leadingPriorities: [0, 0, 0, 0, 0, 250],
      );
      expect(byPriority.overflowed.take(2), ['li5', 'li0']);
    });
  });

  group('a toolbar that does not fit', () {
    const more = GlassBarButtonSpec('more', 22, GlassBarButtonKind.icon);
    GlassToolbarOverflow fit({
      required List<GlassBarCapsuleSpec> leading,
      List<List<GlassBarCapsuleSpec>> center = const [],
      List<GlassBarCapsuleSpec> trailing = const [],
      double width = 402,
    }) {
      int count(List<GlassBarCapsuleSpec> run) =>
          run.fold(0, (n, c) => n + c.buttons.length);
      return overflowGlassToolbar(
        leading: leading,
        center: center,
        trailing: trailing,
        priorities: [
          List.filled(count(leading), 0),
          for (final run in center) List.filled(count(run), 0),
          List.filled(count(trailing), 0),
        ],
        more: more,
        width: width,
        leadingInset: 28,
        trailingInset: 28,
        metrics: GlassBarMetrics.toolbar,
      );
    }

    test('keeps every button where they fit, with no More button', () {
      final result = fit(
        leading: [_label('a', 40)],
        trailing: [_label('b', 40)],
      );
      expect(result.more, isFalse);
      expect(result.overflowed, isEmpty);
    });

    test('folds its center first, then its trailing run, then its leading '
        'one, each from its end, and what stays fits', () {
      final result = fit(
        leading: [_label('l1', 60), _label('l2', 60)],
        center: [
          [_label('c1', 60), _label('c2', 60)],
        ],
        trailing: [_label('t1', 60), _label('t2', 60)],
        width: 600,
      );
      expect(result.more, isTrue);
      expect(result.overflowed.first, 'c1');
      expect(result.overflowed, containsAllInOrder(['c1', 'c2']));
      expect(result.leading.expand((c) => c.buttons).map((b) => b.id), [
        'l1',
        'l2',
      ]);
      final crowded = fit(
        leading: [_label('l1', 80), _label('l2', 80)],
        trailing: [_label('t1', 80), _label('t2', 80)],
      );
      expect(crowded.overflowed, containsAllInOrder(['t2']));
      expect(crowded.overflowed, isNot(contains('l1')));
    });

    test('a single run folds button by button from its end, More at its '
        'end', () {
      final result = fit(
        leading: [for (var i = 0; i < 6; i++) _label('i$i', 80)],
      );
      expect(result.more, isTrue);
      final kept = result.leading.expand((c) => c.buttons).map((b) => b.id);
      expect(kept.last, 'more');
      expect(kept.first, 'i0');
      expect(result.overflowed.last, 'i5');
      expect(result.overflowed, isNot(contains('i0')));
    });
  });

  test('a capsule a fixed space follows stands that much further from the '
      'one before it, in every run', () {
    const metrics = GlassBarMetrics.toolbar;
    List<GlassBarCapsuleLayout> lay(double space) => layoutGlassBar(
      leading: [
        _label('a', 40),
        GlassBarCapsuleSpec(const [
          GlassBarButtonSpec('b', 40, GlassBarButtonKind.label),
        ], spaceBefore: space),
      ],
      center: [
        [
          _label('c', 40),
          GlassBarCapsuleSpec(const [
            GlassBarButtonSpec('d', 40, GlassBarButtonKind.label),
          ], spaceBefore: space),
        ],
      ],
      trailing: [
        _label('e', 40),
        GlassBarCapsuleSpec(const [
          GlassBarButtonSpec('f', 40, GlassBarButtonKind.label),
        ], spaceBefore: space),
      ],
      width: 700,
      top: 0,
      leadingInset: 28,
      trailingInset: 28,
      metrics: metrics,
    );
    Rect rect(List<GlassBarCapsuleLayout> out, String id) =>
        out.firstWhere((c) => c.items.any((i) => i.id == id)).rect;
    final plain = lay(0);
    final spaced = lay(20);
    double gap(List<GlassBarCapsuleLayout> out, String a, String b) =>
        rect(out, b).left - rect(out, a).right;
    for (final (a, b) in [('a', 'b'), ('c', 'd'), ('e', 'f')]) {
      expect(gap(spaced, a, b), moreOrLessEquals(gap(plain, a, b) + 20));
    }
    expect(rect(spaced, 'a'), rect(plain, 'a'));
    expect(rect(spaced, 'f'), rect(plain, 'f'));
  });
}
