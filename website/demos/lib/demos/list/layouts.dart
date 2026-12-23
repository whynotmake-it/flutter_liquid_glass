import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RunsPage({super.key}) extends StatefulWidget {
  @override
  State<RunsPage> createState() => _RunsPageState();
}

class _RunsPageState() extends State<RunsPage> {
  static const _weeks = {
    'This week': [
      ('River loop', '8.2 km', '41:07'),
      ('Track, 6 x 800', '9.6 km', '52:30'),
      ('Easy with Ana', '5.0 km', '29:12'),
    ],
    'Last week': [
      ('Hill repeats', '7.4 km', '44:51'),
      ('Long run', '21.1 km', '1:52:40'),
    ],
  };

  var _layout = GlassListLayout.insetGrouped;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: _layout == GlassListLayout.plain
        ? GlassColors.systemBackground
        : GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: GlassSegmentedControl<GlassListLayout>(
        groupValue: _layout,
        segments: const [
          GlassSegment(
            value: GlassListLayout.insetGrouped,
            label: Text('Inset'),
          ),
          GlassSegment(value: GlassListLayout.grouped, label: Text('Grouped')),
          GlassSegment(value: GlassListLayout.plain, label: Text('Plain')),
        ],
        onChanged: (layout) => setState(() => _layout = layout),
      ),
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final MapEntry(key: week, value: runs) in _weeks.entries)
            // #docregion look
            GlassListSection(
              layout: _layout,
              header: Text(week),
              footer: Text('${runs.length} runs'),
              // #enddocregion look
              children: [
                for (final (name, distance, time) in runs)
                  GlassListRow(
                    title: Text(name),
                    subtitle: Text(distance),
                    detail: Text(time),
                    onPressed: () {},
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: RunsPage(), frame: DemoFrame.phone, height: 640);
