import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const AddButton({super.key}) extends StatefulWidget {
  @override
  State<AddButton> createState() => _AddButtonState();
}

class _AddButtonState() extends State<AddButton> {
  static const _actions = [
    CupertinoIcons.camera_fill,
    CupertinoIcons.photo_fill,
    CupertinoIcons.mic_fill,
  ];

  var _open = false;

  @override
  // #docregion look
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: LiquidGlassBlendGroup(
      blend: 28,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (index, icon) in _actions.indexed)
            AnimatedSlide(
              offset: _open ? Offset((index - 1) * 1.35, -1.3) : Offset.zero,
              duration: Duration(milliseconds: 500 + index * 60),
              curve: Curves.easeInOutCubic,
              child: _Drop(icon, shown: _open),
            ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: AnimatedRotation(
              turns: _open ? 0.125 : 0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              child: const _Drop(CupertinoIcons.add, shown: true),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class const _Drop(final IconData icon, {required final bool shown})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlass(
    shape: const LiquidOval(),
    child: SizedBox.square(
      dimension: 72,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        child: Icon(
          icon,
          size: 28,
          color: CupertinoColors.label.resolveFrom(context),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Padding(padding: EdgeInsets.only(top: 90), child: AddButton()),
  backdrop: Backdrop.coast,
  height: 320,
);
