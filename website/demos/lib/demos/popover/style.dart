import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FernTip({super.key}) extends StatelessWidget {
  // #docregion look
  void _show(BuildContext leaf) => showGlassPopover<void>(
    context: leaf,
    anchor: GlassAnchor.context(leaf),
    adaptation: GlassPopoverAdaptation.none,
    style: const GlassPopoverStyle(
      backgroundColor: Color(0x662FA866),
      textStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
    ),
    builder: (context) => const SizedBox(
      width: 240,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Text('This fern likes morning light and damp soil.'),
      ),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Builder(
    builder: (leaf) => GlassButton(
      semanticLabel: 'About the fern',
      onPressed: () => _show(leaf),
      child: const Icon(CupertinoIcons.info),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, 0.9), child: FernTip()),
  backdrop: Backdrop.bloom,
  height: 400,
  zoom: 1.6,
);
