import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const UpNext({super.key}) extends StatefulWidget {
  @override
  State<UpNext> createState() => _UpNextState();
}

class _UpNextState() extends State<UpNext> {
  final _random = math.Random(11);
  final _songs = [
    (Photo.aurora, 'Northern Static', 'Ida Brenn'),
    (Photo.dunes, 'Long Shadow', 'Cass Moreau'),
    (Photo.coast, 'Salt Water Radio', 'The Tides'),
    (Photo.city, 'Neon Rain', 'Kobo'),
    (Photo.bloom, 'Ranunculus', 'June Alder'),
  ];

  // #docregion look
  void _shuffle() => withSpring(
    Spring.snappy,
    () => setState(() => _songs.shuffle(_random)),
  );

  void _playNext(int i) => withSpring(
    Spring.snappy,
    () => setState(() => _songs.insert(0, _songs.removeAt(i))),
  );

  Widget _list() => MotionLayout(
    layoutBuilder: (context, songs) => Column(spacing: 8, children: songs),
    children: [
      for (final (i, (cover, title, artist)) in _songs.indexed)
        GestureDetector(
          key: ValueKey(title),
          onTap: () => _playNext(i),
          child: _Song(cover, title, artist),
        ),
    ],
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 310,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        _list(),
        GlassButton(
          onPressed: _shuffle,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [Icon(CupertinoIcons.shuffle, size: 18), Text('Shuffle')],
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

class const _Song(final Photo cover, final String title, final String artist)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: resolved(GlassColors.secondarySystemGroupedBackground),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image(
              image: cover.image,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: resolved(GlassColors.label),
                  ),
                ),
                Text(
                  artist,
                  style: TextStyle(
                    fontSize: 13,
                    color: resolved(GlassColors.secondaryLabel),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Icon(
              CupertinoIcons.text_insert,
              size: 19,
              color: resolved(GlassColors.tertiaryLabel),
            ),
          ),
        ],
      ),
    );
  }
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: UpNext()),
  height: 600,
  zoom: 1.35,
);
