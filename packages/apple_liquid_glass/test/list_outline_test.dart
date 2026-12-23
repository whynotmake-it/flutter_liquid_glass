import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/list_host.dart';

class const _Outline() extends StatefulWidget {
  @override
  State<_Outline> createState() => _OutlineState();
}

class _OutlineState() extends State<_Outline> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) => GlassListSection(
    children: [
      GlassListRow(
        title: const Text('Plants'),
        accessories: [
          GlassListAccessory.outlineDisclosure(
            onPressed: () => setState(() => expanded = !expanded),
          ),
        ],
        expanded: expanded,
      ),
      if (expanded) ...[
        const GlassListRow(title: Text('Fern'), indentationLevel: 1),
        const GlassListRow(title: Text('Moss'), indentationLevel: 2),
      ],
    ],
  );
}

class const _Garden({
  final GlassListRowAnimation animation = GlassListRowAnimation.automatic,
  final bool discloses = true,
}) extends StatefulWidget {
  @override
  State<_Garden> createState() => _GardenState();
}

class _GardenState() extends State<_Garden> {
  static const plants = ['Fern', 'Moss', 'Ivy'];
  bool expanded = false;

  void toggle() => withSpring(
    const Spring.response(0.5),
    () => setState(() => expanded = !expanded),
  );

  @override
  Widget build(BuildContext context) => GlassListSection(
    ids: ['Plants', if (expanded) ...plants, 'Tools'],
    rowAnimation: widget.animation,
    outlineLevelOf: (id) => switch (id) {
      'Plants' => widget.discloses ? 0 : null,
      'Tools' => null,
      _ => 1,
    },
    children: [
      GlassListRow(
        key: const ValueKey('Plants'),
        title: const Text('Plants'),
        accessories: [
          if (widget.discloses)
            GlassListAccessory.outlineDisclosure(onPressed: toggle),
        ],
        expanded: expanded,
      ),
      if (expanded)
        for (final plant in plants)
          GlassListRow(key: ValueKey(plant), title: Text(plant)),
      const GlassListRow(key: ValueKey('Tools'), title: Text('Tools')),
    ],
  );
}

Rect _drawn(WidgetTester tester, String id) =>
    tester.getRect(find.byKey(ValueKey(id)));

// Where the row [id] shows on the screen while a mask hides the rest of it,
// or null where it shows whole.
Rect? _mask(WidgetTester tester, String id) {
  var child = tester.renderObject(find.byKey(ValueKey(id)));
  while (child.parent!.debugLayer is! MotionTransitionLayer) {
    child = child.parent!;
  }
  final clip = (child.parent!.debugLayer! as MotionTransitionLayer).clip;
  if (clip == null) return null;
  final box = child as RenderBox;
  return Rect.fromPoints(
    box.localToGlobal(clip.outerRect.topLeft),
    box.localToGlobal(clip.outerRect.bottomRight),
  );
}

