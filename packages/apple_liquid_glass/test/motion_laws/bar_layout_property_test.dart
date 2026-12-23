// The bar's layout and overflow laws on random bars: what holds for every
// set of items, widths and priorities, beside the cases bar_layout_test
// reads from iOS.
import 'dart:math' as math;
import 'dart:ui' show TextDirection;

import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter_test/flutter_test.dart';

const _cases = 400;
const _inset = 16.0;

GlassBarCapsuleSpec _capsule(math.Random random, String side, int n) =>
    GlassBarCapsuleSpec([
      for (var i = 0; i < 1 + random.nextInt(3); i++)
        GlassBarButtonSpec(
          '$side$n.$i',
          18 + random.nextDouble() * 40,
          random.nextBool()
              ? GlassBarButtonKind.icon
              : GlassBarButtonKind.label,
        ),
    ]);

({
  List<GlassBarCapsuleSpec> leading,
  List<GlassBarCapsuleSpec> trailing,
  List<int> leadingPriorities,
  List<int> trailingPriorities,
})
_bar(math.Random random) {
  final leading = [
    for (var i = 0; i < random.nextInt(3); i++) _capsule(random, 'l', i),
  ];
  final trailing = [
    for (var i = 0; i < 1 + random.nextInt(5); i++) _capsule(random, 't', i),
  ];
  int priority() => const [-250, 0, 0, 250][random.nextInt(4)];
  return (
    leading: leading,
    trailing: trailing,
    leadingPriorities: [
      for (final c in leading)
        for (final _ in c.buttons) priority(),
    ],
    trailingPriorities: [
      for (final c in trailing)
        for (final _ in c.buttons) priority(),
    ],
  );
}

Set<Object> _overflowed(
  ({
    List<GlassBarCapsuleSpec> leading,
    List<GlassBarCapsuleSpec> trailing,
    List<int> leadingPriorities,
    List<int> trailingPriorities,
  })
  bar,
  double width, {
  GlassBarTitleKind titleKind = GlassBarTitleKind.text,
}) => overflowGlassNavigationBar(
  fixed: const [],
  leading: bar.leading,
  trailing: bar.trailing,
  leadingPriorities: bar.leadingPriorities,
  trailingPriorities: bar.trailingPriorities,
  more: const GlassBarButtonSpec('more', 22, GlassBarButtonKind.icon),
  width: width,
  leadingInset: _inset,
  trailingInset: _inset,
  metrics: GlassBarMetrics.navigation,
  title: glassBarTitleMinWidth,
  titleKind: titleKind,
).overflowed.toSet();

GlassBarCapsuleSpec _flexible(math.Random random, String id) =>
    GlassBarCapsuleSpec([
      GlassBarButtonSpec(
        id,
        random.nextDouble() * 160,
        const [
          GlassBarButtonKind.icon,
          GlassBarButtonKind.label,
          GlassBarButtonKind.custom,
        ][random.nextInt(3)],
      ),
    ], flexible: true);

