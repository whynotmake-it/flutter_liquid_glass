import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Postcards({super.key}) extends StatefulWidget {
  @override
  State<Postcards> createState() => _PostcardsState();
}

class _PostcardsState() extends State<Postcards> {
  static const _photos = [
    Photo.coast,
    Photo.alpine,
    Photo.bloom,
    Photo.dunes,
    Photo.aurora,
    Photo.city,
  ];
  static const double _pitch = 220;

  // #docregion look
  final _scroll = MotionScroll();

  late final _slides = [
    for (var i = 0; i < _photos.length; i++)
      _scroll.select((scroll) {
        final place = i * _pitch - (scroll.metrics?.pixels ?? 0);
        return Offset(-place * 0.28, 0);
      }),
  ];

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _scroll,
    child: NotificationListener<Notification>(
      onNotification: _scroll.handle,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(20),
        itemExtent: _pitch,
        itemCount: _photos.length,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(right: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: OverflowBox(
              maxWidth: 620,
              child: MotionTransition(
                offset: _slides[i],
                child: Image(
                  image: _photos[i].image,
                  width: 620,
                  height: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Postcards(),
  height: 380,
  padding: EdgeInsets.symmetric(vertical: 10),
);
