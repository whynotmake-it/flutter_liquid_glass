import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
// #docregion look
final class const HouseRenderer(final Color tint) extends LiquidGlassRenderer {
  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) {
    if (details.role != GlassRole.control || details.glass.tint != null) {
      return super.buildSurface(context, details);
    }
    return super.buildSurface(
      context,
      GlassSurfaceDetails(
        role: details.role,
        glass: Glass.clear(tint: tint),
        frame: details.frame,
        lens: details.lens,
        states: details.states,
        focusColor: details.focusColor,
        hoverColor: details.hoverColor,
        lensContent: details.lensContent,
        child: details.child,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HouseRenderer && other.tint == tint;

  @override
  int get hashCode => tint.hashCode;
}
// #enddocregion look

class const Rooms({super.key}) extends StatelessWidget {
  static const _gold = Color(0x66FFC24A);

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 18,
    children: [
      _Buttons(),
      GlassRendererScope(renderer: HouseRenderer(_gold), child: _Buttons()),
    ],
  );
}

class const _Buttons() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      GlassButton(
        onPressed: () {},
        semanticLabel: 'Shuffle',
        child: const Icon(CupertinoIcons.shuffle),
      ),
      GlassButton(onPressed: () {}, child: const Text('Play all')),
      GlassButton(
        onPressed: () {},
        semanticLabel: 'Save',
        child: const Icon(CupertinoIcons.heart),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Rooms(),
  backdrop: Backdrop.city,
  brightness: Brightness.dark,
  height: 340,
  zoom: 2.2,
);
