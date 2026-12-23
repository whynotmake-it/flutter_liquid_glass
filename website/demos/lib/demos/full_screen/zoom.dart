import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoWall({super.key}) extends StatelessWidget {
  static const _photos = [
    (Photo.dunes, 'Dunes'),
    (Photo.coast, 'Coast'),
    (Photo.alpine, 'Alpine lake'),
    (Photo.aurora, 'Aurora'),
    (Photo.city, 'City'),
    (Photo.bloom, 'Bloom'),
  ];

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 2,
    padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.82,
    children: [
      for (final (photo, name) in _photos) PhotoTile(photo.image, name),
    ],
  );
}

class const PhotoTile(final ImageProvider photo, final String name, {super.key})
    extends StatefulWidget {
  @override
  State<PhotoTile> createState() => _PhotoTileState();
}

class _PhotoTileState() extends State<PhotoTile> {
  // #docregion look
  final _source = MotionSource();

  void _open() => showGlassFullScreen<void>(
    context: context,
    source: _source,
    semanticLabel: widget.name,
    builder: (context) => PhotoPage(widget.photo),
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _open,
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(20),
      child: GlassZoomSource(
        source: _source,
        borderRadius: BorderRadius.circular(20),
        child: Image(
          image: widget.photo,
          semanticLabel: widget.name,
          fit: BoxFit.cover,
        ),
      ),
    ),
  );
  // #enddocregion look
}

class const PhotoPage(final ImageProvider photo, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      leading: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Favorite',
          onPressed: () {},
        ),
      ],
    ),
    child: Image(image: photo, fit: BoxFit.cover),
  );
}
// #enddocregion

const demo = Demo(child: PhotoWall(), frame: DemoFrame.phone);
