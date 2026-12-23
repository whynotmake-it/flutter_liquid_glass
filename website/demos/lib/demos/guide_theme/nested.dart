import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TwoRooms({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      const RoomCard('Nursery', light: 0.4),
      GlassTheme(
        data: GlassThemeData(
          primaryColor: GlassColors.systemOrange,
          styles: [
            GlassSlider.styleFrom(inactiveTrackColor: const Color(0x33FF8D28)),
          ],
        ),
        child: const RoomCard('Sauna', light: 0.8),
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

class const RoomCard(
  final String name, {
  required final double light,
  super.key,
}) extends StatefulWidget {
  @override
  State<RoomCard> createState() => _RoomCardState();
}

class _RoomCardState() extends State<RoomCard> {
  late var _light = widget.light;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 200,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: GlassDynamicColor.resolve(
          GlassColors.secondarySystemGroupedBackground,
          context,
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Row(
              children: [
                Expanded(
                  child: GlassDefaultTextStyle(
                    role: GlassTextRole.headline,
                    child: Text(widget.name),
                  ),
                ),
                Icon(
                  CupertinoIcons.lightbulb_fill,
                  size: 20,
                  color: GlassTheme.tintOf(context),
                ),
              ],
            ),
            GlassSlider(
              value: _light,
              onChanged: (light) => setState(() => _light = light),
              semanticLabel: 'Light in ${widget.name}',
            ),
            GlassButton.prominent(
              onPressed: () {},
              child: const Text('Turn off'),
            ),
          ],
        ),
      ),
    ),
  );
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: TwoRooms()),
  height: 380,
  zoom: 1.5,
);
