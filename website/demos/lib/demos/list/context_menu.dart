import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlacesPage({super.key}) extends StatefulWidget {
  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState() extends State<PlacesPage> {
  static const _places = {
    'Praia da Ursa': (Photo.coast, 'Beach, 48 min'),
    'Alto da Mua': (Photo.dunes, 'Viewpoint, 21 min'),
    'Rua Augusta': (Photo.city, 'Street, 6 min'),
    'Estufa Fria': (Photo.bloom, 'Garden, 15 min'),
    'Serra da Lousa': (Photo.alpine, 'Hike, 2 h 10 min'),
  };

  final _starred = <String>{};

  // #docregion look
  static final _style = GlassListSection.styleFrom(
    builder: (context, details) => DecoratedBox(
      decoration: ShapeDecoration(
        color: GlassDynamicColor.resolve(
          GlassColors.secondarySystemGroupedBackground,
          context,
        ),
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(26)),
        ),
      ),
      child: GlassListRowBody(details: details),
    ),
  );

  // #enddocregion look
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Places')),
    // #docregion look
    child: GlassListContextMenu<String>(
      menuBuilder: (context, places) => [
        GlassMenuItem(
          title: 'Directions',
          icon: const Icon(CupertinoIcons.arrow_turn_up_right),
          onPressed: () {},
        ),
        GlassMenuItem(
          title: _starred.containsAll(places) ? 'Remove star' : 'Star',
          icon: const Icon(CupertinoIcons.star),
          onPressed: () => setState(() => _star(places)),
        ),
      ],
      onPrimaryAction: (places) => debugPrint('open ${places.single}'),
      // #enddocregion look
      child: GlassContentScroll(
        child: ListView(
          children: [
            GlassListSection(
              style: _style,
              ids: _places.keys.toList(),
              children: [
                for (final MapEntry(key: name, value: (photo, note))
                    in _places.entries)
                  GlassListRow(
                    leading: Thumbnail(photo),
                    title: Text(name),
                    subtitle: Text(note),
                    detail: _starred.contains(name)
                        ? const Icon(CupertinoIcons.star_fill, size: 17)
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  void _star(Set<String> places) => _starred.containsAll(places)
      ? _starred.removeAll(places)
      : _starred.addAll(places);
}

class const Thumbnail(final Photo photo, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(12),
    child: Image(
      image: photo.image,
      width: 56,
      height: 56,
      fit: BoxFit.cover,
    ),
  );
}
// #enddocregion

const demo = Demo(child: PlacesPage(), frame: DemoFrame.phone, height: 640);
