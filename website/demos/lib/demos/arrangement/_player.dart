import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

/// The picture side of a small player, with a glass bar of controls.
class const NowPlaying({super.key}) extends StatefulWidget {
  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState() extends State<NowPlaying> {
  var _playing = true;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(image: Photo.city.image, fit: BoxFit.cover),
      SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: GlassSurface(
              shape: const LiquidRoundedSuperellipse(radius: 34),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 26,
                  children: [
                    const Icon(CupertinoIcons.backward_fill, size: 24),
                    GestureDetector(
                      onTap: () => setState(() => _playing = !_playing),
                      child: Icon(
                        _playing
                            ? CupertinoIcons.pause_fill
                            : CupertinoIcons.play_fill,
                        size: 34,
                      ),
                    ),
                    const Icon(CupertinoIcons.forward_fill, size: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The list side of the player, with a navigator so its bar is its own.
class const UpNext({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateRoute: (settings) =>
        GlassPageRoute<void>(builder: (context) => const SongsPage()),
  );
}

class const SongsPage({super.key}) extends StatelessWidget {
  static const _songs = [
    ('Last Stop', '3:41'),
    ('Neon', '4:08'),
    ('Window Seat', '2:57'),
    ('Rain Delay', '5:12'),
    ('Route 9', '3:20'),
    ('Depot', '4:44'),
    ('First Train', '3:03'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: const Text('Up next'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.shuffle),
          semanticLabel: 'Shuffle',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final (song, length) in _songs)
                GlassListRow(
                  title: Text(song),
                  detail: Text(length),
                  onPressed: () {},
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
