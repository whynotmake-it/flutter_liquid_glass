import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/rain_row.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const WateringRound({super.key}) extends StatefulWidget {
  @override
  State<WateringRound> createState() => _WateringRoundState();
}

class _WateringRoundState() extends State<WateringRound> {
  static const _water = GlassDynamicColor.withBrightness(
    color: Color(0x8C5BB8F5),
    darkColor: Color(0xA61B6FC0),
  );
  static const _plants = [
    (CupertinoIcons.tree, GlassColors.systemGreen, 'Boston fern', '200 ml'),
    (CupertinoIcons.circle_fill, GlassColors.systemTeal, 'Calathea', '150 ml'),
    (CupertinoIcons.sun_max_fill, GlassColors.systemOrange, 'Aloe', 'Skip'),
  ];

  final _watered = <String>{};

  @override
  Widget build(BuildContext context) {
    final water = GlassDynamicColor.resolve(_water, context);
    return GlassListSection(
      header: const Text('Thirsty today'),
      style: GlassListSection.styleFrom(
        builder: (context, details) => RainRow(details: details, water: water),
      ),
      children: [
        for (final (icon, color, name, amount) in _plants)
          GlassListRow(
            leading: SettingsIcon(icon: icon, color: color),
            title: Text(name),
            subtitle: Text(_watered.contains(name) ? 'Watered' : 'Hold it'),
            detail: Text(amount),
            onPressed: () => setState(() {
              if (!_watered.remove(name)) _watered.add(name);
            }),
          ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: WateringRound(),
  backdrop: Backdrop.color(Color(0xFFF2F2F7), dark: Color(0xFF0B0B0D)),
  height: 440,
  zoom: 1.7,
  padding: EdgeInsets.zero,
);
