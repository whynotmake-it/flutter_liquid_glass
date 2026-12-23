import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CityMap({super.key}) extends StatefulWidget {
  @override
  State<CityMap> createState() => _CityMapState();
}

class _CityMapState() extends State<CityMap> {
  final _search = GlassSearchController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPlaces());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // #docregion look
  static const _bar = GlassSheetDetent.height(70);

  void _showPlaces() => unawaited(
    showGlassSheet<void>(
      context: context,
      detents: const [_bar, GlassSheetDetent.medium, GlassSheetDetent.large],
      largestUndimmedDetent: GlassSheetDetent.medium,
      isDismissible: false,
      semanticLabel: 'Places',
      builder: (context) => GlassPageScaffold(
        toolbar: GlassToolbar(
          items: [
            GlassBarItem.search(
              controller: _search,
              field: GlassSearchField(
                controller: _search,
                placeholder: 'Search the city',
              ),
            ),
          ],
        ),
        child: const Places(),
      ),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) =>
      Image(image: Photo.city.image, fit: BoxFit.cover);
}

class const Places({super.key}) extends StatelessWidget {
  static const _near = [
    (CupertinoIcons.book, 'City library', '300 m'),
    (CupertinoIcons.tram_fill, 'North station', '450 m'),
    (CupertinoIcons.music_note, 'Concert hall', '700 m'),
    (CupertinoIcons.tree, 'Botanic garden', '1.2 km'),
    (CupertinoIcons.sportscourt, 'Swimming hall', '1.6 km'),
    (CupertinoIcons.film, 'Old cinema', '1.9 km'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      const SizedBox(height: 16),
      GlassListSection(
        header: const Text('Near you'),
        children: [
          for (final (icon, place, distance) in _near)
            GlassListRow(
              leading: Icon(icon),
              title: Text(place),
              detail: Text(distance),
              onPressed: () {},
            ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: CityMap(), frame: DemoFrame.phone);
