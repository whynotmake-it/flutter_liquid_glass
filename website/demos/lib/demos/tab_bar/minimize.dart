import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_bar/_article.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Magazine({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    // #docregion look
    minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
    // #enddocregion look
    tabs: [
      GlassTab(
        id: 'stories',
        icon: const Icon(CupertinoIcons.doc_text),
        selectedIcon: const Icon(CupertinoIcons.doc_text_fill),
        label: const Text('Stories'),
        builder: (context) => const Stories(stories),
      ),
      GlassTab(
        id: 'issues',
        icon: const Icon(CupertinoIcons.square_stack),
        selectedIcon: const Icon(CupertinoIcons.square_stack_fill),
        label: const Text('Issues'),
        builder: (context) => const Stories(stories),
      ),
      GlassTab(
        id: 'saved',
        icon: const Icon(CupertinoIcons.bookmark),
        selectedIcon: const Icon(CupertinoIcons.bookmark_fill),
        label: const Text('Saved'),
        builder: (context) => const Stories(stories),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: Magazine(), frame: DemoFrame.phone);
