import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrackCard({super.key}) extends StatefulWidget {
  @override
  State<TrackCard> createState() => _TrackCardState();
}

class _TrackCardState() extends State<TrackCard> {
  var _playing = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSurface.interactive(
    shape: const LiquidRoundedSuperellipse(radius: 26),
    child: SizedBox(
      width: 280,
      height: 84,
      child: Row(
        children: [
          const SizedBox(width: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image(
              image: Photo.aurora.image,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(child: _Title()),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _playing = !_playing),
            child: Semantics(
              button: true,
              label: _playing ? 'Pause' : 'Play',
              child: SizedBox.square(
                dimension: 64,
                child: Icon(
                  _playing
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.play_fill,
                  size: 26,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class const _Title() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Polar Night',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      Text('Hollow Coast', style: TextStyle(fontSize: 14)),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TrackCard(),
  backdrop: Backdrop.coast,
  height: 300,
  zoom: 2,
);
