import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RollPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => LiquidGlassReportOverlay(
    alignment: const Alignment(0, 0.72),
    child: GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Roll 12'),
        trailing: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.ellipsis),
            semanticLabel: 'More',
            onPressed: () {},
          ),
        ],
      ),
      toolbar: GlassToolbar(
        items: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.share),
            semanticLabel: 'Share',
            onPressed: () {},
          ),
          const GlassBarSpacer.flexible(),
          GlassBarItem(
            icon: const Icon(CupertinoIcons.trash),
            semanticLabel: 'Delete',
            onPressed: () {},
          ),
        ],
      ),
      child: const GlassContentScroll(child: Frames()),
    ),
  );
  // #enddocregion look
}

class const Frames({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: MediaQuery.paddingOf(
      context,
    ).add(const EdgeInsets.symmetric(horizontal: 12)),
    itemCount: Photo.values.length * 2,
    separatorBuilder: (context, index) => const SizedBox(height: 12),
    itemBuilder: (context, index) => ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Image(
        image: Photo.values[index % Photo.values.length].image,
        height: 230,
        fit: BoxFit.cover,
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: RollPage(), frame: DemoFrame.phone);