void main() {
  testWidgets("an outline row's children come out from under it stacked by "
      'their height, shown only where they stand, as the rows below give way '
      'on the 0.25 s list spring; a collapse slides them back under (iOS '
      '27.2 simulator)', (tester) async {
    await tester.pumpWidget(listHost(const _Garden()));
    final garden = tester.state<_GardenState>(find.byType(_Garden));
    final parent = _drawn(tester, 'Plants');
    final tools = _drawn(tester, 'Tools').top;

    garden.toggle();
    await tester.pump();
    final fern = _drawn(tester, 'Fern');
    final ivy = _drawn(tester, 'Ivy');
    final mask = _mask(tester, 'Fern');
    expect(_drawn(tester, 'Tools').top, moreOrLessEquals(tools));
    final start = tester.binding.clock.now();
    await tester.pumpMotionFrames(6);
    final t = tester.binding.clock.now().difference(start).inMicroseconds / 1e6;
    final early = _drawn(tester, 'Tools').top;
    await tester.settleMotion();
    final height = _drawn(tester, 'Ivy').bottom - _drawn(tester, 'Fern').top;
    expect(height, moreOrLessEquals(3 * fern.height));
    expect(fern.top, moreOrLessEquals(parent.bottom - height));
    expect(ivy.bottom, moreOrLessEquals(parent.bottom));
    expect(mask, isNotNull);
    expect(mask!.top, moreOrLessEquals(parent.bottom));
    expect(mask.bottom, moreOrLessEquals(parent.bottom + height));
    const omega = 2 * math.pi / 0.25;
    expect(
      early,
      moreOrLessEquals(
        tools + height * (1 - (1 + omega * t) * math.exp(-omega * t)),
        epsilon: 2.5,
      ),
    );
    expect(_drawn(tester, 'Fern').top, moreOrLessEquals(parent.bottom));
    expect(_drawn(tester, 'Tools').top, moreOrLessEquals(tools + height));
    expect(_mask(tester, 'Fern'), isNull);

    garden.toggle();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    final leaving = _drawn(tester, 'Fern');
    expect(leaving.top, lessThan(parent.bottom - 1));
    expect(_mask(tester, 'Fern')!.top, moreOrLessEquals(parent.bottom));
    expect(
      _drawn(tester, 'Tools').top - leaving.top,
      moreOrLessEquals(height),
    );
    await tester.settleMotion();
    expect(find.text('Fern'), findsNothing);
    expect(_drawn(tester, 'Tools').top, moreOrLessEquals(tools));
  });

  testWidgets("a section's own row animation, and indented rows under a row "
      'that discloses none, move as a table moves its rows, unmasked', (
    tester,
  ) async {
    for (final garden in [
      const _Garden(animation: GlassListRowAnimation.fade),
      const _Garden(discloses: false),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(listHost(garden));
      final parent = _drawn(tester, 'Plants');
      tester.state<_GardenState>(find.byType(_Garden)).toggle();
      await tester.pump();
      expect(_mask(tester, 'Fern'), isNull);
      final fern = _drawn(tester, 'Fern');
      expect(fern.top, greaterThan(parent.bottom - 2 * fern.height));
      await tester.settleMotion();
    }
  });

  testWidgets('each outline level moves the text 10 points in from an '
      'indented inset of 16: 36, 42 and 52 on a card at 16 (iOS 27.2 '
      'simulator)', (tester) async {
    await tester.pumpWidget(
      listHost(
        const GlassListSection(
          children: [
            GlassListRow(title: Text('Zero')),
            GlassListRow(title: Text('One'), indentationLevel: 1),
            GlassListRow(title: Text('Two'), indentationLevel: 2),
          ],
        ),
      ),
    );
    final left = tester.getTopLeft(find.byType(GlassListSection)).dx;
    double at(String text) => tester.getTopLeft(find.text(text)).dx - left;
    expect(at('Zero'), moreOrLessEquals(36));
    expect(at('One'), moreOrLessEquals(42));
    expect(at('Two'), moreOrLessEquals(52));
  });

  testWidgets('an outline row shows its disclosure button 5 points from the '
      'card end, turns its chevron down on the 0.25 s list spring and reads '
      'as expand and collapse', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(listHost(const _Outline()));
    final card = tester.getRect(find.byType(GlassListRow).first);
    final button = find.bySemanticsLabel('Expand');
    expect(button, findsOneWidget);
    final box = tester.getRect(button);
    expect(box.width, moreOrLessEquals(44));
    expect(box.right, moreOrLessEquals(card.right - 5));
    expect(find.text('Fern'), findsNothing);

    await tester.tap(button);
    await tester.pump();
    expect(find.text('Fern'), findsOneWidget);
    expect(find.bySemanticsLabel('Collapse'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'a header row is 40.33 tall with its title 17 point semibold '
    'in the secondary color, 10 from its top and bottom (iOS 27.2 simulator)',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        listHost(
          const GlassListSection(
            children: [
              GlassListRow(title: Text('Plants'), header: true),
              GlassListRow(title: Text('Fern')),
            ],
          ),
        ),
      );
      final row = tester.getRect(find.byType(GlassListRow).first);
      expect(row.height, moreOrLessEquals(40.33, epsilon: 0.01));
      final title = tester.widget<RichText>(
        find.descendant(
          of: find.text('Plants'),
          matching: find.byType(RichText),
        ),
      );
      final style = title.text.style!;
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 17);
      // UIKit's 20.33 point label 10 from the top: its middle 20.17 down.
      expect(
        tester.getCenter(find.text('Plants')).dy - row.top,
        moreOrLessEquals(10 + 20.33 / 2, epsilon: 0.5),
      );
      expect(tester.getRect(find.byType(GlassListRow).last).height, 53);
    },
  );

  test('the chevron turns a quarter on the critically damped 0.25 s list '
      'spring, and back', () {
    final motion = OutlineDisclosureMotion(expanded: false);
    motion.expand(0, expanded: true);
    motion.advance(0.1);
    expect(motion.turn.valueAt(0.1), inExclusiveRange(0.3, 0.9));
    motion.advance(1);
    expect(motion.turn.valueAt(1), moreOrLessEquals(1, epsilon: 0.001));
    motion.expand(1, expanded: false);
    motion.advance(2);
    expect(motion.turn.valueAt(2), moreOrLessEquals(0, epsilon: 0.001));
  });
}
