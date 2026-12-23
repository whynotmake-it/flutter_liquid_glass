import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TeaPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        showDragHandle: true,
        semanticLabel: 'Teas',
        style: const GlassSheetStyle(
          backgroundColor: GlassDynamicColor.withBrightness(
            color: Color(0xFFE8F6EF),
            darkColor: Color(0xFF12342A),
          ),
          dragHandleColor: Color(0xFF1FB58F),
          cornerRadius: 18,
        ),
        builder: (context) => const Teas(),
      ),
      child: const Text('Teas'),
    ),
  );
  // #enddocregion look
}

class const Teas({super.key}) extends StatelessWidget {
  static const _teas = [
    ('Sencha', '2 min'),
    ('Oolong', '4 min'),
    ('Darjeeling', '3 min'),
    ('Rooibos', '6 min'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(top: 22),
    children: [
      GlassListSection(
        header: const Text('Teas'),
        children: [
          for (final (tea, time) in _teas)
            GlassListRow(
              leading: const Icon(CupertinoIcons.timer),
              title: Text(tea),
              detail: Text(time),
              onPressed: () {},
            ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TeaPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.dunes,
  height: 520,
);
