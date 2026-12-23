import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/split_view/basic.dart' show TravelGuide;
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const HalfOpen({super.key}) extends StatelessWidget {
  static const _crease = Rect.fromLTWH(455.5, 0, 40, 669);

  @override
  // #docregion look
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      displayFeatures: const [
        DisplayFeature(
          bounds: _crease,
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ],
    ),
    child: Stack(
      children: [
        const TravelGuide(),
        Positioned.fromRect(rect: _crease, child: const Crease()),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

class const Crease({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0x00000000),
            Color(0x40000000),
            Color(0x26FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0, 0.48, 0.54, 1],
        ),
      ),
    ),
  );
}

const demo = Demo(
  child: HalfOpen(),
  frame: DemoFrame.window,
  width: 951,
  height: 669,
);
