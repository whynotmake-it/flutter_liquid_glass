import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Panorama({super.key}) extends StatefulWidget {
  @override
  State<Panorama> createState() => _PanoramaState();
}

class _PanoramaState() extends State<Panorama> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // The indicator finds the list's scroll position when it is built again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassScrollIndicator(
    controller: _scroll,
    axis: Axis.horizontal,
    shade: GlassScrollIndicatorShade.light,
    insets: const EdgeInsets.symmetric(horizontal: 12),
    child: ListView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      children: [
        for (final photo in Photo.values)
          Image(image: photo.image, width: 260, fit: BoxFit.cover),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Panorama(),
  frame: DemoFrame.bare,
  height: 300,
  zoom: 2,
);
