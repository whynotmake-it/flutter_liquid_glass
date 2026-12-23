import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Viewpoint({super.key}) extends StatefulWidget {
  @override
  State<Viewpoint> createState() => _ViewpointState();
}

class _ViewpointState() extends State<Viewpoint> {
  var _view = Photo.dunes;

  // #docregion look
  Widget _picker() => GlassSegmentedControl<Photo>(
    segments: const [
      GlassSegment(
        value: Photo.dunes,
        label: Icon(CupertinoIcons.sun_max_fill, size: 17),
        semanticLabel: 'Desert',
      ),
      GlassSegment(
        value: Photo.coast,
        label: Icon(CupertinoIcons.drop_fill, size: 17),
        semanticLabel: 'Coast',
      ),
      GlassSegment(
        value: Photo.alpine,
        label: Icon(CupertinoIcons.snow, size: 17),
        semanticLabel: 'Mountains',
      ),
    ],
    groupValue: _view,
    onChanged: (view) => setState(() => _view = view),
    semanticLabel: 'Viewpoint',
    style: GlassSegmentedControl.styleFrom(
      backgroundColor: const Color(0x66000000),
      thumbColor: const Color(0x4DFFFFFF),
      foregroundColor: const Color(0xFFFFFFFF),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: Image(
          key: ValueKey(_view),
          image: _view.image,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
      Align(
        alignment: const Alignment(0, 0.72),
        child: SizedBox(
          width: 210,
          child: _picker(),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Viewpoint(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 2,
);
