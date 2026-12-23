import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RoutePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: GlassButton(
      onPressed: () => unawaited(
        showGlassSheet<void>(
          context: context,
          detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
          builder: (context) => const StopsSheet(),
        ),
      ),
      child: const Text('Stops'),
    ),
  );
}

class const StopsSheet({super.key}) extends StatelessWidget {
  static const _stops = [
    'Old lighthouse',
    'Cafe on the pier',
    'Seal lookout',
    'Dune path',
    'Boat house',
    'Salt works',
    'Chapel hill',
    'North beach',
    'Ferry landing',
    'Bird hide',
  ];

  // #docregion look
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Stops')),
    child: GlassContentScroll(
      child: ListView(
        controller: GlassSheet.scrollControllerOf(context),
        children: [
          for (final stop in _stops) GlassListRow(title: Text(stop)),
        ],
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: RoutePage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.bloom,
  height: 640,
);
