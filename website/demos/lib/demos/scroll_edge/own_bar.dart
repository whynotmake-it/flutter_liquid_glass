import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion look
class const StationBar({required final String station, super.key})
    extends StatelessWidget
    implements GlassScaffoldBar {
  static const double _height = 76;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  double extentOf(BuildContext context) => _height;

  @override
  GlassBarEdge get edge => GlassBarEdge.plain;

  @override
  double scrolledUnderAfterOf(BuildContext context) => 0;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: _height, child: _Sign(station));
}
// #enddocregion look

class const _Sign(final String station) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      children: [
        Expanded(
          child: GlassDefaultTextStyle(
            role: GlassTextRole.largeTitle,
            style: const TextStyle(fontWeight: FontWeight.w800),
            child: Text(station),
          ),
        ),
        const Text('09:58'),
      ],
    ),
  );
}

class const StationPage({super.key}) extends StatelessWidget {
  static const _trains = [
    ('10:02', 'Bergen', '4'),
    ('10:07', 'Airport', '1'),
    ('10:12', 'Lillehammer', '9'),
    ('10:17', 'Airport', '1'),
    ('10:24', 'Gothenburg', '6'),
    ('10:31', 'Drammen', '3'),
    ('10:37', 'Airport', '1'),
    ('10:45', 'Trondheim', '8'),
    ('10:52', 'Moss', '5'),
    ('10:57', 'Airport', '1'),
    ('11:02', 'Kristiansand', '4'),
    ('11:10', 'Halden', '6'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const StationBar(station: 'Oslo S'),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (time, place, track) in _trains)
            GlassListRow(
              title: Text(place),
              subtitle: Text('Track $track'),
              detail: Text(time),
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: StationPage(), frame: DemoFrame.phone, height: 480);
