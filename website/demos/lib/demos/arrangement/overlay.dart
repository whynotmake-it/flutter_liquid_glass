import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CoveMap({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => const GlassArrangement(
    layout: GlassArrangementLayout.overlay(),
    primary: CoveCard(),
    secondary: CovePhoto(),
  );
  // #enddocregion look
}

class const CovePhoto({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Image(image: Photo.coast.image, fit: BoxFit.cover);
}

class const CoveCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SafeArea(
    child: Align(
      alignment: AlignmentDirectional.bottomStart,
      child: Padding(
        padding: EdgeInsets.all(24),
        child: GlassSurface(
          shape: LiquidRoundedSuperellipse(radius: 32),
          child: Padding(
            padding: EdgeInsets.all(22),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 18,
              children: [
                Icon(CupertinoIcons.location_north_fill, size: 34),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      'North cove',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text('1.2 km by kayak, calm until four'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: CoveMap(),
  frame: DemoFrame.window,
  height: 440,
  narrowest: 400,
);
