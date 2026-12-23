import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlantsPage({super.key}) extends StatelessWidget {
  static const _plants = {
    'Basil': 'Full sun, water every day',
    'Fern': 'Shade, water twice a week',
    'Mint': 'Half shade, water every day',
  };

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Plants')),
    child: ListView(
      children: [
        GlassListSection(
          children: [
            for (final MapEntry(key: name, value: care) in _plants.entries)
              GlassListRow(
                title: Text(name),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () => Navigator.push(
                  context,
                  GlassPageRoute<void>(
                    title: name,
                    builder: (context) => PlantPage(name, care),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class const PlantPage(final String name, final String care, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: Text(name),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Favorite',
          onPressed: () {},
        ),
      ],
    ),
    child: ListView(
      children: [
        GlassListSection(
          header: const Text('Care'),
          children: [GlassListRow(title: Text(care))],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: PlantsPage(), frame: DemoFrame.phone);
