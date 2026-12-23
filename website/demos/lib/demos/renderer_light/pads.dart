import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const DrumPad(final String name, {super.key}) extends StatefulWidget {
  @override
  State<DrumPad> createState() => _DrumPadState();
}

class _DrumPadState()
    extends State<DrumPad>
    with SingleTickerProviderStateMixin {
  static const _shape = LiquidRoundedSuperellipse(radius: 36);

  final _frame = ValueNotifier(const LiquidGlassShapeFrame(shape: _shape));
  late final AnimationController _touch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 600),
  )..addListener(_light);
  var _finger = Offset.zero;

  void _light() => _frame.value = LiquidGlassShapeFrame(
    shape: _shape,
    glow: LiquidGlassGlow(
      center: _finger,
      sigma: 44,
      gain: 0.9 * _touch.value,
      wash: 0.08 * _touch.value,
    ),
  );

  void _follow(PointerEvent event) {
    _finger = event.localPosition;
    _light();
  }

  @override
  void dispose() {
    _touch.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) {
      _follow(event);
      _touch.forward();
    },
    onPointerMove: _follow,
    onPointerUp: (_) => _touch.reverse(),
    onPointerCancel: (_) => _touch.reverse(),
    child: LiquidGlass.live(
      frame: _frame,
      child: SizedBox.square(
        dimension: 150,
        child: Center(
          child: Text(
            widget.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Color(0xFFFFFFFF),
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

class const DrumPads({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassLayer(
    child: Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        DrumPad('Kick'),
        DrumPad('Snare'),
        DrumPad('Hat'),
        DrumPad('Clap'),
      ],
    ),
  );
}

const demo = Demo(
  child: DrumPads(),
  backdrop: Backdrop.city,
  height: 300,
  brightness: Brightness.dark,
);
