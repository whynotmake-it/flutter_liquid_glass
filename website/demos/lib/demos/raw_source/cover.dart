import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecordShelf({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      Cover(Photo.dunes, 'Slow Dunes'),
      Cover(Photo.aurora, 'North'),
      Cover(Photo.bloom, 'Petal Logic'),
    ],
  );
}

// #docregion look
class const Cover(final Photo photo, final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    semanticLabel: title,
    menuChildren: [
      GlassMenuItem(
        title: 'Play next',
        icon: const Icon(CupertinoIcons.text_insert),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Add to shelf',
        icon: const Icon(CupertinoIcons.add),
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GestureDetector(
      onTap: controller.open,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        child: Image(
          image: photo.image,
          width: 92,
          height: 92,
          fit: BoxFit.cover,
        ),
      ),
    ),
  );
}
// #enddocregion look
// #enddocregion

const demo = Demo(
  child: RecordShelf(),
  height: 320,
  zoom: 1.7,
  narrowest: 360,
);
