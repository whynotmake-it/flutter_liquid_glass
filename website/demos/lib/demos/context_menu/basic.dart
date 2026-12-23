import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Album({super.key}) extends StatefulWidget {
  @override
  State<Album> createState() => _AlbumState();
}

class _AlbumState() extends State<Album> {
  final _photos = [
    Photo.dunes,
    Photo.coast,
    Photo.alpine,
    Photo.aurora,
    Photo.bloom,
    Photo.city,
  ];
  final _favorites = <Photo>{};

  @override
  Widget build(BuildContext context) => GridView.extent(
    maxCrossAxisExtent: 170,
    childAspectRatio: 1.2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    children: [
      for (final photo in _photos)
        GlassContextMenu(
          key: ValueKey(photo),
          menuChildren: [
            GlassMenuItem(
              title: _favorites.contains(photo) ? 'Unfavorite' : 'Favorite',
              icon: const Icon(CupertinoIcons.heart),
              onPressed: () => setState(() {
                if (!_favorites.remove(photo)) _favorites.add(photo);
              }),
            ),
            GlassMenuItem(
              title: 'Share',
              icon: const Icon(CupertinoIcons.share),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Delete',
              icon: const Icon(CupertinoIcons.trash),
              destructive: true,
              onPressed: () => setState(() => _photos.remove(photo)),
            ),
          ],
          child: PhotoCard(photo, favorite: _favorites.contains(photo)),
        ),
    ],
  );
}

class const PhotoCard(
  final Photo photo, {
  required final bool favorite,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(20),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(
          image: photo.image,
          semanticLabel: photo.name,
          fit: BoxFit.cover,
        ),
        if (favorite)
          const Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.all(10),
              child: Icon(
                CupertinoIcons.heart_fill,
                size: 20,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: Album(), height: 510, zoom: 1.4);
