// An app's chip row on the public island API: a glass pill marks the
// selected chip and moves when the selection changes. Two ways an app
// writes it: the pill's id under whichever chip is selected, or one pill
// that layout places. Friction ids (F1, F2, ...) are the ranked list in the
// bars-on-public-islands plan.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenario_support.dart';

const _chips = ['all', 'photos', 'videos', 'albums'];
const double _chipWidth = 80;
const double _height = 36;

/// The pill's id under the selected chip: the old one leaves and the new
/// one takes the id in the same build.
class const ChipRow({
  /// Whether the selected chip's label is the pill's content, rather than
  /// a sibling drawn over the pill.
  final bool labelInside = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<ChipRow> createState() => ChipRowState();
}

class ChipRowState() extends State<ChipRow> {
  String selected = _chips.first;

  void select(String chip) => setState(() => selected = chip);

  Widget _label(String chip) => SizedBox.expand(key: ValueKey('content-$chip'));

  @override
  Widget build(BuildContext context) => scenarioApp(
    GlassContainer(
      spacing: 12,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final chip in _chips)
            SizedBox(
              width: _chipWidth,
              height: _height,
              child: widget.labelInside
                  ? chip == selected
                        ? GlassIsland(
                            key: const ValueKey('pill'),
                            id: #pill,
                            child: _label(chip),
                          )
                        : _label(chip)
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        if (chip == selected)
                          const GlassIsland(
                            key: ValueKey('pill'),
                            id: #pill,
                            child: SizedBox.expand(),
                          ),
                        _label(chip),
                      ],
                    ),
            ),
        ],
      ),
    ),
  );
}

/// One pill that layout places under the selected chip, in a plain Stack or
/// in a MotionLayout, whose item the pill draws itself.
class const PlacedPill({
  /// Whether the pill sits in a MotionLayout.
  final bool slides = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<PlacedPill> createState() => PlacedPillState();
}

class PlacedPillState() extends State<PlacedPill> {
  int selected = 0;

  void select(int index) => setState(() => selected = index);

  @override
  Widget build(BuildContext context) {
    final pill = Positioned(
      key: const ValueKey('slot'),
      left: selected * _chipWidth,
      top: 0,
      width: _chipWidth,
      height: _height,
      child: const GlassIsland(
        key: ValueKey('pill'),
        id: #pill,
        child: SizedBox.expand(),
      ),
    );
    return scenarioApp(
      SizedBox(
        width: _chipWidth * _chips.length,
        height: _height,
        child: GlassContainer(
          spacing: 12,
          child: widget.slides
              ? MotionLayout(
                  layoutBuilder: (context, children) =>
                      Stack(children: children),
                  children: [pill],
                )
              : Stack(children: [pill]),
        ),
      ),
    );
  }
}

/// Where the pill's glass draws now: a flight or a move slides it in its
/// frame.
Rect _pill(WidgetTester tester) => islandOf(tester, 'pill')!.rect;

void main() {
  testWidgets('the pill id under another chip: the glass flies from the old '
      'chip to the new one on the default container animation, the labels '
      'stay in place (iOS cuts here: the same glass id in two views)', (
    tester,
  ) async {
    await tester.pumpWidget(const ChipRow());
    await tester.pump();
    final from = _pill(tester);
    tester.state<ChipRowState>(find.byType(ChipRow)).select('videos');
    await tester.pump();
    expect(_pill(tester).center.dx, moreOrLessEquals(from.center.dx));
    await tester.pumpMotionFrames(8);
    final mid = _pill(tester).center.dx;
    expect(mid, greaterThan(from.center.dx + 20));
    expect(mid, lessThan(2.5 * _chipWidth - 20));
    expect(
      contentOf(tester, 'videos').left,
      moreOrLessEquals(2 * _chipWidth),
    );
    await tester.pumpAndSettle();
    expect(_pill(tester).left, moreOrLessEquals(2 * _chipWidth));
    expect(tester.probeGlassContainer().shownByContainer, isEmpty);
  });

  testWidgets("a label that is the pill's content rides its flight, as "
      "GlassIsland says: the new chip's label crosses the row from the old "
      'chip while the old label is back in place at once; a label that must '
      'stay in place is drawn over the pill, as the first test does', (
    tester,
  ) async {
    await tester.pumpWidget(const ChipRow(labelInside: true));
    await tester.pump();
    tester.state<ChipRowState>(find.byType(ChipRow)).select('videos');
    await tester.pump();
    await tester.pumpMotionFrames(8);
    final label = contentOf(tester, 'videos').left;
    expect(label, greaterThan(20));
    expect(label, lessThan(2 * _chipWidth - 20));
    expect(contentOf(tester, 'all').left, 0);
  });

  testWidgets('one pill that layout places: under a bare setState it slides '
      "on the container's own animation, as islands that come and go do then "
      '(where SwiftUI cuts a change with no animation)', (tester) async {
    for (final slides in [false, true]) {
      MotionClock.debugReset();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(PlacedPill(slides: slides));
      await tester.pump();
      tester.state<PlacedPillState>(find.byType(PlacedPill)).select(2);
      await tester.pump();
      expect(_pill(tester).left, moreOrLessEquals(0), reason: '$slides');
      await tester.pumpMotionFrames(8);
      expect(_pill(tester).left, greaterThan(20), reason: '$slides');
      expect(_pill(tester).left, lessThan(2 * _chipWidth - 20));
      await tester.pumpAndSettle();
      expect(_pill(tester).left, moreOrLessEquals(2 * _chipWidth));
    }
  });

  testWidgets('one pill that layout places in a plain Stack, inside '
      "withSpring: it slides from where it stood on the change's spring, as "
      'SwiftUI layout does under a transaction', (
    tester,
  ) async {
    await tester.pumpWidget(const PlacedPill(slides: false));
    await tester.pump();
    withSpring(Spring.smooth, () {
      tester.state<PlacedPillState>(find.byType(PlacedPill)).select(2);
    });
    await tester.pump();
    expect(_pill(tester).left, moreOrLessEquals(0, epsilon: 0.5));
    await tester.pumpMotionFrames(8);
    final mid = _pill(tester).left;
    expect(mid, greaterThan(20));
    expect(mid, lessThan(2 * _chipWidth - 20));
    await tester.pumpAndSettle();
    expect(_pill(tester).left, moreOrLessEquals(2 * _chipWidth));
  });

  testWidgets('one pill that layout places, inside withSpring: the pill '
      'draws its MotionLayout item and slides, glass and all', (tester) async {
    await tester.pumpWidget(const PlacedPill());
    await tester.pump();
    withSpring(Spring.smooth, () {
      tester.state<PlacedPillState>(find.byType(PlacedPill)).select(2);
    });
    await tester.pump();
    expect(_pill(tester).left, moreOrLessEquals(0, epsilon: 0.5));
    await tester.pumpMotionFrames(8);
    expect(_pill(tester).left, greaterThan(20));
    expect(_pill(tester).left, lessThan(2 * _chipWidth - 20));
    await tester.pumpAndSettle();
    expect(_pill(tester).left, moreOrLessEquals(2 * _chipWidth));
  });

  testWidgets('native: a placed island moves on the change animation, as '
      'SwiftUI layout does inside withAnimation', (tester) async {
    await tester.pumpWidget(const PlacedPill(slides: false));
    await tester.pump();
    withSpring(Spring.smooth, () {
      tester.state<PlacedPillState>(find.byType(PlacedPill)).select(2);
    });
    await tester.pump();
    await tester.pumpMotionFrames(8);
    expect(_pill(tester).left, lessThan(2 * _chipWidth - 20));
  });
}
