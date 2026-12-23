import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Trail({super.key}) extends StatefulWidget {
  @override
  State<Trail> createState() => _TrailState();
}

class _TrailState() extends State<Trail> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  // #docregion look
  Widget _dots() => GlassPageControl(
    count: 3,
    page: _page,
    direction: AxisDirection.down,
    semanticLabel: 'Trail',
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
        scrollDirection: Axis.vertical,
        onPageChanged: (page) => setState(() => _page = page),
        children: [
          for (final photo in const [Photo.alpine, Photo.coast, Photo.dunes])
            Image(image: photo.image, fit: BoxFit.cover),
        ],
      ),
      Align(
        alignment: const AlignmentDirectional(0.94, 0),
        child: _dots(),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Trail(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 2.2,
);
