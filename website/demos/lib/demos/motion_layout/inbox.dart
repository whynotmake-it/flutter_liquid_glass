import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Reminders({super.key}) extends StatefulWidget {
  @override
  State<Reminders> createState() => _RemindersState();
}

class _RemindersState() extends State<Reminders> {
  static const _colors = [
    Color(0xFFFF375F),
    Color(0xFFFF9F0A),
    Color(0xFF30B0C7),
    Color(0xFF8E5CFF),
    Color(0xFF34C759),
  ];

  final _ids = [for (var i = 0; i < 34; i++) i];
  var _next = 34;

  // #docregion look
  void _add() => withSpring(
    Spring.snappy,
    () => setState(() => _ids.insert(1, _next++)),
  );

  void _finish(Object id) =>
      withSpring(Spring.snappy, () => setState(() => _ids.remove(id)));

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Reminders'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'Add',
          onPressed: _add,
        ),
      ],
    ),
    child: CustomScrollView(
      slivers: [
        SliverSafeArea(
          sliver: SliverMotionList(
            ids: [..._ids],
            itemBuilder: (context, id) => GestureDetector(
              onTap: () => _finish(id),
              child: _Reminder(id as int, color: _colors[id % _colors.length]),
            ),
          ),
        ),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

class const _Reminder(final int id, {required final Color color})
    extends StatelessWidget {
  static const _things = [
    'Water the figs',
    'Call the framer',
    'Return the drill',
    'Book the ferry',
    'Oil the hinges',
    'Sharpen the knives',
    'Print the tickets',
    'Repot the basil',
    'Pay the piano tuner',
    'Wax the skis',
    'Pick up the cake',
    'Fix the doorbell',
  ];

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    decoration: BoxDecoration(
      color: GlassDynamicColor.resolve(
        GlassColors.secondarySystemGroupedBackground,
        context,
      ),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      spacing: 14,
      children: [
        Icon(CupertinoIcons.circle, size: 24, color: color),
        Text(
          _things[id % _things.length],
          style: TextStyle(
            fontSize: 17,
            color: GlassDynamicColor.resolve(GlassColors.label, context),
          ),
        ),
      ],
    ),
  );
}

const demo = Demo(child: Reminders(), frame: DemoFrame.phone, height: 620);
