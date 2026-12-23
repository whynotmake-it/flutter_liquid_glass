import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CoffeeMenu({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassListSection(
    style: GlassListSection.styleFrom(
      backgroundColor: const Color(0xFF3B2418),
      overlayColor: const Color(0xFF5A3A28),
      separatorColor: const Color(0x33F6E3C5),
      foregroundColor: const Color(0xFFF6E3C5),
      secondaryColor: const Color(0xFFC9A57E),
      iconColor: const Color(0xFFE8893A),
      titleTextStyle: const TextStyle(fontWeight: FontWeight.w600),
      minRowHeight: 64,
      separatorEndIndent: 0,
    ),
    children: [
      GlassListRow(
        leading: const Icon(CupertinoIcons.drop_fill),
        title: const Text('Espresso'),
        subtitle: const Text('Double, 36 g out'),
        detail: const Text('2.80'),
        onPressed: () {},
      ),
      GlassListRow(
        leading: const Icon(CupertinoIcons.flame_fill),
        title: const Text('Cortado'),
        subtitle: const Text('With oat milk'),
        detail: const Text('3.40'),
        onPressed: () {},
      ),
      GlassListRow(
        leading: const Icon(CupertinoIcons.snow),
        title: const Text('Cold brew'),
        subtitle: const Text('Steeped overnight'),
        detail: const Text('4.10'),
        onPressed: () {},
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: CoffeeMenu()),
  height: 390,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
