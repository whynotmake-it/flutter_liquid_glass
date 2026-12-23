import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/scroll_edge/_pane.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TravelDiary(final GlassScrollEdgeEffect effect, {super.key})
    extends StatelessWidget {
  static const _days = [
    (Photo.coast, 'We left before the harbour woke up.'),
    (Photo.alpine, 'Snow in June, and one very calm goat.'),
    (Photo.city, 'Rain all night. We walked anyway.'),
    (Photo.dunes, 'The last shop had water and figs.'),
    (Photo.bloom, 'Someone had planted the whole hill.'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: Text(effect == GlassScrollEdgeEffect.hard ? 'Hard' : 'Soft'),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
      ],
    ),
    // #docregion look
    child: GlassContentScroll(
      edgeEffects: GlassScrollEdgeEffects(top: effect),
      child: ListView(
        children: [
          for (final (photo, line) in _days) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Text(line),
            ),
            Image(image: photo.image, height: 150, fit: BoxFit.cover),
          ],
        ],
      ),
    ),
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(
  child: Panes([
    TravelDiary(GlassScrollEdgeEffect.soft),
    TravelDiary(GlassScrollEdgeEffect.hard),
  ]),
  frame: DemoFrame.bare,
  height: 440,
);
