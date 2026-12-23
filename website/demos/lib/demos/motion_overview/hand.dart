import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoHand({super.key}) extends StatefulWidget {
  @override
  State<PhotoHand> createState() => _PhotoHandState();
}

class _PhotoHandState() extends State<PhotoHand> {
  static const _photos = [
    Photo.dunes,
    Photo.coast,
    Photo.aurora,
    Photo.bloom,
    Photo.alpine,
  ];

  final _spread = MotionValue<double>(0.12);

  late final _angles = [
    for (var i = 0; i < _photos.length; i++)
      MotionSelection(() => (i - 2) * 0.24 * _spread.value),
  ];

  void _toggle() => withSpring(
    Spring.bouncy,
    () => _spread.target = _spread.target == 1 ? 0.12 : 1,
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _toggle,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (final (i, photo) in _photos.indexed)
          MotionTransition(
            rotation: _angles[i],
            alignment: const Alignment(0, 3),
            child: _Card(photo),
          ),
      ],
    ),
  );
}
// #enddocregion

class const _Card(final Photo photo) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 118,
    height: 164,
    decoration: BoxDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFFFFFFF), width: 4),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
  );
}

const demo = Demo(
  child: PhotoHand(),
  height: 380,
  zoom: 1.4,
  padding: EdgeInsets.only(bottom: 44),
);
