import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Lights({super.key}) extends StatefulWidget {
  @override
  State<Lights> createState() => _LightsState();
}

class _LightsState() extends State<Lights> {
  static const _rooms = ['Kitchen', 'Hall', 'Studio', 'Porch'];
  static const _lamp = Color(0xFFFFC93C);
  final _lit = {'Studio'};

  void _press(String room) => setState(
    () => _lit.contains(room) ? _lit.remove(room) : _lit.add(room),
  );

  // #docregion look
  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 34),
    child: GlassMaterialScope(
      glass: const AlwaysStoppedAnimation(1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: 272,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _rooms.map(_cell).toList(),
          ),
        ),
      ),
    ),
  );

  Widget _cell(String room) {
    final lit = _lit.contains(room);
    return GestureDetector(
      onTap: () => _press(room),
      child: GlassClip(
        shape: const LiquidRoundedSuperellipse(radius: 22),
        child: lit
            ? ColoredBox(color: _lamp, child: _label(room, _onLamp))
            : GlassVibrantFill(
                color: GlassColors.secondarySystemBackground.resolveFrom(
                  context,
                ),
                vibrancy: const GlassVibrancy(light: -26, dark: 34),
                child: _label(room, GlassTheme.colorsOf(context).label),
              ),
      ),
    );
  }
  // #enddocregion look

  static const _onLamp = Color(0xFF000000);

  Widget _label(String room, Color color) => SizedBox(
    width: 131,
    height: 72,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        Icon(
          _lit.contains(room)
              ? CupertinoIcons.lightbulb_fill
              : CupertinoIcons.lightbulb,
          size: 20,
          color: color,
        ),
        Text(
          room,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Lights(),
  backdrop: Backdrop.bloom,
  height: 420,
  zoom: 1.8,
);
