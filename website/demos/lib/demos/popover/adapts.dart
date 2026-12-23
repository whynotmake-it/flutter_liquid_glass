import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ReaderPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0.86, -0.86),
    child: Builder(
      builder: (button) => GlassButton(
        semanticLabel: 'Bookmarks',
        onPressed: () => showGlassPopover<void>(
          context: button,
          anchor: GlassAnchor.context(button),
          builder: (context) => const Bookmarks(),
        ),
        child: const Icon(CupertinoIcons.bookmark),
      ),
    ),
  );
  // #enddocregion look
}

class const Bookmarks({super.key}) extends StatelessWidget {
  static const _pages = [
    ('The first winter', '12'),
    ('A map of the bay', '48'),
    ('Letters from Ines', '103'),
    ('The long tide', '167'),
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 14, 0),
          child: Row(
            children: [
              const Expanded(
                child: GlassDefaultTextStyle(
                  role: GlassTextRole.headline,
                  child: Text('Bookmarks'),
                ),
              ),
              GlassButton(
                semanticLabel: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                child: const Icon(CupertinoIcons.xmark),
              ),
            ],
          ),
        ),
        GlassListSection(
          children: [
            for (final (chapter, page) in _pages)
              GlassListRow(
                title: Text(chapter),
                detail: Text(page),
                onPressed: () => Navigator.of(context).pop(),
              ),
          ],
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: ReaderPage(),
  frame: DemoFrame.window,
  backdrop: Backdrop.bloom,
  height: 640,
);
