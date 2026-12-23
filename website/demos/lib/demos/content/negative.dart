import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Developer({super.key}) extends StatefulWidget {
  @override
  State<Developer> createState() => _DeveloperState();
}

class _DeveloperState() extends State<Developer> {
  // #docregion look
  static const _negative = <double>[
    -1, 0, 0, 0, 255, //
    0, -1, 0, 0, 225, //
    0, 0, -1, 0, 195, //
    0, 0, 0, 1, 0, //
  ];
  var _developed = 0.42;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragUpdate: (drag) => setState(() {
        final moved = _developed + drag.delta.dx / box.maxWidth;
        _developed = moved.clamp(0.1, 0.9);
      }),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            left: box.maxWidth * _developed,
            child: const GlassBackdropFill(
              matrix: _negative,
              fallback: Color(0x99C46A2B),
            ),
          ),
          Positioned(
            left: box.maxWidth * _developed - _Handle.width / 2,
            top: 0,
            bottom: 0,
            child: const Center(child: _Handle()),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class const _Handle() extends StatelessWidget {
  static const width = 64.0;

  @override
  Widget build(BuildContext context) => const GlassSurface.interactive(
    glass: Glass.clear(),
    child: SizedBox(
      width: width,
      height: 44,
      child: Icon(
        CupertinoIcons.arrow_left_right,
        size: 20,
        color: Color(0xFFFFFFFF),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Developer(),
  backdrop: Backdrop.coast,
  height: 420,
  zoom: 1.6,
  padding: EdgeInsets.zero,
);
