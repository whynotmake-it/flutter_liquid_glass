import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum Hut(
  final String title,
  final IconData icon,
  final Alignment at,
  final String climb,
  final int beds,
) {
  lake('Lake hut', CupertinoIcons.drop, Alignment(-0.6, -0.42), '0.3 km', 24),
  pass('Pass hut', CupertinoIcons.flag, Alignment(0.05, -0.7), '0.9 km', 12),
  ridge(
    'Ridge hut',
    CupertinoIcons.sun_max,
    Alignment(0.65, -0.3),
    '1.6 km',
    8,
  ),
}

class const HutMap({super.key}) extends StatefulWidget {
  @override
  State<HutMap> createState() => _HutMapState();
}

class _HutMapState() extends State<HutMap> {
  final _sheet = GlassSheetController();
  final _shown = ValueNotifier(Hut.lake);

  @override
  void dispose() {
    _sheet.dispose();
    _shown.dispose();
    super.dispose();
  }

  // #docregion look
  void _show(Hut hut) {
    _shown.value = hut;
    if (_sheet.isAttached) return;
    showGlassSheet<void>(
      context: context,
      controller: _sheet,
      detents: const [GlassSheetDetent.height(196), GlassSheetDetent.large],
      largestUndimmedDetent: const GlassSheetDetent.height(196),
      showDragHandle: true,
      semanticLabel: 'Hut',
      builder: (context) => ValueListenableBuilder(
        valueListenable: _shown,
        builder: (context, hut, _) => HutDetails(hut),
      ),
    );
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _shown,
    builder: (context, shown, _) => Stack(
      children: [
        for (final hut in Hut.values)
          Align(
            alignment: hut.at,
            child: GlassButton(
              isSelected: hut == shown,
              semanticLabel: hut.title,
              onPressed: () => _show(hut),
              child: Icon(hut.icon),
            ),
          ),
      ],
    ),
  );
}

class const HutDetails(final Hut hut, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(top: 22),
    children: [
      GlassListSection(
        header: Text(hut.title),
        children: [
          GlassListRow(
            leading: const Icon(CupertinoIcons.arrow_up_right),
            title: const Text('Climb'),
            detail: Text(hut.climb),
          ),
          GlassListRow(
            leading: const Icon(CupertinoIcons.bed_double),
            title: const Text('Beds'),
            detail: Text('${hut.beds}'),
          ),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: HutMap(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.alpine,
  height: 620,
);
