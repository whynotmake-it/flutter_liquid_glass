import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_bar/_keyboard.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlacesApp({super.key}) extends StatefulWidget {
  @override
  State<PlacesApp> createState() => _PlacesAppState();
}

class _PlacesAppState() extends State<PlacesApp> {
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
        placeholder: 'Places and countries',
      ),
    ),
    searchBuilder: (context) => ListenableBuilder(
      listenable: _search,
      builder: (context, _) => PlaceList(
        query: _search.text,
        navigationBar: const GlassNavigationBar(),
      ),
    ),
    // #enddocregion look
    tabs: [
      GlassTab(
        id: 'places',
        icon: const Icon(CupertinoIcons.map),
        selectedIcon: const Icon(CupertinoIcons.map_fill),
        label: const Text('Places'),
        builder: (context) => const PlaceList(),
      ),
      GlassTab(
        id: 'saved',
        icon: const Icon(CupertinoIcons.heart),
        selectedIcon: const Icon(CupertinoIcons.heart_fill),
        label: const Text('Saved'),
        builder: (context) => const PlaceList(),
      ),
    ],
  );
}

class const PlaceList({
  final String query = '',
  final GlassNavigationBar? navigationBar,
  super.key,
}) extends StatelessWidget {
  static const _places = [
    (Photo.alpine, 'Lake Louise', 'Canada'),
    (Photo.city, 'Osaka', 'Japan'),
    (Photo.coast, 'Cala Morell', 'Spain'),
    (Photo.dunes, 'Erg Chebbi', 'Morocco'),
    (Photo.aurora, 'Abisko', 'Sweden'),
    (Photo.bloom, 'Lisse', 'Netherlands'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: navigationBar,
    child: GlassContentScroll(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final (photo, name, country) in _places)
            if ('$name $country'.toLowerCase().contains(query.toLowerCase()))
              PlaceCard(photo, name, country),
        ],
      ),
    ),
  );
}

class const PlaceCard(
  final Photo photo,
  final String name,
  final String country, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 240,
    padding: const EdgeInsets.all(20),
    alignment: Alignment.bottomLeft,
    decoration: BoxDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
    ),
    child: Text(
      '$name, $country',
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 24,
        fontWeight: FontWeight.w700,
        shadows: [Shadow(blurRadius: 24)],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: DemoKeyboard(child: PlacesApp()),
  frame: DemoFrame.phone,
);
