import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_deck.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TapeDeck({super.key}) extends StatefulWidget {
  @override
  State<TapeDeck> createState() => _TapeDeckState();
}

class _TapeDeckState()
    extends State<TapeDeck>
    with SingleTickerProviderStateMixin {
  static const _transport = [
    (label: 'Rewind', icon: CupertinoIcons.backward_fill),
    (label: 'Play', icon: CupertinoIcons.play_fill),
    (label: 'Stop', icon: CupertinoIcons.stop_fill),
    (label: 'Record', icon: CupertinoIcons.circle_fill),
  ];
  static const _tracks = ['Kick', 'Bass', 'Keys', 'Room'];

  late final _reels = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  final _levels = [0.8, 0.55, 0.65, 0.3];
  final _steps = {0, 3, 4, 6};
  var _key = 1;
  var _tempo = 118;
  var _drive = 0.4;

  @override
  void dispose() {
    _reels.dispose();
    super.dispose();
  }

  void _press(int key) {
    setState(() => _key = key);
    key == 2 ? _reels.stop() : _reels.repeat();
  }

  @override
  Widget build(BuildContext context) => DeckCase(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      child: Column(
        spacing: 16,
        children: [
          const Expanded(child: SpeakerHoles()),
          SizedBox(height: 156, child: Reels(turned: _reels, left: 0.7)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LampDigits('$_tempo', height: 56, semanticLabel: 'Tempo $_tempo'),
              ThumbWheel(
                value: _tempo,
                first: 60,
                count: 120,
                semanticLabel: 'Tempo',
                onChanged: (tempo) => setState(() => _tempo = tempo),
              ),
              Knob(
                value: _drive,
                size: 92,
                semanticLabel: 'Drive',
                onChanged: (drive) => setState(() => _drive = drive),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final (i, track) in _tracks.indexed)
                Column(
                  spacing: 6,
                  children: [
                    RotatedBox(
                      quarterTurns: 3,
                      child: SizedBox(
                        width: 158,
                        child: Fader(
                          value: _levels[i],
                          semanticLabel: track,
                          onChanged: (level) =>
                              setState(() => _levels[i] = level),
                        ),
                      ),
                    ),
                    Text(track.toUpperCase(), style: Deck.print(11)),
                  ],
                ),
            ],
          ),
          Row(
            spacing: 7,
            children: [
              for (var step = 0; step < 8; step++)
                Expanded(
                  child: Pad(
                    on: _steps.contains(step),
                    semanticLabel: 'Step ${step + 1}',
                    onPressed: () => setState(
                      () => _steps.remove(step) || _steps.add(step),
                    ),
                  ),
                ),
            ],
          ),
          DeckKeys(
            keys: _transport,
            selected: _key,
            semanticLabel: 'Tape',
            onChanged: _press,
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TapeDeck(),
  frame: DemoFrame.phone,
  brightness: Brightness.light,
);
