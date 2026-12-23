import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Metronome({super.key}) extends StatefulWidget {
  @override
  State<Metronome> createState() => _MetronomeState();
}

class _MetronomeState() extends State<Metronome> {
  var _beats = 96;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      Text(
        '$_beats',
        style: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      // #docregion look
      GlassSegmentedControl<int>.momentary(
        segments: const [
          GlassSegment(value: -4, label: Text('Slower')),
          GlassSegment(value: 0, label: Text('Reset')),
          GlassSegment(value: 4, label: Text('Faster')),
        ],
        onChanged: (step) =>
            setState(() => _beats = step == 0 ? 96 : _beats + step),
        semanticLabel: 'Tempo',
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 260, child: Metronome()),
  height: 300,
  zoom: 2.2,
);
