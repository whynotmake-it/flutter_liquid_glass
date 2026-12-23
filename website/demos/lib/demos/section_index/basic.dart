import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/section_index/_contacts.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ContactsPage(final Map<String, List<String>> contacts, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Contacts')),
    // #docregion look
    child: GlassSectionIndex(
      titles: [...contacts.keys],
      child: GlassContentScroll(
        edgeEffects: const GlassScrollEdgeEffects(top: .soft),
        child: CustomScrollView(
          slivers: [
            SliverSafeArea(
              sliver: SliverMainAxisGroup(
                slivers: [
                  for (final MapEntry(key: letter, value: names)
                      in contacts.entries)
                    GlassSliverListSection(
                      layout: GlassListLayout.plain,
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
  child: ContactsPage(contacts),
  frame: DemoFrame.phone,
  height: 620,
);
