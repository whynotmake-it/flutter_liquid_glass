import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CampCard({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassContextMenu(
    menuChildren: [
      GlassMenuItem(
        title: 'Directions',
        icon: const Icon(CupertinoIcons.map),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Save for later',
        icon: const Icon(CupertinoIcons.bookmark),
        onPressed: () {},
      ),
    ],
    previewBuilder: (context) => const CampPhoto(
      caption: 'Lake camp\n1,840 m, water nearby',
    ),
    child: const CampPhoto(caption: 'Lake camp'),
  );
  // #enddocregion look
}

class const CampPhoto({required final String caption, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(22),
    child: SizedBox(
      width: 230,
      height: 130,
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: Photo.alpine.image,
            fit: BoxFit.cover,
          ),
        ),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              caption,
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 15,
                fontWeight: FontWeight.w600,
                shadows: [Shadow(blurRadius: 8)],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: CampCard()),
  height: 440,
  zoom: 1.5,
);
