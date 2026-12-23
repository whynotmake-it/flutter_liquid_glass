import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const AlbumPage({super.key}) extends StatefulWidget {
  @override
  State<AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState() extends State<AlbumPage> {
  var _selecting = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('June'),
      trailing: _selecting
          ? [
              GlassBarButton.prominent(
                label: const Text('Done'),
                onPressed: () => setState(() => _selecting = false),
              ),
            ]
          : [
              GlassBarButton(
                icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
                semanticLabel: 'Filter',
                onPressed: () {},
              ),
              GlassBarButton(
                label: const Text('Select'),
                onPressed: () => setState(() => _selecting = true),
              ),
            ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final photo in [Photo.bloom, Photo.coast, Photo.alpine])
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Image(image: photo.image, height: 320, fit: BoxFit.cover),
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: AlbumPage(), frame: DemoFrame.phone);
