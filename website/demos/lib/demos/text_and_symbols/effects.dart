import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const EffectBoard({super.key}) extends StatefulWidget {
  @override
  State<EffectBoard> createState() => _EffectBoardState();
}

class _EffectBoardState() extends State<EffectBoard> {
  static const _effects = <(IconData, String, SymbolEffect)>[
    (CupertinoIcons.heart_fill, 'Bounce', BounceSymbolEffect()),
    (CupertinoIcons.bell_fill, 'Wiggle', WiggleSymbolEffect()),
    (CupertinoIcons.arrow_2_circlepath, 'Rotate', RotateSymbolEffect()),
    (CupertinoIcons.flame_fill, 'Breathe', BreatheSymbolEffect()),
    (CupertinoIcons.dot_radiowaves_left_right, 'Pulse', PulseSymbolEffect()),
    (CupertinoIcons.star_fill, 'Scale', ScaleSymbolEffect()),
  ];

  // #docregion look
  final _motions = [for (final _ in _effects) SymbolEffectMotion()];
  final _held = <int>{};

  void _play(int i) {
    final motion = _motions[i];
    final t = motion.clock.now;
    final effect = _effects[i].$3;
    final endless = switch (effect) {
      BreatheSymbolEffect() || PulseSymbolEffect() => true,
      ScaleSymbolEffect() => true,
      _ => false,
    };
    if (endless && !_held.add(i)) {
      _held.remove(i);
      motion.removeAll(t);
    } else {
      motion.add(t, effect);
    }
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 14,
    runSpacing: 14,
    children: [
      for (final (i, (icon, name, _)) in _effects.indexed)
        GestureDetector(
          onTap: () => _play(i),
          child: _Tile(
            name,
            symbol: MotionSymbol(
              motion: _motions[i],
              child: Icon(icon, size: 34, color: const Color(0xFFFFFFFF)),
            ),
          ),
        ),
    ],
  );
}
// #enddocregion

class const _Tile(final String name, {required final Widget symbol})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    spacing: 6,
    children: [
      Container(
        width: 96,
        height: 78,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF0B6B5A),
          borderRadius: BorderRadius.circular(20),
        ),
        child: symbol,
      ),
      Text(
        name,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ],
  );
}

const demo = Demo(
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(width: 330, child: EffectBoard()),
  ),
  height: 460,
  zoom: 1.75,
);
