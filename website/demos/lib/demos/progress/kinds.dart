import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const MiniPlayer({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 22, 8),
      child: Row(
        spacing: 12,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image(
              image: Photo.aurora.image,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          ),
          // #docregion look
          const Expanded(
            child: GlassProgressView(
              value: 97,
              total: 231,
              kind: GlassProgressViewKind.bar,
              label: Text('Northern Line'),
              semanticLabel: 'Played',
            ),
          ),
          // #enddocregion look
          const Icon(CupertinoIcons.pause_fill, size: 24),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 340, child: MiniPlayer()),
  backdrop: Backdrop.aurora,
  height: 240,
  zoom: 1.8,
);
