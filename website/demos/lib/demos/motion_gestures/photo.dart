import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoCard({super.key}) extends StatefulWidget {
  @override
  State<PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState() extends State<PhotoCard> {
  final _heart = Presence(openAnimation: Spring.bouncy);
  final _caption = Presence(openAnimation: Spring.smooth);
  var _captioned = false;

  // #docregion gestures
  late final List<Interaction> _interactions = [
    TapInteraction(
      count: 2,
      onTap: (t) => _heart
        ..open(t)
        ..leave(t, delay: 0.9),
    ).exclusively(
      TapInteraction(
        onTap: (t) {
          _captioned = !_captioned;
          _caption.turn(t, shown: _captioned);
        },
      ),
    ),
  ];
  // #enddocregion gestures

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        width: 340,
        height: 230,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(image: Photo.alpine.image, fit: BoxFit.cover),
            Center(
              child: MotionTransition(
                scale: _heart.progressListenable,
                opacity: _heart.select((heart) => heart.opacity),
                child: const GlassSurface(
                  glass: Glass.clear(),
                  child: SizedBox.square(
                    dimension: 104,
                    child: Icon(
                      CupertinoIcons.heart_fill,
                      size: 56,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.86),
              child: MotionTransition(
                translateY: _caption.select((bar) => 24 - 24 * bar.progress),
                opacity: _caption.select((bar) => bar.opacity),
                child: const GlassSurface(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                    child: Text('Eibsee, 06:40'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: PhotoCard(), height: 360, zoom: 1.35);
