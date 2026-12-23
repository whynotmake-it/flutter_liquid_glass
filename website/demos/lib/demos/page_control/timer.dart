import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Stories({super.key}) extends StatefulWidget {
  @override
  State<Stories> createState() => _StoriesState();
}

class _StoriesState() extends State<Stories> {
  static const _photos = [Photo.city, Photo.aurora, Photo.dunes];

  // #docregion look
  final _timer = GlassPageControlTimer(
    duration: 1.5,
    resetsToInitialPageAfterEnd: true,
  );
  var _story = 0;

  @override
  void initState() {
    super.initState();
    _timer.resume();
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  Widget _control() => GlassPageControl(
    count: _photos.length,
    page: _story,
    timer: _timer,
    onChanged: (story) => setState(() => _story = story),
    semanticLabel: 'Stories',
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: Image(
          key: ValueKey(_story),
          image: _photos[_story].image,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
      Align(alignment: const Alignment(0, 0.8), child: _control()),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Stories(),
  frame: DemoFrame.bare,
  height: 360,
  zoom: 2.4,
);
