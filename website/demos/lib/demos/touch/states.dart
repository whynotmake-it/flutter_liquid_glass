import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Seats({super.key}) extends StatelessWidget {
  static const _shape = LiquidRoundedSuperellipse(radius: 14);

  // #docregion look
  Widget _seat(BuildContext context, String name, Set<WidgetState> states) {
    final colors = GlassTheme.colorsOf(context);
    return GlassHighlightPaint.held(
      heldStates: states,
      shape: _shape,
      pressColor: colors.label.withValues(alpha: 0.3),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: LiquidRoundedSuperellipse(
            radius: 14,
            side: BorderSide(color: colors.label.withValues(alpha: 0.35)),
          ),
        ),
        child: SizedBox.square(
          dimension: 64,
          child: Center(child: Text(name)),
        ),
      ),
    );
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 34),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          for (final (name, state, states) in const [
            ('7A', 'Rest', <WidgetState>{}),
            ('7B', 'Hovered', {WidgetState.hovered}),
            ('7C', 'Pressed', {WidgetState.pressed}),
            ('7D', 'Focused', {WidgetState.focused}),
          ])
            Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                _seat(context, name, states),
                Text(state, style: const TextStyle(fontSize: 12)),
              ],
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Seats(),
  backdrop: Backdrop.dunes,
  height: 300,
  zoom: 1.6,
  narrowest: 400,
);
