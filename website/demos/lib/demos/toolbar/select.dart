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
  static const _recordings = [
    ('Rain on the tent', '4:12'),
    ('Station, 6 in the morning', '1:38'),
    ('Mira laughs', '0:09'),
    ('Rehearsal, second half', '31:05'),
    ('A blackbird, I think', '2:47'),
    ('The old fridge', '0:51'),
    ('Harbor bells', '3:20'),
  ];

  var _selecting = false;
  final _picked = <String>{};

  // #docregion look
  GlassNavigationBar get _bar => GlassNavigationBar(
    largeTitle: const Text('Recordings'),
    trailing: [
      if (_selecting)
        GlassBarButton.prominent(label: const Text('Done'), onPressed: _toggle)
      else
        GlassBarButton(label: const Text('Select'), onPressed: _toggle),
    ],
  );

  GlassToolbar get _toolbar => GlassToolbar(
    items: _selecting
        ? [
            GlassBarButton(
              icon: const Icon(CupertinoIcons.share),
              semanticLabel: 'Share',
              onPressed: _picked.isEmpty ? null : () {},
            ),
            const GlassBarSpacer.flexible(),
            GlassBarItem.custom(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('${_picked.length} selected'),
              ),
            ),
            const GlassBarSpacer.flexible(),
            GlassBarButton(
              icon: const Icon(CupertinoIcons.trash),
              semanticLabel: 'Delete',
              tint: GlassColors.systemRed,
              onPressed: _picked.isEmpty ? null : () {},
            ),
          ]
        : [
            const GlassBarSpacer.flexible(),
            GlassBarButton.prominent(
              icon: const Icon(CupertinoIcons.mic_fill),
              semanticLabel: 'Record',
              onPressed: () {},
            ),
            const GlassBarSpacer.flexible(),
          ],
  );

  void _toggle() => setState(() {
    _selecting = !_selecting;
    _picked.clear();
  });
  // #enddocregion look

  void _pick(String name) => setState(() {
    if (!_picked.remove(name)) _picked.add(name);
  });

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: _bar,
    toolbar: _toolbar,
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (name, length) in _recordings)
            GlassListRow(
              leading: _selecting
                  ? Icon(
                      _picked.contains(name)
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                    )
                  : null,
              title: Text(name),
              detail: Text(length),
              onPressed: _selecting ? () => _pick(name) : null,
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: RecordingsPage(), frame: DemoFrame.phone, height: 640);
