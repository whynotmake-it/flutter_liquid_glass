import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CameraPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.8),
    child: GlassButton(
      semanticLabel: 'Camera',
      onPressed: () => showGlassFullScreen<void>(
        context: context,
        transition: const Iris(),
        semanticLabel: 'Camera',
        builder: (context) => const Viewfinder(),
      ),
      child: const Icon(CupertinoIcons.camera),
    ),
  );
}

// #docregion look
class const Iris() extends GlassFullScreenTransition {
  @override
  MotionAnimation get animation => const Spring.response(0.55);

  @override
  Widget build(BuildContext context, FullScreenMotion motion, Widget page) =>
      ClipPath(
        clipper: _Hole(motion.select((motion) => motion.progress)),
        child: page,
      );
}

class const _Hole(final ValueListenable<double> open)
    extends CustomClipper<Path> {
  this : super(reclip: open);

  @override
  Path getClip(Size size) => Path()
    ..addOval(
      Rect.fromCircle(
        center: Alignment.bottomCenter.alongSize(size) - const Offset(0, 80),
        radius: size.longestSide * 1.1 * open.value.clamp(0, 1),
      ),
    );

  @override
  bool shouldReclip(_Hole oldClipper) => open != oldClipper.open;
}
// #enddocregion look

class const Viewfinder({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(image: Photo.alpine.image, fit: BoxFit.cover),
      Align(
        alignment: const Alignment(0, 0.8),
        child: GlassButton(
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
          child: const Icon(CupertinoIcons.xmark),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: CameraPage(),
  frame: DemoFrame.phone,
  height: 620,
);
