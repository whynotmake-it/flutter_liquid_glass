import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecordingsPage({super.key}) extends StatefulWidget {
  @override
  State<RecordingsPage> createState() => _RecordingsPageState();
}

class _RecordingsPageState() extends State<RecordingsPage> {
  static const _days = {
    'Today': {'Rain on the roof': '3:12', 'Blackbird': '0:48'},
    'Yesterday': {
      'Night market': '12:05',
      'Metro, line 2': '1:30',
      'Church bells': '2:21',
    },
  };

  // #docregion look
  final _selection = GlassListSelectionController<String>();
  var _editing = false;

  void _toggleEditing() => setState(() {
    _editing = !_editing;
    if (!_editing) _selection.clear();
  });

  Widget _list() => GlassListEditing<String>(
    editing: _editing,
    selection: _selection,
    child: ListView(
      children: [
        for (final MapEntry(key: day, value: takes) in _days.entries)
          GlassListSection(
            header: Text(day),
            ids: takes.keys.toList(),
            children: [
              for (final MapEntry(key: name, value: length) in takes.entries)
                GlassListRow(title: Text(name), detail: Text(length)),
            ],
          ),
      ],
    ),
  );
  // #enddocregion look

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _selection,
    builder: (context, chosen, list) => GlassPageScaffold(
      backgroundColor: GlassColors.systemGroupedBackground,
      navigationBar: GlassNavigationBar(
        largeTitle: Text(
          chosen.isEmpty ? 'Recordings' : '${chosen.length} selected',
        ),
        trailing: [
          GlassBarItem(
            label: Text(_editing ? 'Done' : 'Select'),
            onPressed: _toggleEditing,
          ),
        ],
      ),
      toolbar: _editing ? _actions(chosen) : null,
      child: list!,
    ),
    child: GlassContentScroll(child: _list()),
  );

  GlassToolbar _actions(Set<String> chosen) => GlassToolbar(
    items: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.share),
        semanticLabel: 'Share',
        onPressed: chosen.isEmpty ? null : () {},
      ),
      const GlassBarSpacer.flexible(),
      GlassBarItem(
        icon: const Icon(CupertinoIcons.trash),
        semanticLabel: 'Delete',
        onPressed: chosen.isEmpty ? null : () {},
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: RecordingsPage(), frame: DemoFrame.phone);
