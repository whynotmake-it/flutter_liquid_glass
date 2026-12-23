import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CampMap({super.key}) extends StatefulWidget {
  @override
  State<CampMap> createState() => _CampMapState();
}

class _CampMapState() extends State<CampMap> {
  final _camp = ValueNotifier(const Offset(150, 280));

  @override
  void dispose() {
    _camp.dispose();
    super.dispose();
  }

  // #docregion look
  void _showDistance(BuildContext pin) => showGlassPopover<void>(
    context: pin,
    anchor: GlassAnchor.context(pin),
    modal: false,
    builder: (context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: ValueListenableBuilder(
        valueListenable: _camp,
        builder: (context, camp, _) => Text(
          '${(camp.distance / 90).toStringAsFixed(1)} km from the well',
        ),
      ),
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _camp,
    builder: (context, camp, child) => Stack(
      children: [Positioned(left: camp.dx, top: camp.dy, child: child!)],
    ),
    child: Builder(
      builder: (pin) => GestureDetector(
        onTap: () => _showDistance(pin),
        onPanUpdate: (drag) => _camp.value += drag.delta,
        child: const GlassSurface(
          child: SizedBox.square(
            dimension: 52,
            child: Icon(CupertinoIcons.placemark, semanticLabel: 'Camp'),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: CampMap(),
  frame: DemoFrame.window,
  backdrop: Backdrop.dunes,
  height: 540,
  zoom: 1.35,
);
