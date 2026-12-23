import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Trips({super.key}) extends StatelessWidget {
  static const _trips = [
    ('Lisbon', 'Friday, 09:40'),
    ('Porto', 'Sunday, 17:15'),
    ('Madrid', 'Monday, 08:05'),
    ('Seville', 'Tuesday, 12:30'),
    ('Granada', 'Thursday, 10:50'),
    ('Valencia', 'Saturday, 14:20'),
    ('Bilbao', 'Sunday, 11:00'),
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 340,
    child: ListView.separated(
      clipBehavior: Clip.none,
      padding: const EdgeInsets.all(20),
      itemCount: _trips.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final (city, time) = _trips[index];
        return TripCard(city: city, time: time);
      },
    ),
  );
}

// #docregion card
class const TripCard({
  required final String city,
  required final String time,
  super.key,
}) extends StatefulWidget {
  @override
  State<TripCard> createState() => _TripCardState();
}

class _TripCardState() extends State<TripCard> {
  final _x = MotionValue<double>(0);
  late final List<Interaction> _interactions = [
    DragInteraction(
      axis: Axis.horizontal,
      onUpdate: (drag) => _x.target = drag.translation.dx,
      onEnd: (drag) {
        _x.velocity = drag.velocity.dx;
        withSpring(Spring.bouncy, () => _x.target = 0);
      },
      onCancel: (t) => withSpring(Spring.smooth, () => _x.target = 0),
    ),
  ];

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    child: MotionTransition(
      translateX: _x,
      child: GlassSurface(
        shape: const LiquidRoundedSuperellipse(radius: 20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 12,
            children: [
              const Icon(CupertinoIcons.airplane, size: 20),
              Expanded(child: Text(widget.city)),
              Text(widget.time),
            ],
          ),
        ),
      ),
    ),
  );
}
// #enddocregion card
// #enddocregion

const demo = Demo(
  child: Trips(),
  backdrop: Backdrop.dunes,
  height: 400,
  zoom: 1.25,
  padding: EdgeInsets.zero,
);
