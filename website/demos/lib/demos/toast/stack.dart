import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Delivery({super.key}) extends StatefulWidget {
  @override
  State<Delivery> createState() => _DeliveryState();
}

class _DeliveryState() extends State<Delivery> {
  static const _news = [
    (CupertinoIcons.flame, 'In the oven'),
    (CupertinoIcons.bag, 'Packed'),
    (CupertinoIcons.car, 'On its way'),
    (CupertinoIcons.bell, 'At your door'),
  ];
  var _next = 0;

  void _tell() {
    final (icon, title) = _news[_next++ % _news.length];
    showGlassToast(
      context: context,
      builder: (context, toast) =>
          GlassToast(icon: Icon(icon), title: Text(title)),
    );
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: GlassButton(onPressed: _tell, child: const Text('Next step')),
  );
}
// #enddocregion

const demo = Demo(
  child: Delivery(),
  backdrop: Backdrop.dunes,
  height: 420,
  zoom: 1.4,
);
