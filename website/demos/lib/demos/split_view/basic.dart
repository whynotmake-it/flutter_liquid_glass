import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TravelGuide({super.key}) extends StatefulWidget {
  @override
  State<TravelGuide> createState() => _TravelGuideState();
}

class _TravelGuideState() extends State<TravelGuide> {
  static const _places = {
    'Erg Chebbi': Photo.dunes,
    'Big Sur': Photo.coast,
    'Dolomites': Photo.alpine,
    'Osaka': Photo.city,
    'Tromso': Photo.aurora,
  };

  final _columns = GlassSplitViewController();
  var _place = 'Erg Chebbi';

  void _open(String place) {
    setState(() => _place = place);
    _columns.show(GlassSplitViewColumn.secondary);
  }

  @override
  void dispose() {
    _columns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassSplitView(
    controller: _columns,
    primary: GlassPageScaffold(
      navigationBar: const GlassNavigationBar(largeTitle: Text('Places')),
      child: GlassContentScroll(
        child: ListView(
          children: [
            GlassListSection(
              children: [
                for (final place in _places.keys)
                  GlassListRow(
                    leading: const Icon(CupertinoIcons.map_pin_ellipse),
                    title: Text(place),
                    selected: place == _place,
                    onPressed: () => _open(place),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    secondary: PlacePage(_place, _places[_place]!),
  );
}

class const PlacePage(final String place, final Photo photo, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: Text(place),
        trailing: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.heart),
            semanticLabel: 'Save',
            onPressed: () {},
          ),
          GlassBarItem(
            icon: const Icon(CupertinoIcons.share),
            semanticLabel: 'Share',
            onPressed: () {},
          ),
        ],
      ),
      child: SizedBox.expand(
        child: Image(image: photo.image, fit: BoxFit.cover),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TravelGuide(),
  frame: DemoFrame.window,
  height: 600,
);
