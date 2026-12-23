import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Volume({super.key}) extends StatefulWidget {
  @override
  State<Volume> createState() => _VolumeState();
}

class _VolumeState() extends State<Volume> {
  var _volume = 0.35;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassSlider(
    value: _volume,
    onChanged: (volume) => setState(() => _volume = volume),
    minimumValueLabel: const Icon(CupertinoIcons.speaker_fill, size: 17),
    maximumValueLabel: const Icon(CupertinoIcons.speaker_3_fill, size: 17),
    semanticLabel: 'Volume',
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 290, child: Volume()),
  height: 300,
  zoom: 2.2,
);
