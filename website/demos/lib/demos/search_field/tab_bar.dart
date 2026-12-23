import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/search_field/_places.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TravelApp({super.key}) extends StatefulWidget {
  @override
  State<TravelApp> createState() => _TravelAppState();
}

class _TravelAppState() extends State<TravelApp> {
  final _search = GlassSearchController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTabScaffold(
    search: GlassTabBarSearch(
      controller: _search,
      field: GlassSearchField(
        controller: _search,
        placeholder: 'Search places',
      ),
    ),
    searchBuilder: (context) => const PlaceResults(),
    tabs: [
      GlassTab(
        id: 'places',
        icon: const Icon(CupertinoIcons.compass),
        label: const Text('Places'),
        builder: (context) => const PlacesPage(),
      ),
      GlassTab(
        id: 'trips',
        icon: const Icon(CupertinoIcons.airplane),
        label: const Text('Trips'),
        builder: (context) => const PlacesPage(),
      ),
    ],
  );
  // #enddocregion look
}

class const PlaceResults({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final query = GlassSearchController.of(context).text;
    return GlassPageScaffold(
      navigationBar: const GlassNavigationBar(title: Text('Search')),
      child: GlassContentScroll(
        child: ListView(
          children: [
            for (final place in Place.values)
              if (place.matches(query)) PlaceCard(place),
          ],
        ),
      ),
    );
  }
}

class const PlacesPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    child: GlassContentScroll(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final place in Place.values) PlaceCard(place),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: TravelApp(), frame: DemoFrame.phone);
