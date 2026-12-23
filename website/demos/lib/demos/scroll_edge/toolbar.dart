import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/scroll_edge/_pane.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Album(final GlassScrollEdgeEffect effect, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.trash),
          semanticLabel: 'Delete',
          onPressed: () {},
        ),
      ],
    ),
    // #docregion look
    child: GlassContentScroll(
      edgeEffects: GlassScrollEdgeEffects(bottom: effect),
      child: ListView(
        children: [
          for (final photo in Photo.values)
            Image(image: photo.image, height: 180, fit: BoxFit.cover),
        ],
      ),
    ),
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(
  child: Panes([
    Album(GlassScrollEdgeEffect.automatic),
    Album(GlassScrollEdgeEffect.soft),
    Album(GlassScrollEdgeEffect.hard),
  ]),
  frame: DemoFrame.bare,
  height: 340,
);
