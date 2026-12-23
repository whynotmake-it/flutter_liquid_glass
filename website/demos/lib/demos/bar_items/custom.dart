import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlayerPage({super.key}) extends StatefulWidget {
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState() extends State<PlayerPage> {
  var _playing = false;

  // #docregion look
  static final _song = GlassBarItem.custom(
    key: const ValueKey('song'),
    menuRepresentation: const GlassMenuItem(title: 'Aurora, by Lys'),
    child: Padding(
      padding: const EdgeInsets.only(left: 7, right: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(10),
            child: Image(
              image: Photo.aurora.image,
              width: 36,
              height: 36,
              fit: BoxFit.cover,
            ),
          ),
          const Text('Aurora'),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    toolbar: GlassToolbar(
      items: [
        _song,
        const GlassBarSpacer.flexible(),
        GlassBarButton(
          key: const ValueKey('play'),
          icon: Icon(
            _playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
          ),
          semanticLabel: _playing ? 'Pause' : 'Play',
          onPressed: () => setState(() => _playing = !_playing),
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.forward_fill),
          semanticLabel: 'Next song',
          onPressed: () {},
        ),
      ],
    ),
    child: Image(image: Photo.dunes.image, fit: BoxFit.cover),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: PlayerPage(), frame: DemoFrame.phone, height: 300);
