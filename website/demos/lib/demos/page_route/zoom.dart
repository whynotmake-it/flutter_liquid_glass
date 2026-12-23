import 'dart:async';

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
  // #docregion look
  static const _corners = BorderRadius.all(Radius.circular(20));

  final _sources = {for (final photo in Photo.values) photo: MotionSource()};

  void _open(Photo photo) => unawaited(
    Navigator.of(context).push(
      GlassPageRoute<void>(
        source: _sources[photo],
        builder: (context) => PhotoPage(photo),
      ),
    ),
  );

  Widget _thumbnail(Photo photo) => GestureDetector(
    onTap: () => _open(photo),
    child: ClipRSuperellipse(
      borderRadius: _corners,
      child: GlassZoomSource(
        source: _sources[photo]!,
        borderRadius: _corners,
        child: Image(image: photo.image, fit: BoxFit.cover),
      ),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Album')),
    child: GlassContentScroll(
      child: Builder(
        builder: (context) => GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 0.82,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          padding: MediaQuery.paddingOf(
            context,
          ).add(const EdgeInsets.symmetric(horizontal: 16)),
          children: [for (final photo in _sources.keys) _thumbnail(photo)],
        ),
      ),
    ),
  );
}

class const PhotoPage(final Photo photo, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      trailing: [
        GlassBarItem(label: const Text('Edit'), onPressed: () {}),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Favorite',
          onPressed: () {},
        ),
      ],
    ),
    child: SizedBox.expand(
      child: Image(image: photo.image, fit: BoxFit.cover),
    ),
  );
}
// #enddocregion

const demo = Demo(child: AlbumPage(), frame: DemoFrame.phone);
