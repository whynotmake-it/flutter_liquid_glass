import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
// #docregion look
class const TripsHeader({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassBackdropFilter(
    effect: LiquidGlassFilterEffect.frost(sigma: 14),
    child: ColoredBox(
      color: Color(0x66FFFFFF),
      child: SizedBox(
        height: 92,
        width: double.infinity,
        child: Center(
          child: Text(
            'Trips',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: Color(0xFF10201A),
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion look
// #enddocregion

class const TripsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFEFF4F1),
    child: Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 112, 20, 20),
          children: [
            for (final (photo, place) in [
              (Photo.coast, 'Faro'),
              (Photo.alpine, 'Zermatt'),
              (Photo.dunes, 'Merzouga'),
              (Photo.city, 'Osaka'),
              (Photo.bloom, 'Keukenhof'),
            ])
              TripCard(photo: photo, place: place),
          ],
        ),
        const TripsHeader(),
      ],
    ),
  );
}

class const TripCard({
  super.key,
  required final Photo photo,
  required final String place,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: 170,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(image: photo.image, fit: BoxFit.cover),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  place,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFFFFFF),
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

const demo = Demo(
  child: TripsPage(),
  frame: DemoFrame.bare,
  width: 440,
  height: 460,
  brightness: Brightness.light,
);
