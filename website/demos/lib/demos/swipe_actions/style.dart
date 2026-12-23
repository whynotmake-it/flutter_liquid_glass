import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Shelf({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTheme(
    data: const GlassThemeData(
      styles: [
        GlassSwipeActionsStyle(
          swipedColor: Color(0xFFE9D3B4),
          backgroundColor: Color(0xFF7A4E2D),
          destructiveBackgroundColor: Color(0xFFB3361E),
          foregroundColor: Color(0xFFFFF3E0),
          textStyle: TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
    child: GlassListSection(
      children: [
        for (final book in ['The Overstory', 'Piranesi', 'Stoner'])
          GlassSwipeActions(
            trailing: [
              GlassSwipeAction(
                title: 'Remove',
                destructive: true,
                onPressed: () {},
              ),
              GlassSwipeAction(
                title: 'Lend',
                icon: const Icon(CupertinoIcons.person),
                onPressed: () {},
              ),
            ],
            child: RepaintBoundary(child: GlassListRow(title: Text(book))),
          ),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: Shelf()),
  height: 300,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
