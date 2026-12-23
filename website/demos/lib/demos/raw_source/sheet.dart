import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NowPlaying({super.key}) extends StatefulWidget {
  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState() extends State<NowPlaying> {
  // #docregion look
  final _strip = MotionSource(debugLabel: 'Now playing');

  void _open() => showGlassSheet<void>(
    context: context,
    source: _strip,
    detents: const [GlassSheetDetent.medium],
    showDragHandle: true,
    semanticLabel: 'Now playing',
    builder: (context) => const _Track(),
  );

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.92),
    child: GlassZoomSource(
      source: _strip,
      child: GestureDetector(
        onTap: _open,
        child: const GlassSource(
          description: GlassSourceDescription(semanticLabel: 'Now playing'),
          child: GlassSurface(child: GlassSourceContent(child: _Strip())),
        ),
      ),
    ),
  );
  // #enddocregion look
}

class const _Strip() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 320,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
      child: Row(
        spacing: 12,
        children: [
          ClipOval(
            child: Image(
              image: Photo.aurora.image,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          ),
          const Expanded(
            child: GlassDefaultTextStyle(
              role: GlassTextRole.headline,
              child: Text('Green Hour'),
            ),
          ),
          const Icon(CupertinoIcons.pause_fill),
        ],
      ),
    ),
  );
}

class const _Track() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
    child: Column(
      spacing: 18,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          child: Image(
            image: Photo.aurora.image,
            width: 190,
            height: 190,
            fit: BoxFit.cover,
          ),
        ),
        const GlassDefaultTextStyle(
          role: GlassTextRole.title2,
          child: Text('Green Hour'),
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 34,
          children: [
            Icon(CupertinoIcons.backward_fill, size: 28),
            Icon(CupertinoIcons.pause_fill, size: 40),
            Icon(CupertinoIcons.forward_fill, size: 28),
          ],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: NowPlaying(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.alpine,
);
