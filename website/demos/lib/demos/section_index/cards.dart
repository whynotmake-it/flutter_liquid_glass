import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/section_index/_contacts.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CrewPage(final Map<String, List<String>> crew, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Crew')),
    // #docregion look
    child: GlassSectionIndex(
      titles: [...crew.keys],
      layout: GlassListLayout.insetGrouped,
      child: GlassContentScroll(
        child: CustomScrollView(
          slivers: [
            SliverSafeArea(
              sliver: SliverMainAxisGroup(
                slivers: [
                  for (final MapEntry(key: letter, value: names)
                      in crew.entries)
                    GlassSliverListSection(
                      header: Text(letter),
                      itemCount: names.length,
                      itemBuilder: (context, i) =>
                          GlassListRow(title: Text(names[i])),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(
  child: CrewPage(contacts),
  frame: DemoFrame.phone,
  height: 480,
);
