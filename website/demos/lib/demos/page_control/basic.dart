import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Places({super.key}) extends StatefulWidget {
  @override
  State<Places> createState() => _PlacesState();
}

class _PlacesState() extends State<Places> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  // #docregion look
  Widget _dots() => GlassPageControl(
    count: Photo.values.length,
    page: _page,
    semanticLabel: 'Places',
    onChanged: (page) => _pages.animateToPage(
      page,
      duration: GlassPageScrollPhysics.turnFromCodeDuration,
      curve: GlassPageScrollPhysics.turnFromCodeCurve,
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      PageView(
        controller: _pages,
        onPageChanged: (page) => setState(() => _page = page),
        children: [
          for (final photo in Photo.values)
            Image(image: photo.image, fit: BoxFit.cover),
        ],
      ),
      Align(
        alignment: const Alignment(0, 0.84),
        child: _dots(),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Places(),
  frame: DemoFrame.bare,
  height: 420,
  zoom: 2.2,
);
