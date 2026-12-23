import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SideBySide({super.key}) extends StatefulWidget {
  @override
  State<SideBySide> createState() => _SideBySideState();
}

class _SideBySideState() extends State<SideBySide> {
  static const _renderers = {
    'Liquid': LiquidGlassRenderer(),
    'Fake': FakeGlassRenderer(),
    'Flat': FlatGlassRenderer(),
    'Adaptive': AdaptiveGlassRenderer(),
  };

  final _pan = ValueNotifier<double>(0);

  @override
  void dispose() {
    _pan.dispose();
    super.dispose();
  }

  @override
  // #docregion look
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragUpdate: (drag) => _pan.value += drag.delta.dx / 140,
    child: Row(
      spacing: 12,
      children: [
        for (final MapEntry(key: name, value: renderer) in _renderers.entries)
          GlassRendererScope(
            renderer: renderer,
            child: PlayerCard(name, pan: _pan),
          ),
      ],
    ),
  );
  // #enddocregion look
}
// #enddocregion

class const PlayerCard(
  final String name, {
  required final ValueNotifier<double> pan,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(24),
    child: SizedBox(
      width: 140,
      height: 200,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ValueListenableBuilder(
            valueListenable: pan,
            builder: (context, pan, _) => Image(
              image: Photo.city.image,
              fit: BoxFit.cover,
              alignment: Alignment((-pan).clamp(-1.0, 1.0), 0),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GlassSurface(
                shape: const LiquidOval(),
                child: SizedBox.square(
                  dimension: 84,
                  child: Icon(
                    CupertinoIcons.play_fill,
                    size: 34,
                    color: GlassTheme.colorsOf(context).label,
                  ),
                ),
              ),
              GlassSurface(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  child: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: SideBySide()),
  height: 320,
  zoom: 1.15,
);
