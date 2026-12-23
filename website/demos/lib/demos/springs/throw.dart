import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FloatingVideo({super.key}) extends StatefulWidget {
  @override
  State<FloatingVideo> createState() => _FloatingVideoState();
}

class _FloatingVideoState() extends State<FloatingVideo> {
  static const _size = Size(168, 96);

  final _place = MotionValue(Offset.zero);
  var _from = Offset.zero;
  var _room = Offset.zero;

  // #docregion look
  void _throw(DragInteractionDetails details) {
    final Offset(:dx, :dy) = _place.value;
    final velocity = details.velocity;
    final left = Projection.normal.landing(dx, velocity.dx);
    final top = Projection.normal.landing(dy, velocity.dy);
    final corner = Offset(
      left > _room.dx / 2 ? _room.dx : 0,
      top > _room.dy / 2 ? _room.dy : 0,
    );
    _place.velocity = velocity;
    withSpring(Spring.snappy, () => _place.target = corner);
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _room = (constraints.biggest - _size) as Offset;
      return Align(
        alignment: Alignment.topLeft,
        child: MotionTransition(
          offset: _place,
          child: InputRegion(
            interactions: [
              DragInteraction(
                onStart: (_) => _from = _place.value,
                onUpdate: (details) =>
                    _place.target = _from + details.translation,
                onEnd: _throw,
              ),
            ],
            child: const _Video(_size),
          ),
        ),
      );
    },
  );
}
// #enddocregion

class const _Video(final Size size) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: size.width,
    height: size.height,
    decoration: BoxDecoration(
      image: DecorationImage(image: Photo.city.image, fit: BoxFit.cover),
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x59000000),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
  );
}

const demo = Demo(
  child: FloatingVideo(),
  backdrop: Backdrop.dunes,
  height: 420,
  zoom: 1.2,
  padding: EdgeInsets.all(18),
);
