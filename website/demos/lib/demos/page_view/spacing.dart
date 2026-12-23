import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoReader({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageView.builder(
    itemCount: Photo.values.length,
    itemBuilder: (context, index) => Image(
      image: Photo.values[index].image,
      fit: BoxFit.cover,
    ),
    pageSpacing: 20,
    semanticLabel: 'Photos',
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: ColoredBox(color: Color(0xFF000000), child: PhotoReader()),
  frame: DemoFrame.bare,
  height: 360,
);
