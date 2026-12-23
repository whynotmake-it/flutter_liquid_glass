import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Basket({super.key}) extends StatefulWidget {
  @override
  State<Basket> createState() => _BasketState();
}

class _BasketState() extends State<Basket> {
  var _items = 1;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      GlassButton.prominent(
        onPressed: () => setState(() => _items++),
        child: const Text('Add seeds'),
      ),
      // #docregion look
      Stack(
        clipBehavior: Clip.none,
        children: [
          GlassButton(
            onPressed: () => setState(() => _items = 0),
            semanticLabel: 'Basket, $_items items',
            child: const Icon(CupertinoIcons.bag_fill),
          ),
          PositionedDirectional(
            top: -6,
            end: -4,
            child: ExcludeSemantics(
              child: IgnorePointer(child: GlassBadge.count(_items)),
            ),
          ),
        ],
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Basket(),
  backdrop: Backdrop.bloom,
  height: 260,
  zoom: 2.4,
);
