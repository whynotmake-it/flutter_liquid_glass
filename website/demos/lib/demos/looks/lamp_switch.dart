import 'package:apple_liquid_glass_example/looks/lamp_switch.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WindowLamps({super.key}) extends StatefulWidget {
  @override
  State<WindowLamps> createState() => _WindowLampsState();
}

class _WindowLampsState() extends State<WindowLamps> {
  static const _names = ['Desk', 'Shelf', 'Hall'];

  final _lit = <String>{};

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 56,
      children: [
        for (final name in _names)
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              // #docregion look
              LampSwitch(
                value: _lit.contains(name),
                semanticLabel: '$name lamp',
                diameter: 68,
                onChanged: (on) => setState(
                  () => on ? _lit.add(name) : _lit.remove(name),
                ),
              ),
              // #enddocregion look
              PhotoText(name, weight: FontWeight.w600),
            ],
          ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: WindowLamps(),
  backdrop: Backdrop.city,
  height: 340,
  zoom: 1.9,
  padding: EdgeInsets.all(8),
);
