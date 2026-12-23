import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DiaryPage({super.key}) extends StatefulWidget {
  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState() extends State<DiaryPage> {
  final _days = ['The long ferry', 'Snow in April', 'A borrowed bike'];

  // #docregion look
  Future<bool> _ask(String day) async {
    final chosen = await showGlassAlert(
      context: context,
      title: Text('Delete "$day"?'),
      message: const Text('The photos of that day go with it.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Keep')),
        GlassAlertAction.destructive(child: Text('Delete')),
      ],
    );
    return chosen?.isDestructive ?? false;
  }

  Widget _day(String day) => GlassSwipeActions(
    trailing: [
      GlassSwipeAction(
        title: 'Delete',
        icon: const Icon(CupertinoIcons.trash),
        destructive: true,
        confirm: () => _ask(day),
        onPressed: () => withSpring(
          Spring.smooth,
          () => setState(() => _days.remove(day)),
        ),
      ),
    ],
    child: RepaintBoundary(child: GlassListRow(title: Text(day))),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Diary')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            ids: [..._days],
            children: [for (final day in _days) _day(day)],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: DiaryPage(), frame: DemoFrame.phone, height: 560);
