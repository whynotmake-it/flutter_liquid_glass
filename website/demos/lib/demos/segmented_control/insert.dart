import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Rooms({super.key}) extends StatefulWidget {
  @override
  State<Rooms> createState() => _RoomsState();
}

class _RoomsState() extends State<Rooms> {
  static const _balcony = 'Balcony';
  var _rooms = ['Kitchen', 'Study'];
  var _room = 'Study';

  // #docregion look
  void _toggleBalcony() => withSpring(Spring.snappy, () {
    setState(() {
      _rooms = _rooms.contains(_balcony)
          ? ['Kitchen', 'Study']
          : ['Kitchen', _balcony, 'Study'];
      if (!_rooms.contains(_room)) _room = _rooms.first;
    });
  });
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(
        child: GlassSegmentedControl<String>(
          segments: [
            for (final room in _rooms)
              GlassSegment(value: room, label: Text(room)),
          ],
          groupValue: _room,
          onChanged: (room) => setState(() => _room = room),
          semanticLabel: 'Room',
        ),
      ),
      GlassButton(
        onPressed: _toggleBalcony,
        semanticLabel: 'Balcony',
        child: Icon(
          _rooms.contains(_balcony)
              ? CupertinoIcons.minus
              : CupertinoIcons.plus,
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 330, child: Rooms()),
  height: 240,
  zoom: 2,
);
