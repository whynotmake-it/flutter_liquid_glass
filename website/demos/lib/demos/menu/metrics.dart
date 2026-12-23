import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CompactMenu({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassMenuAnchor(
    style: const GlassMenuStyle(
      textStyle: TextStyle(fontSize: 15),
      metrics: GlassMenuMetrics(
        width: 190,
        rowHeight: 32,
        imageCenter: 32,
        titleStart: 52,
        titleEnd: 172,
        chevronCenter: 168,
      ),
    ),
    // #enddocregion look
    menuChildren: [
      for (final (title, icon) in const [
        ('Cut', CupertinoIcons.scissors),
        ('Copy', CupertinoIcons.doc_on_doc),
        ('Paste', CupertinoIcons.doc_on_clipboard),
        ('Select all', CupertinoIcons.selection_pin_in_out),
      ])
        GlassMenuItem(title: title, icon: Icon(icon), onPressed: () {}),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Edit'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: CompactMenu()),
  backdrop: Backdrop.bloom,
  height: 330,
  zoom: 1.6,
);
