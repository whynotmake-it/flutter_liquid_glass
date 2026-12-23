import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlayerCard({super.key}) extends StatefulWidget {
  @override
  State<PlayerCard> createState() => _PlayerCardState();
}

class _PlayerCardState() extends State<PlayerCard> {
  static const _travel = 160.0;

  final _size = MotionValue<double>(0);
  final _art = MotionValue<double>(0);
  final _controls = MotionValue<double>(0);

  // #docregion animator
  late final _opening =
      MotionAnimator(animation: Spring.snappy, pausesOnCompletion: true)
        ..addAnimation(_size, 1)
        ..addAnimation(_art, 1)
        ..addAnimation(_controls, 1, delayFactor: 0.4);
  var _from = 0.0;

  late final List<Interaction> _interactions = [
    DragInteraction(
      axis: Axis.vertical,
      onStart: (drag) {
        _from = _opening.fractionComplete;
        _opening.scrub(_from, at: drag.time);
      },
      onUpdate: (drag) => _opening.scrub(
        _from - drag.translation.dy / _travel,
        at: drag.time,
      ),
      onEnd: (drag) => _finish(drag.velocity.dy),
      onCancel: (t) => _finish(0),
    ),
  ];

  void _finish(double velocity) {
    final lands = Projection.normal.landing(
      _opening.fractionComplete,
      -velocity / _travel,
    );
    _opening
      ..isReversed = lands < 0.5
      ..continueWith();
  }
  // #enddocregion animator

  late final _glass = MotionSelection(() {
    final height = lerpDouble(76, 236, _size.value)!;
    return GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 30),
      rect: Rect.fromLTWH(0, 236 - height, 300, height),
    );
  });
  late final _top = MotionSelection(
    () => Offset(0, lerpDouble(160, 0, _size.value)!),
  );
  late final _artScale = MotionSelection(
    () => lerpDouble(1, 1.8, _art.value)!,
  );
  late final _controlsOpacity = MotionSelection(
    () => _controls.value.clamp(0.0, 1.0),
  );

  @override
  void dispose() {
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    child: SizedBox(
      width: 300,
      height: 236,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GlassSurface.live(frame: _glass, child: const SizedBox.expand()),
          MotionTransition(
            offset: _top,
            child: Stack(
              children: [
                Positioned(
                  left: 12,
                  top: 12,
                  child: MotionTransition(
                    scale: _artScale,
                    alignment: Alignment.topLeft,
                    child: ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(16),
                      child: Image(
                        image: Photo.bloom.image,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 124,
                  top: 27,
                  child: Text(
                    'Night Garden',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 148,
            child: MotionTransition(
              opacity: _controlsOpacity,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Icon(CupertinoIcons.backward_fill, size: 30),
                  Icon(CupertinoIcons.pause_fill, size: 40),
                  Icon(CupertinoIcons.forward_fill, size: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: PlayerCard(),
  backdrop: Backdrop.dunes,
  height: 360,
  zoom: 1.3,
);
