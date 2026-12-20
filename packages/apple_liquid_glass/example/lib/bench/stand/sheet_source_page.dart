import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// The gallery's sheet out of a button's glass: given the glass button as
/// its source, the sheet's glass grows out of the button's and flows back
/// into it.
class const SheetSourcePage({super.key}) extends StatefulWidget {
  @override
  State<SheetSourcePage> createState() => _SheetSourcePageState();
}

class _SheetSourcePageState() extends State<SheetSourcePage> {
  final _watering = MotionSource();

  void _open() => unawaited(
    showGlassSheet<void>(
      context: context,
      source: _watering,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      builder: (context) => ListView(
        children: [
          GlassListSection(
            header: const Text('Watering'),
            children: [
              for (final plant in const ['Fern', 'Ivy', 'Monstera', 'Pothos'])
                GlassListRow(title: Text(plant), onPressed: () {}),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(
      automaticallyImplyLeading: false,
      title: Text('Garden'),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Wallpaper.coast.image, fit: BoxFit.cover),
        Center(
          child: GlassZoomSource(
            source: _watering,
            child: GlassButton(
              semanticLabel: 'Watering',
              onPressed: _open,
              child: const Icon(CupertinoIcons.drop_fill),
            ),
          ),
        ),
      ],
    ),
  );
}
