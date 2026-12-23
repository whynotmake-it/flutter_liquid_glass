import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Spacing({super.key}) extends StatefulWidget {
  @override
  State<Spacing> createState() => _SpacingState();
}

class _SpacingState() extends State<Spacing> {
  var _gap = 44.0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 24,
    children: [
      // #docregion look
      GlassContainer(
        spacing: 32,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: _gap,
          children: [
            for (final icon in const [
              CupertinoIcons.sun_max_fill,
              CupertinoIcons.moon_fill,
            ])
              GlassIsland(
                child: SizedBox.square(dimension: 72, child: Icon(icon)),
              ),
          ],
        ),
      ),
      // #enddocregion look
      SizedBox(
        width: 240,
        child: GlassSlider(
          value: _gap,
          max: 60,
          semanticLabel: 'Gap',
          onChanged: (gap) => setState(() => _gap = gap),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Spacing(),
  backdrop: Backdrop.alpine,
  height: 340,
  zoom: 1.9,
);
