import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoStack({super.key}) extends StatefulWidget {
  @override
  State<PhotoStack> createState() => _PhotoStackState();
}

class _PhotoStackState() extends State<PhotoStack> {
  final _cards = [
    for (final (depth, photo) in const [
      Photo.coast,
      Photo.bloom,
      Photo.dunes,
      Photo.aurora,
    ].indexed)
      _Card(photo, depth: depth),
  ];

  // #docregion look
  void _drag(DragInteractionDetails details) =>
      _cards.first.place.target = details.translation;

  void _release(DragInteractionDetails details) {
    final top = _cards.first;
    final lands = Projection.normal.landing(
      top.place.value.dx,
      details.velocity.dx,
    );
    top.place.velocity = details.velocity;
    withSpring(Spring.snappy, () {
      top.place.target = Offset.zero;
      if (lands.abs() < 160) return;
      setState(() => _cards.add(_cards.removeAt(0)));
      for (final (depth, card) in _cards.indexed) {
        card.depth.target = depth.toDouble();
      }
    });
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: [DragInteraction(onUpdate: _drag, onEnd: _release)],
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (final card in _cards.reversed)
          MotionTransition(
            key: ValueKey(card.photo),
            offset: card.offset,
            scale: card.scale,
            rotation: card.tilt,
            child: _Print(card.photo),
          ),
      ],
    ),
  );
}

class _Card(final Photo photo, {required int depth}) {
  this : depth = MotionValue(depth.toDouble());

  final MotionValue<double> depth;
  final place = MotionValue(Offset.zero);

  late final offset = MotionSelection(
    () => place.value + Offset(0, -17 * depth.value),
  );
  late final scale = MotionSelection(() => 1 - 0.09 * depth.value);
  late final tilt = MotionSelection(() => place.value.dx / 900);
}
// #enddocregion

class const _Print(final Photo photo) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 250,
    height: 164,
    decoration: BoxDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    ),
  );
}

const demo = Demo(
  child: PhotoStack(),
  height: 420,
  zoom: 1.35,
  padding: EdgeInsets.only(top: 50, bottom: 22),
);
