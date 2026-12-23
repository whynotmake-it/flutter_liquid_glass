import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/search_field/_places.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlacesPage({super.key}) extends StatefulWidget {
  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState() extends State<PlacesPage> {
  final _search = GlassSearchController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Places')),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
          semanticLabel: 'Filter',
          onPressed: () {},
        ),
        GlassBarItem.search(
          controller: _search,
          field: GlassSearchField(controller: _search),
        ),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.camera),
          semanticLabel: 'Add a photo',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListenableBuilder(
        listenable: _search,
        builder: (context, _) => ListView(
          children: [
            for (final place in Place.values)
              if (place.matches(_search.text)) PlaceCard(place),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: PlacesPage(), frame: DemoFrame.phone);
