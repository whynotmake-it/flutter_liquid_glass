import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_keyboard/_keys.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlayPauseIntent() extends Intent {}

class const SkipIntent(final int songs) extends Intent {}

class const NowPlaying({super.key}) extends StatefulWidget {
  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState() extends State<NowPlaying> {
  static const _songs = ['Low Tide', 'Salt and Pine', 'Harbour Lights'];
  var _song = 0;
  var _playing = false;

  // #docregion commands
  @override
  Widget build(BuildContext context) => ScopeCommands(
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.space): PlayPauseIntent(),
      SingleActivator(LogicalKeyboardKey.keyJ): SkipIntent(-1),
      SingleActivator(LogicalKeyboardKey.keyL): SkipIntent(1),
    },
    actions: {
      PlayPauseIntent: CallbackAction<PlayPauseIntent>(
        onInvoke: (intent) => setState(() => _playing = !_playing),
      ),
      SkipIntent: CallbackAction<SkipIntent>(
        onInvoke: (intent) => _skip(intent.songs),
      ),
    },
    child: PlayerCard(song: _songs[_song], playing: _playing),
  );
  // #enddocregion commands

  void _skip(int songs) =>
      setState(() => _song = (_song + songs) % _songs.length);
}

class const PlayerCard({
  required final String song,
  required final bool playing,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    shape: const LiquidRoundedSuperellipse(radius: 26),
    child: SizedBox(
      width: 320,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 14,
          children: [
            ClipRSuperellipse(
              borderRadius: BorderRadius.circular(14),
              child: Image(
                image: Photo.coast.image,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    song,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(playing ? 'Playing' : 'Paused'),
                ],
              ),
            ),
            Icon(
              playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
              size: 28,
            ),
          ],
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: KeyCaps(
    keys: [
      (LogicalKeyboardKey.keyJ, 'J'),
      (LogicalKeyboardKey.space, 'Space'),
      (LogicalKeyboardKey.keyL, 'L'),
    ],
    child: NowPlaying(),
  ),
  backdrop: Backdrop.coast,
  height: 300,
  zoom: 1.45,
);
