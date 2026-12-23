import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NoteMenu({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      // #docregion look
      GlassMenuSection(
        elementSize: GlassMenuElementSize.medium,
        children: [
          for (final (title, icon) in const [
            ('Scan', CupertinoIcons.doc_text_viewfinder),
            ('Pin', CupertinoIcons.pin),
            ('Lock', CupertinoIcons.lock),
          ])
            GlassMenuItem(title: title, icon: Icon(icon), onPressed: () {}),
        ],
      ),
      GlassMenuSection(
        title: 'Recipe',
        children: [
          GlassMenuItem(
            title: 'Move to folder',
            subtitle: 'Soups and stews',
            icon: const Icon(CupertinoIcons.folder),
            onPressed: () {},
          ),
          const GlassMenuItem(
            title: 'Print',
            icon: Icon(CupertinoIcons.printer),
            enabled: false,
          ),
        ],
      ),
      // #enddocregion look
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      semanticLabel: 'Note',
      child: const Icon(CupertinoIcons.ellipsis),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: NoteMenu()),
  backdrop: Backdrop.dunes,
  height: 440,
  zoom: 1.6,
);
