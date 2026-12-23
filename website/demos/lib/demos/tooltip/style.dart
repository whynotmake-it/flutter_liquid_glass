import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tooltip/_mouse.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecordButton({super.key}) extends StatelessWidget {
  // #docregion look
  @override
  Widget build(BuildContext context) => GlassTooltip(
    message: 'Record a voice note',
    shortcut: const Text('Cmd R'),
    style: const GlassTooltipStyle(
      backgroundColor: Color(0xF21B2440),
      textStyle: TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      shortcutColor: Color(0xFFFFA7A0),
      waitDuration: Duration(milliseconds: 250),
      metrics: GlassTooltipMetrics(
        radius: 14,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        gap: 10,
      ),
    ),
    child: GlassButton(
      onPressed: () {},
      child: Icon(
        CupertinoIcons.mic,
        color: GlassColors.systemRed.resolveFrom(context),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: MouseArrow(child: RecordButton()),
  backdrop: Backdrop.alpine,
  height: 300,
  zoom: 2.2,
);
