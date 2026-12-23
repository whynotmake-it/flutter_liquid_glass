import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TableBooked({super.key}) extends StatelessWidget {
  // #docregion look
  static const _style = GlassToastStyle(
    backgroundColor: Color(0xCC7A1F3D),
    foregroundColor: Color(0xFFFFF1E3),
    subtitleColor: Color(0xFFF3B9A6),
    titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    metrics: GlassToastMetrics(
      radius: 16,
      iconSize: 26,
      iconGap: 14,
      verticalInset: 14,
    ),
  );

  @override
  Widget build(BuildContext context) => GlassToast(
    style: _style,
    icon: const Icon(CupertinoIcons.calendar_badge_plus),
    title: const Text('Table for two, 19:30'),
    subtitle: const Text('Trattoria Ida, by the window'),
    action: GlassButton.plain(
      onPressed: () {},
      style: GlassButton.styleFrom(foregroundColor: const Color(0xFFFFD27D)),
      child: const Text('Change'),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: TableBooked(),
  backdrop: Backdrop.bloom,
  height: 260,
  zoom: 1.7,
);
