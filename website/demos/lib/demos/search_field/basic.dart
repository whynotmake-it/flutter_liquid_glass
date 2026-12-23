import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlaceSearch({super.key}) extends StatefulWidget {
  @override
  State<PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState() extends State<PlaceSearch> {
  static const _places = {
    'Northern lights': Photo.aurora,
    'Lake Louise': Photo.alpine,
    'Tulip fields': Photo.bloom,
    'Cala Morell': Photo.coast,
    'Osaka': Photo.city,
    'Erg Chebbi': Photo.dunes,
  };
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    children: [
      ListenableBuilder(
        listenable: _query,
        builder: (context, _) {
          final query = _query.text.trim().toLowerCase();
          return Row(
            children: [
              for (final MapEntry(key: name, value: photo) in _places.entries)
                PlaceStrip(photo, shows: name.toLowerCase().contains(query)),
            ],
          );
        },
      ),
      Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(20),
        // #docregion look
        child: GlassSearchField(
          controller: _query,
          placeholder: 'Search places',
        ),
        // #enddocregion look
      ),
    ],
  );
}

class const PlaceStrip(
  final Photo photo, {
  required final bool shows,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(end: shows ? 1.0 : 0.0),
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeInOutCubic,
    builder: (context, shown, image) =>
        Expanded(flex: 1 + (shown * 1000).round(), child: image!),
    child: Image(
      image: photo.image,
      fit: BoxFit.cover,
      height: double.infinity,
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: PlaceSearch(),
  frame: DemoFrame.bare,
  height: 420,
  zoom: 1.9,
);
