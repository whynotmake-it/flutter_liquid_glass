import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const PlayerPill({super.key}) extends StatefulWidget {
  @override
  State<PlayerPill> createState() => _PlayerPillState();
}

class _PlayerPillState()
    extends State<PlayerPill>
    with SingleTickerProviderStateMixin {
  static const _size = Size(260, 88);
  static const _shape = LiquidRoundedSuperellipse(radius: 44);

  final _frame = ValueNotifier(const LiquidGlassShapeFrame(shape: _shape));
  late final AnimationController _home = AnimationController.unbounded(
    vsync: this,
  )..addListener(() => _place(_from * _home.value));
  var _pull = Offset.zero;
  var _from = Offset.zero;

  void _place(Offset pull) {
    _pull = pull;
    final along = pull.dx.abs() / 1000;
    final across = pull.dy.abs() / 1000;
    _frame.value = LiquidGlassShapeFrame(
      shape: _shape,
      rect: pull * 0.6 & _size,
      scaleX: 1 + along - across,
      scaleY: 1 + across - along,
    );
  }

  void _letGo(DragEndDetails _) {
    _from = _pull;
    _home.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(bounce: 0.5),
        1,
        0,
        0,
      ),
    );
  }

  @override
  void dispose() {
    _home.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanDown: (_) => _home.stop(),
    onPanUpdate: (drag) => _place(_pull + drag.delta),
    onPanEnd: _letGo,
    child: LiquidGlassLayer(
      child: LiquidGlass.live(
        frame: _frame,
        child: SizedBox.fromSize(size: _size, child: const Transport()),
      ),
    ),
  );
}
// #enddocregion

class const Transport({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const IconTheme(
    data: IconThemeData(size: 34, color: Color(0xFFFFFFFF)),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Icon(CupertinoIcons.backward_fill),
        Icon(CupertinoIcons.play_fill, size: 42),
        Icon(CupertinoIcons.forward_fill),
      ],
    ),
  );
}

const demo = Demo(
  child: PlayerPill(),
  backdrop: Backdrop.aurora,
  height: 340,
  brightness: Brightness.dark,
);
