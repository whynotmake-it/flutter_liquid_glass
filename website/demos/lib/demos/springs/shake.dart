import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Passcode({super.key}) extends StatefulWidget {
  @override
  State<Passcode> createState() => _PasscodeState();
}

class _PasscodeState() extends State<Passcode> {
  // #docregion look
  final _shake = KeyframeValue<double>(
    playing: false,
    keyframes: const MotionKeyframes(
      duration: 0.5,
      mode: KeyframeMode.cubic,
      stops: [
        KeyframeStop(0, 0),
        KeyframeStop(0.16, -18),
        KeyframeStop(0.36, 15),
        KeyframeStop(0.58, -10),
        KeyframeStop(0.8, 5),
        KeyframeStop(1, 0),
      ],
    ),
  );

  void _reject() => _shake.play(_shake.clock.now);
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 22,
    children: [
      MotionTransition(
        translateX: _shake,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            for (var i = 0; i < 6; i++)
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFFFFFFF),
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: 13),
              ),
          ],
        ),
      ),
      GlassButton(onPressed: _reject, child: const Text('Unlock')),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Passcode(),
  backdrop: Backdrop.aurora,
  height: 300,
  zoom: 2,
);
