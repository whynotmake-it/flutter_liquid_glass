import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Groceries({super.key}) extends StatefulWidget {
  @override
  State<Groceries> createState() => _GroceriesState();
}

class _GroceriesState() extends State<Groceries> {
  final _items = ['Lemons', 'Basil', 'Olive oil', 'Bread'];

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassListSection(
    ids: [..._items],
    children: [
      for (final item in _items)
        GlassSwipeActions(
          trailing: [
            GlassSwipeAction(
              title: 'Delete',
              destructive: true,
              onPressed: () => withSpring(
                Spring.smooth,
                () => setState(() => _items.remove(item)),
              ),
            ),
          ],
          child: RepaintBoundary(child: GlassListRow(title: Text(item))),
        ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(
    width: 390,
    height: 250,
    child: Align(alignment: Alignment.topCenter, child: Groceries()),
  ),
  height: 325,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
