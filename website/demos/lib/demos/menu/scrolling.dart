import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CityMenu({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassMenuAnchor(
    style: const GlassMenuStyle(metrics: GlassMenuMetrics(maxHeight: 300)),
    menuChildren: [
      for (final (region, cities) in const [
        ('Europe', ['Lisbon', 'London', 'Madrid', 'Oslo', 'Paris', 'Rome']),
        ('Asia', ['Hanoi', 'Osaka', 'Seoul', 'Taipei', 'Tokyo']),
        ('Oceania', ['Auckland', 'Perth', 'Sydney']),
      ])
        GlassMenuSection(
          title: region,
          children: [
            for (final city in cities)
              GlassMenuItem(title: city, onPressed: () {}),
          ],
        ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Add a city'),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: CityMenu()),
  backdrop: Backdrop.aurora,
  height: 500,
  zoom: 1.4,
);
