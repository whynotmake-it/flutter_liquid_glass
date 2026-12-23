import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const QueuePage({super.key}) extends StatefulWidget {
  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState() extends State<QueuePage> {
  static const _covers = {
    'Slow Harbor': Photo.coast,
    'Paper Lanterns': Photo.city,
    'Fern and Moss': Photo.bloom,
    'North Face': Photo.alpine,
    'Dry Season': Photo.dunes,
  };

  final _songs = _covers.keys.toList();
  var _editing = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Up next'),
      trailing: [
        GlassBarItem(
          label: Text(_editing ? 'Done' : 'Edit'),
          onPressed: () => setState(() => _editing = !_editing),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: GlassListEditing<String>(
        editing: _editing,
        child: ListView(
          children: [
            GlassListSection(
              ids: [..._songs],
              onReorderItem: (from, to) => setState(
                () => _songs.insert(to, _songs.removeAt(from)),
              ),
              children: [for (final song in _songs) _row(song)],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _row(String song) => GlassListRow(
    leading: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(8),
      child: Image(
        image: _covers[song]!.image,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
      ),
    ),
    title: Text(song),
    accessories: [
      GlassListAccessory.delete(
        onPressed: () => withSpring(
          Spring.smooth,
          () => setState(() => _songs.remove(song)),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: QueuePage(), frame: DemoFrame.phone, height: 640);
