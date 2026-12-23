import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TasksPage({super.key}) extends StatefulWidget {
  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState() extends State<TasksPage> {
  static const _tasks = [
    ('Bleed the radiators', true),
    ('Call the ferry office', false),
    ('Return the ladder to Jonas', true),
    ('Sharpen the bread knife', false),
    ('Descale the kettle', false),
    ('Book the vet', true),
    ('Find the other glove', false),
  ];

  var _dueOnly = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Tasks'),
      trailing: [
        GlassBarButton(
          key: const ValueKey('filter'),
          icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
          semanticLabel: 'Due today',
          selected: _dueOnly,
          onPressed: () => setState(() => _dueOnly = !_dueOnly),
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          menuChildren: [
            GlassMenuItem(
              title: 'Sort by date',
              icon: const Icon(CupertinoIcons.calendar),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Share the list',
              icon: const Icon(CupertinoIcons.share),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Delete done',
              icon: const Icon(CupertinoIcons.trash),
              destructive: true,
              onPressed: () {},
            ),
          ],
        ),
        const GlassBarSpacer(),
        GlassBarButton.prominent(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'New task',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.bloom.image, height: 170, fit: BoxFit.cover),
          for (final (task, due) in _tasks)
            if (due || !_dueOnly)
              GlassListRow(
                title: Text(task),
                detail: due ? const Text('Today') : null,
              ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: TasksPage(), frame: DemoFrame.phone, height: 560);
