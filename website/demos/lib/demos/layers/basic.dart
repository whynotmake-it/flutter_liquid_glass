import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const Viewer({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      InteractiveViewer(
        constrained: false,
        child: Image(
          image: Photo.coast.image,
          width: 1100,
          height: 760,
          fit: BoxFit.cover,
        ),
      ),
      // #docregion look
      const LiquidGlassLayer(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Stack(
            children: [
              Align(alignment: Alignment.topLeft, child: _Title()),
              Align(
                alignment: Alignment.topRight,
                child: _Button(CupertinoIcons.share),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    _Button(CupertinoIcons.plus),
                    _Button(CupertinoIcons.minus),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      // #enddocregion look
    ],
  );
}

class const _Title() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlass(
    shape: LiquidRoundedSuperellipse.capsule,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Text(
        'Cliff beach, 14:05',
        style: TextStyle(
          color: CupertinoColors.label.resolveFrom(context),
          fontSize: 19,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class const _Button(final IconData icon) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlass(
    shape: const LiquidOval(),
    child: SizedBox.square(
      dimension: 60,
      child: Icon(
        icon,
        size: 26,
        color: CupertinoColors.label.resolveFrom(context),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: Viewer(), frame: DemoFrame.bare, height: 380);
