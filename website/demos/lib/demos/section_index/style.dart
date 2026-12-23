import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/section_index/_contacts.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const GuestsPage(final Map<String, List<String>> guests, {super.key})
    extends StatelessWidget {
  static const _raspberry = Color(0xFFD6336C);

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Guests')),
    child: GlassSectionIndex(
      titles: [...guests.keys],
      // #docregion look
      style: GlassSectionIndexStyle(
        foregroundColor: _raspberry,
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => _raspberry.withValues(
            alpha: states.contains(WidgetState.pressed) ? 0.25 : 0.06,
          ),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
      // #enddocregion look
      child: GlassContentScroll(
        edgeEffects: const GlassScrollEdgeEffects(top: .soft),
        child: CustomScrollView(
          slivers: [
            SliverSafeArea(
              sliver: SliverMainAxisGroup(
                slivers: [
                  for (final MapEntry(key: letter, value: names)
                      in guests.entries)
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
  );
}
// #enddocregion

const demo = Demo(
  child: GuestsPage(contacts),
  frame: DemoFrame.phone,
  height: 480,
);
