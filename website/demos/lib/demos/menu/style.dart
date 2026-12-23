import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TeaMenu({super.key}) extends StatelessWidget {
  // #docregion look
  static const _plum = GlassDynamicColor.withBrightness(
    color: Color(0xFF4A1D8C),
    darkColor: Color(0xFFEFE4FF),
  );
  static const _rose = GlassDynamicColor.withBrightness(
    color: Color(0xFFB4235A),
    darkColor: Color(0xFFFFC2D6),
  );

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    style: const GlassMenuStyle(
      textStyle: TextStyle(
        color: _plum,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      highlightColor: Color(0x598E5BD0),
      separatorColor: Color(0x998E5BD0),
      destructiveColor: _rose,
    ),
    // #enddocregion look
    menuChildren: [
      GlassMenuItem(
        title: 'Steep again',
        icon: const Icon(CupertinoIcons.arrow_counterclockwise),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Add a minute',
        icon: const Icon(CupertinoIcons.timer),
        onPressed: () {},
      ),
      const GlassMenuDivider(),
      GlassMenuItem(
        title: 'Pour it out',
        icon: const Icon(CupertinoIcons.drop),
        destructive: true,
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Oolong'),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: TeaMenu()),
  backdrop: Backdrop.coast,
  height: 370,
  zoom: 1.6,
);
