import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripsPage({super.key}) extends StatefulWidget {
  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState() extends State<TripsPage> {
  static const _trips = {
    'Ahead': [
      (Photo.dunes, 'Merzouga', '4 to 9 May'),
      (Photo.coast, 'Lofoten', '12 to 20 June'),
      (Photo.alpine, 'Dolomites', 'September'),
      (Photo.aurora, 'Abisko', 'February'),
    ],
    'Behind': [
      (Photo.city, 'Lisbon', 'October'),
      (Photo.bloom, 'Kyoto', 'April'),
      (Photo.alpine, 'Chamonix', 'January'),
    ],
  };

  var _shown = 'Ahead';

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Trips')),
    child: GlassSafeAreaBar(
      edge: AxisDirection.up,
      bar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: GlassSegmentedControl(
          segments: [
            for (final name in _trips.keys)
              GlassSegment(value: name, label: Text(name)),
          ],
          groupValue: _shown,
          onChanged: (name) => setState(() => _shown = name),
        ),
      ),
      child: GlassContentScroll(
        child: ListView(
          children: [
            for (final (photo, place, dates) in _trips[_shown]!)
              TripCard(photo: photo, place: place, dates: dates),
          ],
        ),
      ),
    ),
  );
}

class const TripCard({
  required final Photo photo,
  required final String place,
  required final String dates,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(22),
          child: Image(
            image: photo.image,
            height: 170,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.headline,
          child: Text(place),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.subheadline,
          child: Text(dates),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: TripsPage(), frame: DemoFrame.phone, height: 660);
