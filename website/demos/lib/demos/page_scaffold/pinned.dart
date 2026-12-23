import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DiaryPage({super.key}) extends StatelessWidget {
  static const _months = {
    'March': [
      ('Sowed the tomatoes', 'Two trays, on the warm shelf.'),
      ('First ladybird', 'On the south window, at noon.'),
      ('Mended the vent', 'It opens at 24 degrees again.'),
    ],
    'April': [
      ('Potted on', 'Forty seedlings into nine centimeter pots.'),
      ('Frost at night', 'Minus two. Fleece over everything.'),
      ('The fig has leaves', 'Five of them, all at once.'),
      ('Slugs', 'Under the bench. Moved the lettuce up.'),
    ],
    'May': [
      ('Planted out', 'The courgettes go first, as always.'),
      ('Bees in the flowers', 'So the peppers will set fruit.'),
      ('Rain, all week', 'The barrel is full to the brim.'),
      ('Pricked out basil', 'Twelve pots, and the smell stays.'),
      ('First strawberry', 'Small, and gone in a second.'),
    ],
  };

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Diary')),
    child: GlassContentScroll(
      edgeEffects: const GlassScrollEdgeEffects(
        top: GlassScrollEdgeEffect.soft,
      ),
      child: CustomScrollView(
        slivers: [
          SliverSafeArea(
            sliver: SliverMainAxisGroup(
              slivers: [
                for (final MapEntry(key: month, value: entries)
                    in _months.entries)
                  GlassPinnedSection(
                    header: MonthHeader(month),
                    slivers: [
                      SliverList.list(
                        children: [
                          for (final (title, note) in entries)
                            GlassListRow(
                              title: Text(title),
                              subtitle: Text(note),
                            ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class const MonthHeader(final String month, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GlassDynamicColor.resolve(
      GlassColors.systemGroupedBackground,
      context,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Text(
        month,
        style: GlassTheme.textStyleOf(
          context,
          GlassTextRole.title3,
        ).copyWith(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: DiaryPage(), frame: DemoFrame.phone, height: 560);
