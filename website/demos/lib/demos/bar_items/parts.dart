import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CompassPage({super.key}) extends StatefulWidget {
  @override
  State<CompassPage> createState() => _CompassPageState();
}

class _CompassPageState() extends State<CompassPage> {
  var _layer = 0;

  // #docregion look
  static const _picked = GlassDynamicColor.withBrightness(
    color: Color(0xFFC92A00),
    darkColor: Color(0xFFFFB340),
  );

  static Widget _dotted(BuildContext context, GlassBarItemDetails details) {
    final accent = GlassDynamicColor.resolve(_picked, context);
    final on = details.item.selected;
    final pressed = details.states.contains(WidgetState.pressed);
    return SizedBox(
      width: 46,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 4,
        children: [
          AnimatedSlide(
            offset: Offset(0, pressed ? 0.12 : 0),
            duration: const Duration(milliseconds: 140),
            child: IconTheme.merge(
              data: IconThemeData(
                size: 22,
                color: on ? accent : details.foregroundColor,
              ),
              child: details.item.icon!,
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: on ? 16 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    toolbar: GlassToolbar(
      itemBuilder: _dotted,
      items: [
        const GlassBarSpacer.flexible(),
        for (final (index, (icon, label)) in const [
          (CupertinoIcons.map, 'Paths'),
          (CupertinoIcons.drop, 'Water'),
          (CupertinoIcons.wind, 'Wind'),
          (CupertinoIcons.sun_max, 'Sun'),
        ].indexed)
          GlassBarButton(
            icon: Icon(icon),
            semanticLabel: label,
            selected: index == _layer,
            onPressed: () => setState(() => _layer = index),
          ),
        const GlassBarSpacer.flexible(),
      ],
    ),
    child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: CompassPage(), frame: DemoFrame.phone, height: 300);
