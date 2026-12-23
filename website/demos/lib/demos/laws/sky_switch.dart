import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion input
class SkyInput(final SwitchMotion motion) extends PressInteraction {
  @override
  Set<Axis> get dragAxes => const {Axis.vertical};

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case ActivateInput():
        motion.setValue(input.time, value: !motion.value);
        return InteractionUpdate.activated(input);
      case PointerDownInput() when accepts(input):
        motion.pointerDown(input.time, -input.position.dy);
      case PointerMoveInput() when input.pointer == pointer:
        motion.pointerMove(input.time, -input.position.dy);
      case PointerUpInput() when input.pointer == pointer:
        motion.pointerUp(input.time, -input.position.dy);
      case PointerCancelInput() when input.pointer == pointer:
        motion.pointerCancel(input.time);
      default:
    }
    return super.handle(input);
  }
}
// #enddocregion input

class const SkySwitch(final SwitchMotion motion, {super.key})
    extends StatefulWidget {
  static const metrics = GlassSwitchMetrics(
    trackSize: Size(150, 68),
    inset: 5,
    thumbSize: Size.square(58),
    liftedThumbSize: Size.square(84),
  );

  @override
  State<SkySwitch> createState() => _SkySwitchState();
}

class _SkySwitchState() extends State<SkySwitch> {
  static const _night = [Color(0xFF070B24), Color(0xFF3A3F8F)];
  static const _day = [Color(0xFF1479E8), Color(0xFFA9DEFF)];

  late final _interactions = [SkyInput(widget.motion)];
  late final _isDay = widget.motion.select((motion) => motion.value);
  late final _light = widget.motion.select((motion) => motion.color);

  // #docregion frame
  late final _sun = widget.motion.select((motion) {
    final SwitchMotion(:metrics, :lens, :now) = motion;
    final size = lens.size(now);
    final along = metrics.inset + metrics.thumbSize.width / 2 + motion.thumb;
    return GlassFrame(
      shape: const LiquidOval(),
      rect: Rect.fromCenter(
        center: Offset(
          metrics.trackSize.height / 2,
          metrics.trackSize.width - along,
        ),
        width: size.height * lens.scaleY(now),
        height: size.width * lens.scaleX(now),
      ),
      lift: lens.progress(now).clamp(0.0, 1.0),
    );
  });
  // #enddocregion frame

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: ValueListenableBuilder(
      valueListenable: _isDay,
      builder: (context, isDay, child) => InputRegion(
        interactions: _interactions,
        semantics: SemanticsProperties(label: 'Daylight', toggled: isDay),
        child: child!,
      ),
      child: SizedBox.fromSize(
        size: SkySwitch.metrics.trackSize.flipped,
        child: ValueListenableBuilder(
          valueListenable: _light,
          builder: (context, light, _) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  for (final i in [0, 1])
                    Color.lerp(_night[i], _day[i], light)!,
                ],
              ),
              borderRadius: BorderRadius.circular(34),
            ),
            child: GlassSurface.live(
              role: GlassRole.lens,
              frame: _sun,
              child: Center(
                child: Icon(
                  light > 0.5
                      ? CupertinoIcons.sun_max_fill
                      : CupertinoIcons.moon_fill,
                  size: 28,
                  color: light > 0.5
                      ? const Color(0xFFFF9500)
                      : const Color(0xFF3A3F8F),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

class const SkyDemo({super.key}) extends StatefulWidget {
  @override
  State<SkyDemo> createState() => _SkyDemoState();
}

class _SkyDemoState() extends State<SkyDemo> {
  final _motion = SwitchMotion(value: false, metrics: SkySwitch.metrics);

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      lines: [
        Line('Thumb', GlassColors.systemBlue, () {
          return _motion.thumb / _motion.travel;
        }),
        Line('Glass', GlassColors.systemPink, () {
          return _motion.lens.progress(_motion.now);
        }),
        Line('Color', GlassColors.systemOrange, () => _motion.color),
      ],
    ),
    child: SkySwitch(_motion),
  );
}

const demo = Demo(
  child: SkyDemo(),
  frame: DemoFrame.bare,
  height: 380,
  zoom: 1.35,
);
