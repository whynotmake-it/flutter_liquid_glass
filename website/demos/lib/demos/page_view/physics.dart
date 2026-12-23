import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Postcards({super.key}) extends StatefulWidget {
  @override
  State<Postcards> createState() => _PostcardsState();
}

class _PostcardsState() extends State<Postcards> {
  // #docregion look
  final _pages = PageController(viewportFraction: 0.62);

  Widget _cards() => PageView(
    controller: _pages,
    pageSnapping: false,
    physics: const GlassPageScrollPhysics(),
    children: [
      for (final photo in Photo.values) Postcard(photo),
    ],
  );
  // #enddocregion look

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _cards();
}
// #enddocregion

class const Postcard(final Photo photo, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 28),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(32),
      child: Image(image: photo.image, fit: BoxFit.cover),
    ),
  );
}

const demo = Demo(
  child: Postcards(),
  height: 360,
  padding: EdgeInsets.zero,
);
