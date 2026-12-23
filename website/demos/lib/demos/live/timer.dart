import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

// #docregion
class const KitchenTimer({super.key}) extends StatefulWidget {
  @override
  State<KitchenTimer> createState() => _KitchenTimerState();
}

class _KitchenTimerState()
    extends State<KitchenTimer>
    with SingleTickerProviderStateMixin {
  // #docregion look
  static const _open = Size(320, 200);
  static const _closed = Rect.fromLTWH(92, 74, 136, 52);

  late final _frame = ValueNotifier(_frameAt(0));
  late final AnimationController _openness = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..addListener(() => _frame.value = _frameAt(_openness.value));

  LiquidGlassShapeFrame _frameAt(double value) {
    final t = Curves.easeInOutCubicEmphasized.transform(value);
    return LiquidGlassShapeFrame(
      shape: LiquidRoundedSuperellipse(radius: 26 + 18 * t),
      rect: Rect.lerp(_closed, Offset.zero & _open, t),
    );
  }
  // #enddocregion look

  @override
  void dispose() {
    _openness.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => _openness.toggle(),
    child: LiquidGlassLayer(
      child: LiquidGlass.live(
        frame: _frame,
        child: SizedBox.fromSize(
          size: _open,
          child: TimerFace(openness: _openness),
        ),
      ),
    ),
  );
}
// #enddocregion

class const TimerFace({super.key, required final Animation<double> openness})
    extends StatelessWidget {
  static const _ink = Color(0xFF1C2A26);

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      const Text(
        '12:40',
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w600,
          color: _ink,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      Positioned.fill(
        child: FadeTransition(
          opacity: openness,
          child: const Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rye bread, second proof',
                  style: TextStyle(fontSize: 17, color: _ink),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Icon(CupertinoIcons.minus, color: _ink),
                    Icon(CupertinoIcons.pause_fill, color: _ink),
                    Icon(CupertinoIcons.plus, color: _ink),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

const demo = Demo(
  child: KitchenTimer(),
  backdrop: Backdrop.bloom,
  height: 300,
  brightness: Brightness.light,
);
