import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const StationSearch({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      GlassSearchField(placeholder: 'Search stations'),
      GlassSearchField(placeholder: 'Offline', enabled: false),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: StationSearch(),
  height: 320,
  zoom: 1.9,
);
