import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion/presentation.dart'
    show PresentationContext;
import 'package:flutter/widgets.dart';

/// A phone that opens like a book, standing half open: [child] fills both
/// halves, and the crease between them is a fold it reads.
class const HalfOpenPhone({required final Widget child, super.key})
    extends StatelessWidget {
  static const double _crease = 40;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final fold = Rect.fromLTWH(
        (constraints.maxWidth - _crease) / 2,
        0,
        _crease,
        constraints.maxHeight,
      );
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          size: constraints.biggest,
          padding: const EdgeInsets.only(top: 20),
          displayFeatures: [
            DisplayFeature(
              bounds: fold,
              type: DisplayFeatureType.fold,
              state: DisplayFeatureState.postureHalfOpened,
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PresentationContext(
              child: HeroControllerScope.none(
                child: Navigator(
                  onGenerateRoute: (settings) =>
                      GlassPageRoute<void>(builder: (context) => child),
                ),
              ),
            ),
            Positioned.fromRect(rect: fold, child: const _Crease()),
          ],
        ),
      );
    },
  );
}

class const _Crease() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0x00000000),
            Color(0x52000000),
            Color(0x33FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0, 0.48, 0.54, 1],
        ),
      ),
    ),
  );
}
