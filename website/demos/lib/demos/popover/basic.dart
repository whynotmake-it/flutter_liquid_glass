import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CinemaPin({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(-0.1, 0.72),
    child: Builder(
      builder: (pin) => GlassButton(
        semanticLabel: 'Old cinema',
        onPressed: () => showGlassPopover<void>(
          context: pin,
          anchor: GlassAnchor.context(pin),
          builder: (context) => const Cinema(),
        ),
        child: const Icon(CupertinoIcons.film),
      ),
    ),
  );
  // #enddocregion look
}

class const Cinema({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 290,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassDefaultTextStyle(
            role: GlassTextRole.headline,
            child: Text('Old cinema'),
          ),
          const SizedBox(height: 6),
          const Text('Two halls and a bar. Tonight at 20:15, 34 seats left.'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: GlassButton.prominent(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Book a seat'),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: CinemaPin(),
  frame: DemoFrame.window,
  backdrop: Backdrop.city,
  height: 540,
  zoom: 1.35,
);
