import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const PhotoTools({super.key}) extends StatefulWidget {
  @override
  State<PhotoTools> createState() => _PhotoToolsState();
}

class _PhotoToolsState() extends State<PhotoTools> {
  var _shown = true;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _shown = !_shown),
    child: Center(
      // #docregion look
      child: TweenAnimationBuilder(
        tween: Tween(end: _shown ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 450),
        builder: (context, visibility, tools) =>
            LiquidGlassVisibility(visibility: visibility, child: tools!),
        child: const ToolRow(),
      ),
      // #enddocregion look
    ),
  );
}

class const ToolRow({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    settings: const LiquidGlassSettings.ios27Clear(),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 20,
      children: [
        for (final icon in [
          CupertinoIcons.heart_fill,
          CupertinoIcons.crop_rotate,
          CupertinoIcons.slider_horizontal_3,
          CupertinoIcons.trash,
        ])
          LiquidGlass(
            shape: const LiquidOval(),
            child: SizedBox.square(
              dimension: 96,
              child: Icon(icon, size: 36, color: const Color(0xFFFFFFFF)),
            ),
          ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: PhotoTools(),
  backdrop: Backdrop.city,
  height: 300,
  padding: EdgeInsets.zero,
  brightness: Brightness.dark,
  narrowest: 450,
);
