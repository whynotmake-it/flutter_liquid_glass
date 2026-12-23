import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecordButton({super.key}) extends StatefulWidget {
  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState() extends State<RecordButton> {
  var _recording = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassButton(
    onPressed: () => setState(() => _recording = !_recording),
    shape: const LiquidOval(),
    semanticLabel: _recording ? 'Stop recording' : 'Record',
    builder: (context, details) => GlassSurface.live(
      frame: details.body,
      states: details.statesListenable,
      glass: const Glass.clear(),
      child: SizedBox.square(
        dimension: 76,
        child: Center(child: details.label),
      ),
    ),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: _recording ? 28 : 58,
      height: _recording ? 28 : 58,
      decoration: BoxDecoration(
        color: const Color(0xFFFF3B30),
        borderRadius: BorderRadius.circular(_recording ? 7 : 29),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: RecordButton(),
  backdrop: Backdrop.dunes,
  height: 280,
  zoom: 2,
);
