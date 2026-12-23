import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Reactions({super.key}) extends StatefulWidget {
  @override
  State<Reactions> createState() => _ReactionsState();
}

class _ReactionsState() extends State<Reactions> {
  static const _icons = [
    CupertinoIcons.heart_fill,
    CupertinoIcons.hand_thumbsup_fill,
    CupertinoIcons.star_fill,
    CupertinoIcons.flame_fill,
    CupertinoIcons.sun_max_fill,
  ];

  final _bar = Presence(openAnimation: Spring.bouncy);
  late final _scale = _bar.select((bar) => 0.6 + 0.4 * bar.progress);
  late final _opacity = _bar.select((bar) => bar.opacity);
  final _zones = InputZonesController<IconData>();
  var _picked = CupertinoIcons.heart;

  // #docregion hold
  final _port = InputPort();
  late final List<Interaction> _hold = [
    LongPressInteraction(
      duration: 0.3,
      onStart: _bar.open,
    ).sequenced(_port.forward),
  ];
  // #enddocregion hold

  void _pick(IconData icon) => setState(() => _picked = icon);

  @override
  void dispose() {
    _zones.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _bar,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        _buildBar(),
        InputRegion(
          interactions: _hold,
          semantics: const SemanticsProperties(label: 'React'),
          child: GlassSurface(
            child: SizedBox.square(dimension: 56, child: Icon(_picked)),
          ),
        ),
      ],
    ),
  );

  // #docregion bar
  Widget _buildBar() => InputZones<IconData>(
    port: _port,
    slides: true,
    interactions: [
      FollowInteraction(CloseOnLift(_bar.leave), role: .observer),
    ],
    zones: [
      for (final icon in _icons)
        InputZone(
          id: icon,
          interactions: [PressInteraction(onTap: (t) => _pick(icon))],
        ),
    ],
    frames: _bar.progressListenable,
    frameOf: (icon) => InputZoneFrame(
      Rect.fromLTWH(6 + 48.0 * _icons.indexOf(icon), 6, 48, 48),
      opacity: _bar.opacity,
    ),
    controller: _zones,
    child: MotionTransition(
      scale: _scale,
      opacity: _opacity,
      alignment: Alignment.bottomCenter,
      child: GlassSurface(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final icon in _icons)
                SizedBox.square(
                  dimension: 48,
                  child: _zones.withStates(
                    icon,
                    (context, states) => AnimatedScale(
                      scale: states.contains(WidgetState.pressed) ? 1.5 : 1,
                      duration: const Duration(milliseconds: 120),
                      child: Icon(icon),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  // #enddocregion bar
}

class CloseOnLift(final void Function(double t) close) extends PointerFollower {
  @override
  void down(PointerDownInput input) {}

  @override
  void move(PointerMoveInput input) {}

  @override
  void up(PointerUpInput input) => close(input.time);

  @override
  void cancel(PointerCancelInput input) => close(input.time);
}
// #enddocregion

const demo = Demo(
  child: Reactions(),
  backdrop: Backdrop.coast,
  height: 340,
  zoom: 1.5,
);
