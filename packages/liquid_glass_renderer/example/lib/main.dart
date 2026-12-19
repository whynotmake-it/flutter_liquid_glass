import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Optional: glass then reads copies of what lies under it and nearby glass
  // shares one read, which costs the GPU far less than reading the screen.
  installLiquidGlassComposer();
  // So the first glass is real glass, not fake glass while shaders load.
  await precacheLiquidGlass();
  runApp(const GlassExample());
}

/// A title of glass, and two drops of a blend group that melt into one when
/// the right one is dragged onto the left one, over a list that scrolls.
class GlassExample extends StatelessWidget {
  const GlassExample({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF007AFF),
    textStyle: const TextStyle(fontSize: 20, color: Color(0xFF000000)),
    builder: (context, _) => Stack(
      children: [
        ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 120),
          itemBuilder: (context, index) => Container(
            height: 88,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            alignment: Alignment.center,
            color: Color([0xFFFFD60A, 0xFF64D2FF, 0xFFFF6482][index % 3]),
            child: Text('Row $index'),
          ),
        ),
        const Positioned.fill(child: LiquidGlassLayer(child: _Glass())),
      ],
    ),
  );
}

class _Glass extends StatefulWidget {
  const _Glass();

  @override
  State<_Glass> createState() => _GlassState();
}

class _GlassState extends State<_Glass> {
  var _dragged = const Offset(56, 0);

  Widget _drop(Offset center, [GestureDragUpdateCallback? onDrag]) =>
      Positioned.fromRect(
        rect: Rect.fromCircle(center: center, radius: 36),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: onDrag,
          child: const LiquidGlass(shape: LiquidOval(), child: SizedBox()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final center = MediaQuery.sizeOf(context).center(const Offset(0, 140));
    return Stack(
      children: [
        const Align(
          alignment: Alignment(0, -0.8),
          child: LiquidGlass(
            shape: LiquidRoundedSuperellipse(radius: 28),
            child: Padding(padding: EdgeInsets.all(18), child: Text('Glass')),
          ),
        ),
        LiquidGlassBlendGroup(
          child: Stack(
            children: [
              _drop(center - const Offset(56, 0)),
              _drop(
                center + _dragged,
                (details) => setState(() => _dragged += details.delta),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
