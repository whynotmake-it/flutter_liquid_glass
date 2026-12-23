import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Itinerary({super.key}) extends StatefulWidget {
  @override
  State<Itinerary> createState() => _ItineraryState();
}

class _ItineraryState() extends State<Itinerary> {
  static const _photos = {
    'Coast road': Photo.coast,
    'Dune walk': Photo.dunes,
    'Old town': Photo.city,
  };

  // #docregion look
  final _stops = _photos.keys.toList();

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      RawGlassList(
        ids: [..._stops],
        onReorderItem: (from, to) =>
            setState(() => _stops.insert(to, _stops.removeAt(from))),
        itemBuilder: (context, id) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: _stop(id as String),
        ),
      ),
    ],
  );

  Widget _stop(String name) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(24),
    child: SizedBox(
      height: 96,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(image: _photos[name]!.image, fit: BoxFit.cover),
          Positioned(left: 18, bottom: 12, child: Text(name, style: _label)),
          const Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: RawGlassReorderHandle(
              child: SizedBox(
                width: 64,
                child: Icon(CupertinoIcons.move, color: Color(0xFFFFFFFF)),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look

  static const _label = TextStyle(
    color: Color(0xFFFFFFFF),
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 360, height: 322, child: Itinerary()),
  height: 470,
  zoom: 1.25,
);
