import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion motion
final class SendMotion() extends Motion {
  late final _flight = own(MotionValue<double>(0));
  late final _check = own(
    Presence(openAnimation: Spring.bouncy, leaveAnimation: Spring.smooth),
  );
  late final _swell = own(MotionValue<double>(1));

  /// How far the plane has flown, from 0 at home to 1 out of sight.
  double get flight => _flight.valueAt(now);
  double get check => _check.progress;
  double get swell => _swell.valueAt(now);

  void send(double t) {
    advance(t);
    _swell.retarget(t, 0.92, spring: Spring.snappy);
    _flight.retarget(t, 1, spring: Spring.smooth);
    at(t + 0.3, _arrive, slot: #arrive);
    at(t + 2, _reset, slot: #reset);
  }

  void _arrive(double t) {
    _swell.retarget(t, 1, spring: Spring.bouncy);
    _check.open(t);
  }

  void _reset(double t) {
    _check.leave(t);
    _flight.snap(t, 0);
  }
}
// #enddocregion motion

class const SendButton({super.key}) extends StatefulWidget {
  @override
  State<SendButton> createState() => _SendButtonState();
}

class _SendButtonState() extends State<SendButton> {
  final _motion = SendMotion();
  late final _swell = _motion.select((m) => m.swell);
  late final _planePlace = _motion.select(
    (m) => Offset(90 * m.flight, -70 * m.flight),
  );
  late final _planeOpacity = _motion.select(
    (m) => ((1 - 1.4 * m.flight) * (1 - m.check)).clamp(0.0, 1.0),
  );
  late final _checkScale = _motion.select(
    (m) => lerpDouble(0.4, 1, m.check)!,
  );
  late final _checkOpacity = _motion.select((m) => m.check.clamp(0.0, 1.0));

  late final _interactions = [PressInteraction(onTap: _motion.send)];

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _motion,
    child: InputRegion(
      interactions: _interactions,
      semantics: const SemanticsProperties(label: 'Send', button: true),
      child: MotionTransition(
        scale: _swell,
        child: GlassSurface(
          glass: const Glass.regular(tint: Color(0xFF0A84FF)),
          child: SizedBox.square(
            dimension: 96,
            child: Stack(
              alignment: Alignment.center,
              children: [
                MotionTransition(
                  offset: _planePlace,
                  opacity: _planeOpacity,
                  child: const Icon(
                    CupertinoIcons.paperplane_fill,
                    size: 40,
                    color: Color(0xFFFFFFFF),
                  ),
                ),
                MotionTransition(
                  scale: _checkScale,
                  opacity: _checkOpacity,
                  child: const Icon(
                    CupertinoIcons.checkmark_alt,
                    size: 48,
                    color: Color(0xFFFFFFFF),
                  ),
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

const demo = Demo(child: SendButton(), backdrop: Backdrop.alpine, zoom: 1.5);
