import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Download({super.key}) extends StatefulWidget {
  @override
  State<Download> createState() => _DownloadState();
}

class _DownloadState() extends State<Download> {
  static const _steps = [
    (CupertinoIcons.arrow_down_circle_fill, 'Download map'),
    (CupertinoIcons.pause_circle_fill, 'Downloading'),
    (CupertinoIcons.checkmark_circle_fill, 'Saved'),
  ];

  var _step = 0;

  // #docregion look
  Widget _label() => MotionContentTransition(
    child: Row(
      key: ValueKey(_step),
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [Icon(_steps[_step].$1, size: 22), Text(_steps[_step].$2)],
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => setState(() => _step = (_step + 1) % _steps.length),
    child: _label(),
  );
}
// #enddocregion

const demo = Demo(
  child: Download(),
  backdrop: Backdrop.alpine,
  height: 280,
  zoom: 2.3,
);
