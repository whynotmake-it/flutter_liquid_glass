import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
// #docregion look
class const TripsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      PhotoList(),
      Positioned(left: 16, top: 16, child: RoundButton(CupertinoIcons.back)),
      Positioned(right: 16, top: 16, child: RoundButton(CupertinoIcons.search)),
      Positioned(left: 16, bottom: 16, child: RoundButton(CupertinoIcons.map)),
      Positioned(right: 16, bottom: 16, child: RoundButton(CupertinoIcons.add)),
    ],
  );
}

class const RoundButton(final IconData icon, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: LiquidGlass(
      shape: const LiquidOval(),
      child: SizedBox.square(
        dimension: 64,
        child: Icon(icon, size: 26, color: const Color(0xFFFFFFFF)),
      ),
    ),
  );
}
// #enddocregion look
// #enddocregion

class const PhotoList({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.zero,
    children: [
      for (final photo in [
        Photo.dunes,
        Photo.aurora,
        Photo.bloom,
        Photo.coast,
        Photo.city,
      ])
        SizedBox(
          height: 210,
          child: Image(image: photo.image, fit: BoxFit.cover),
        ),
    ],
  );
}

const demo = Demo(
  child: TripsPage(),
  frame: DemoFrame.bare,
  width: 440,
  height: 440,
  brightness: Brightness.dark,
);
