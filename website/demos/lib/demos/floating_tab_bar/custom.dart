import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Journal({super.key}) extends StatefulWidget {
  @override
  State<Journal> createState() => _JournalState();
}

class _JournalState() extends State<Journal> {
  static const _days = [
    ('Mon 12 May', [Photo.coast, Photo.bloom, Photo.alpine]),
    ('Tue 13 May', [Photo.dunes, Photo.city, Photo.aurora]),
    ('Wed 14 May', [Photo.alpine, Photo.coast, Photo.bloom]),
  ];

  var _day = 0;

  void _turn(int by) => setState(() => _day = (_day + by) % _days.length);

  @override
  Widget build(BuildContext context) {
    final (name, photos) = _days[_day];
    return GlassFloatingTabBar.custom(
      height: DayBar.height,
      bar: DayBar(name, onTurn: _turn),
      child: GlassPageScaffold(
        child: GlassContentScroll(child: DayPhotos(photos)),
      ),
    );
  }
}

// #docregion look
class const DayBar(
  final String day, {
  required final ValueChanged<int> onTurn,
  super.key,
}) extends StatelessWidget {
  static const double height = 54;

  @override
  Widget build(BuildContext context) => GlassContainer(
    slot: GlassTabBar.maybeSlotOf(context),
    spacing: 8,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 10,
      children: [
        DayButton(
          icon: CupertinoIcons.chevron_left,
          label: 'The day before',
          onPressed: () => onTurn(-1),
        ),
        GlassIsland(
          id: 'day',
          child: SizedBox(
            width: 170,
            height: height,
            child: Center(child: Text(day)),
          ),
        ),
        DayButton(
          icon: CupertinoIcons.chevron_right,
          label: 'The day after',
          onPressed: () => onTurn(1),
        ),
      ],
    ),
  );
}
// #enddocregion look

class const DayButton({
  required final IconData icon,
  required final String label,
  required final VoidCallback onPressed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassButton(
    semanticLabel: label,
    onPressed: onPressed,
    builder: (context, details) => GlassIsland.live(
      id: label,
      frame: details.body,
      states: details.statesListenable,
      child: details.label,
    ),
    child: SizedBox.square(
      dimension: DayBar.height,
      child: Icon(icon, size: 22),
    ),
  );
}

class const DayPhotos(final List<Photo> photos, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    children: [
      for (final photo in photos)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(28),
            child: Image(image: photo.image, height: 300, fit: BoxFit.cover),
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: Journal(), frame: DemoFrame.phone);