void main() {
  test('the capsules a bar shows after its overflow never overlap, and are '
      'mirrored exactly in right to left', () {
    final random = math.Random(7);
    for (var n = 0; n < _cases; n++) {
      final bar = _bar(random);
      final width = 320 + random.nextDouble() * 700;
      final shown = overflowGlassNavigationBar(
        fixed: const [],
        leading: bar.leading,
        trailing: bar.trailing,
        leadingPriorities: bar.leadingPriorities,
        trailingPriorities: bar.trailingPriorities,
        more: const GlassBarButtonSpec('more', 22, GlassBarButtonKind.icon),
        width: width,
        leadingInset: _inset,
        trailingInset: _inset,
        metrics: GlassBarMetrics.navigation,
        title: glassBarTitleMinWidth,
      );
      List<GlassBarCapsuleLayout> lay({required TextDirection textDirection}) =>
          layoutGlassBar(
            leading: shown.leading,
            trailing: shown.trailing,
            width: width,
            top: 0,
            leadingInset: _inset,
            trailingInset: _inset,
            metrics: GlassBarMetrics.navigation,
            textDirection: textDirection,
          );
      final ltr = lay(textDirection: TextDirection.ltr);
      final rtl = lay(textDirection: TextDirection.rtl);
      final rects = [for (final c in ltr) c.rect]
        ..sort((a, b) => a.left.compareTo(b.left));
      for (var i = 0; i + 1 < rects.length; i++) {
        expect(rects[i].right, lessThanOrEqualTo(rects[i + 1].left + 1e-6));
      }
      for (final capsule in ltr) {
        final mirrored = rtl.firstWhere((c) => c.id == capsule.id);
        expect(
          mirrored.rect.left,
          closeTo(width - capsule.rect.right, 1e-6),
          reason: 'case $n',
        );
      }
    }
  });

  test('a narrower bar overflows at least what a wider one does, beside '
      'a title of any kind', () {
    for (final kind in GlassBarTitleKind.values) {
      final random = math.Random(11);
      for (var n = 0; n < _cases; n++) {
        final bar = _bar(random);
        var wider = _overflowed(bar, 1200, titleKind: kind);
        for (var width = 1180.0; width >= 300; width -= 40) {
          final narrower = _overflowed(bar, width, titleKind: kind);
          expect(
            narrower.containsAll(wider),
            isTrue,
            reason: '$kind case $n at $width: $wider then $narrower',
          );
          wider = narrower;
        }
      }
    }
  });

  test('flexible capsules fill the bar from inset to inset with every '
      'capsule 12 from the next where the runs fit, are never narrower '
      'than their buttons make them, and mirror exactly in right to left', () {
    final random = math.Random(17);
    const metrics = GlassBarMetrics.navigation;
    double natural(GlassBarCapsuleSpec spec) => layoutGlassBar(
      leading: [GlassBarCapsuleSpec(spec.buttons)],
      trailing: const [],
      width: 2000,
      top: 0,
      leadingInset: 0,
      trailingInset: 0,
      metrics: metrics,
    ).single.rect.width;
    var filled = 0;
    for (var n = 0; n < _cases; n++) {
      final bar = _bar(random);
      final flexibles = [
        for (var i = 0; i < 1 + random.nextInt(2); i++)
          _flexible(random, 'f$i'),
      ];
      final runs = [
        [...bar.leading],
        <GlassBarCapsuleSpec>[],
        [...bar.trailing],
      ];
      for (final capsule in flexibles) {
        final run = runs[random.nextInt(3)];
        run.insert(random.nextInt(run.length + 1), capsule);
      }
      final width = 200 + random.nextDouble() * 800;
      List<GlassBarCapsuleLayout> lay({required TextDirection textDirection}) =>
          layoutGlassBar(
            leading: runs[0],
            center: [runs[1]],
            trailing: runs[2],
            width: width,
            top: 0,
            leadingInset: _inset,
            trailingInset: _inset,
            metrics: metrics,
            textDirection: textDirection,
          );
      final ltr = lay(textDirection: TextDirection.ltr);
      final rects = [for (final c in ltr) c.rect]
        ..sort((a, b) => a.left.compareTo(b.left));
      GlassBarCapsuleLayout laidOf(GlassBarCapsuleSpec capsule) =>
          ltr.firstWhere(
            (c) => c.items.any((i) => i.id == capsule.buttons.single.id),
          );
      for (final capsule in flexibles) {
        final laid = laidOf(capsule);
        expect(
          laid.rect.width,
          greaterThanOrEqualTo(natural(capsule) - 1e-9),
          reason: 'case $n',
        );
        expect(
          laid.items.single.rect.width,
          closeTo(laid.rect.width - 2 * metrics.capsulePadding, 1e-9),
          reason: 'case $n',
        );
      }
      final grew = [
        for (final capsule in flexibles)
          laidOf(capsule).rect.width - natural(capsule),
      ];
      if (grew.first > 1e-9) {
        filled++;
        expect(grew.last, closeTo(grew.first, 1e-9), reason: 'case $n');
        expect(rects.first.left, closeTo(_inset, 1e-9), reason: 'case $n');
        expect(
          rects.last.right,
          closeTo(width - _inset, 1e-9),
          reason: 'case $n',
        );
        for (var i = 0; i + 1 < rects.length; i++) {
          expect(
            rects[i + 1].left - rects[i].right,
            closeTo(metrics.groupGap, 1e-9),
            reason: 'case $n',
          );
        }
      }
      final rtl = lay(textDirection: TextDirection.rtl);
      for (final capsule in ltr) {
        final mirrored = rtl.firstWhere((c) => c.id == capsule.id);
        expect(
          mirrored.rect.left,
          closeTo(width - capsule.rect.right, 1e-9),
          reason: 'case $n',
        );
        expect(mirrored.rect.width, closeTo(capsule.rect.width, 1e-9));
      }
    }
    expect(filled, greaterThan(_cases ~/ 4));
  });

  test('a trailing item of higher priority never overflows while one of '
      'lower priority stays', () {
    final random = math.Random(13);
    for (var n = 0; n < _cases; n++) {
      final bar = _bar(random);
      final width = 300 + random.nextDouble() * 400;
      final gone = _overflowed(bar, width);
      final ids = [
        for (final c in bar.trailing)
          for (final b in c.buttons) b.id,
      ];
      for (var i = 0; i < ids.length; i++) {
        for (var j = 0; j < ids.length; j++) {
          if (bar.trailingPriorities[i] > bar.trailingPriorities[j] &&
              gone.contains(ids[i])) {
            expect(gone.contains(ids[j]), isTrue, reason: 'case $n');
          }
        }
      }
    }
  });
}
