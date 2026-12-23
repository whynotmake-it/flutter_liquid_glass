import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Renderers({super.key}) extends StatelessWidget {
  static const _renderers = [
    ('Flat', FlatGlassRenderer()),
    ('Fake glass', FakeGlassRenderer()),
    ('Liquid glass', LiquidGlassRenderer()),
  ];

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (name, renderer) in _renderers)
        Expanded(
          child: GlassRendererScope(
            renderer: renderer,
            child: Stripes(child: Center(child: Controls(name))),
          ),
        ),
    ],
  );
}

class const Stripes({required final Widget child, super.key})
    extends StatelessWidget {
  static const _amber = Color(0xFFE39A2D);
  static const _cream = Color(0xFFF8E9C9);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        end: Alignment(-0.8, 0.12),
        colors: [_amber, _amber, _cream, _cream],
        stops: [0, 0.5, 0.5, 1],
        tileMode: TileMode.repeated,
      ),
    ),
    child: child,
  );
}

class const Controls(final String name, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      GlassButton(onPressed: () {}, child: const Text('Water')),
      GlassSurface(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(name),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Renderers(),
  frame: DemoFrame.bare,
  height: 300,
  zoom: 1.7,
);
