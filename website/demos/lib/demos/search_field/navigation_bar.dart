import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/search_field/_places.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlacesPage({super.key}) extends StatefulWidget {
  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState() extends State<PlacesPage> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Places'),
      searchField: GlassSearchField(
        controller: _query,
        placeholder: 'Name, country or month',
      ),
    ),
    child: GlassContentScroll(
      child: ListenableBuilder(
        listenable: _query,
        builder: (context, _) => ListView(
          children: [
            for (final place in Place.values)
              if (place.matches(_query.text)) PlaceCard(place),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: PlacesPage(), frame: DemoFrame.phone);
