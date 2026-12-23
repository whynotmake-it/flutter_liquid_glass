import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Reactions({super.key}) extends StatefulWidget {
  @override
  State<Reactions> createState() => _ReactionsState();
}

class _ReactionsState() extends State<Reactions> {
  static const _icons = [
    (CupertinoIcons.heart_fill, Color(0xFFFF375F)),
    (CupertinoIcons.hand_thumbsup_fill, Color(0xFF0A84FF)),
    (CupertinoIcons.star_fill, Color(0xFFFFB800)),
    (CupertinoIcons.flame_fill, Color(0xFFFF6A00)),
    (CupertinoIcons.bolt_fill, Color(0xFF8E5CFF)),
  ];

  // #docregion look
  static const _hidden = MotionPose(
    offset: Offset(0, 46),
    scale: 0.2,
    rotation: -0.9,
    blur: 8,
    opacity: 0,
  );

  final _presences = [
    for (final _ in _icons)
      Presence(
        openAnimation: const Spring(bounce: 0.45),
      ),
  ];

  late final _poses = [
    for (final presence in _presences)
      presence.select(
        (presence) => MotionPose.lerp(
          _hidden,
          MotionPose.identity,
          presence.progress,
        )!.wornUnder(presence.traits),
      ),
  ];
  var _open = false;

  void _toggle() {
    _open = !_open;
    final t = _presences.first.clock.now;
    for (final (i, presence) in _presences.indexed) {
      presence.turn(t, shown: _open, delay: _open ? i * 0.045 : 0);
    }
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 18,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          for (final (i, (icon, color)) in _icons.indexed)
            MotionTransition(
              pose: _poses[i],
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: SizedBox.square(
                  dimension: 46,
                  child: Icon(icon, size: 25, color: const Color(0xFFFFFFFF)),
                ),
              ),
            ),
        ],
      ),
      GlassButton(onPressed: _toggle, child: const Text('React')),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: Reactions()),
  backdrop: Backdrop.coast,
  height: 360,
  zoom: 2,
);
