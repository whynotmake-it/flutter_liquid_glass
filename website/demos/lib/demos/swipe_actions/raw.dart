import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Albums({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SwipeGroup(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        AlbumCard('Azores', Photo.coast),
        AlbumCard('First snow', Photo.alpine),
      ],
    ),
  );
}

// #docregion look
class const AlbumCard(
  final String title,
  final Photo photo, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSwipeActions(
    trailingFullSwipe: false,
    trailing: [
      GlassSwipeAction(
        title: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
      GlassSwipeAction(
        title: 'Favorite',
        icon: const Icon(CupertinoIcons.heart),
        onPressed: () {},
      ),
    ],
    actionBuilder: (context, details) => Center(
      child: GlassSurface.interactive(
        states: details.states,
        child: SizedBox.square(
          dimension: 60,
          child: Center(child: details.action.icon),
        ),
      ),
    ),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: 128,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(image: photo.image, fit: BoxFit.cover),
            Positioned(left: 20, bottom: 14, child: Text(title, style: _title)),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look

  static const _title = TextStyle(
    color: Color(0xFFFFFFFF),
    fontSize: 22,
    fontWeight: FontWeight.w600,
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 370, child: Albums()),
  backdrop: Backdrop.aurora,
  height: 400,
  zoom: 1.25,
);
