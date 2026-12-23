import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlantsPage({super.key}) extends StatefulWidget {
  @override
  State<PlantsPage> createState() => _PlantsPageState();
}

class _PlantsPageState() extends State<PlantsPage> {
  static const _plants = [
    ('Aloe', 'Every three weeks'),
    ('Basil', 'Every day'),
    ('Bird of paradise', 'Twice a week'),
    ('Calathea', 'Rain water only'),
    ('Fern', 'Every other day'),
    ('Fiddle-leaf fig', 'Once a week'),
    ('Jade', 'Once a month'),
    ('Monstera', 'Once a week'),
    ('Olive', 'When it is dry'),
    ('Pothos', 'It forgives you'),
    ('Rosemary', 'Twice a week'),
  ];

  // #docregion look
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Plants'),
      searchField: GlassSearchField(
        controller: _query,
        placeholder: 'Search plants',
      ),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'Add a plant',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListenableBuilder(
        listenable: _query,
        builder: (context, _) => ListView(
          children: [
            for (final (name, water) in _plants)
              if (name.toLowerCase().contains(_query.text.toLowerCase()))
                GlassListRow(title: Text(name), subtitle: Text(water)),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: PlantsPage(), frame: DemoFrame.phone, height: 600);
