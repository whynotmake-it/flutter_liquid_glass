import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LampMenu({super.key}) extends StatefulWidget {
  @override
  State<LampMenu> createState() => _LampMenuState();
}

class _LampMenuState() extends State<LampMenu> {
  final _light = ValueNotifier(0.3);

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      for (final (scene, icon, light) in const [
        ('Reading', CupertinoIcons.book, 0.9),
        ('Dinner', CupertinoIcons.flame, 0.3),
      ])
        GlassMenuItem(
          title: scene,
          icon: Icon(icon),
          keepsMenuOpen: true,
          onPressed: () => _light.value = light,
        ),
      // #docregion look
      GlassMenuWidget(
        id: #light,
        builder: (context) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ValueListenableBuilder(
            valueListenable: _light,
            builder: (context, light, _) => GlassSlider(
              value: light,
              semanticLabel: 'Brightness',
              onChanged: (light) => _light.value = light,
            ),
          ),
        ),
      ),
      // #enddocregion look
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Table lamp'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: LampMenu()),
  backdrop: Backdrop.dunes,
  height: 330,
  zoom: 1.6,
);
