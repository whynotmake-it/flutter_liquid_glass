import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Alarms({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassListSection(
    children: [
      for (final (time, days) in [
        ('06:30', 'Weekdays'),
        ('08:15', 'Saturday'),
        ('09:00', 'Sunday'),
      ])
        GlassSwipeActions(
          style: GlassSwipeActionsStyle(
            builder: (context, details) => SquareAction(details),
          ),
          trailing: [
            GlassSwipeAction(
              title: 'Delete',
              icon: const Icon(CupertinoIcons.trash),
              destructive: true,
              onPressed: () {},
            ),
            GlassSwipeAction(
              title: 'Skip once',
              icon: const Icon(CupertinoIcons.forward_end),
              onPressed: () {},
            ),
          ],
          child: RepaintBoundary(
            child: GlassListRow(title: Text(time), subtitle: Text(days)),
          ),
        ),
    ],
  );
}

// #docregion look
class const SquareAction(
  final GlassSwipeActionDetails details, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final action = details.action;
    final color = action.destructive
        ? const Color(0xFFE5484D)
        : const Color(0xFF3E63DD);
    return ValueListenableBuilder(
      valueListenable: details.fullSwiped,
      builder: (context, stretched, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: stretched ? 1 : 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: SizedBox(
          width: 64,
          child: IconTheme(
            data: IconThemeData(
              color: stretched ? const Color(0xFFFFFFFF) : color,
              size: 24,
            ),
            child: Center(child: action.icon),
          ),
        ),
      ),
    );
  }
}
// #enddocregion look
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 390, child: Alarms()),
  height: 350,
  zoom: 1.3,
  padding: EdgeInsets.zero,
);
