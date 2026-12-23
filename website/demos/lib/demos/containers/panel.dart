import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const KitchenTimer({super.key}) extends StatefulWidget {
  @override
  State<KitchenTimer> createState() => _KitchenTimerState();
}

class _KitchenTimerState() extends State<KitchenTimer> {
  static const _green = Color(0xE62FA866);
  var _open = false;

  void _toggle() => setState(() => _open = !_open);

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassContainer(
    spacing: 20,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        GlassIsland(
          id: #timers,
          shape: LiquidRoundedSuperellipse(radius: _open ? 32 : 26),
          interactive: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: _open ? const _Timers() : const _Next(),
          ),
        ),
        if (_open)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              _button(#add, 'Add one', onTap: _toggle),
              _button(#done, 'Done', tint: _green, onTap: _toggle),
            ],
          ),
      ],
    ),
  );

  Widget _button(
    Object id,
    String label, {
    required VoidCallback onTap,
    Color? tint,
  }) => GlassIsland(
    id: id,
    interactive: true,
    glass: Glass.regular(tint: tint),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 144,
        height: 48,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: tint == null ? null : const Color(0xFFFFFFFF),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    ),
  );
  // #enddocregion look
}

class const _Next() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 172,
    height: 52,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        Icon(CupertinoIcons.timer, size: 20),
        Text('Rice', style: TextStyle(fontWeight: FontWeight.w600)),
        Text('8:24', style: _digits),
      ],
    ),
  );
}

class const _Timers() extends StatelessWidget {
  static const _running = [
    ('Rice', '8:24', 0.52),
    ('Roast squash', '21:07', 0.3),
    ('Tea', '1:48', 0.6),
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    height: 156,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final (name, left, done) in _running)
            Row(
              spacing: 12,
              children: [
                Expanded(child: Text(name)),
                SizedBox(width: 56, child: _Bar(done)),
                SizedBox(
                  width: 56,
                  child: Text(left, style: _digits, textAlign: TextAlign.end),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

class const _Bar(final double done) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 6,
    decoration: ShapeDecoration(
      color: GlassTheme.colorsOf(context).label.withValues(alpha: 0.16),
      shape: const StadiumBorder(),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: done,
      child: const DecoratedBox(
        decoration: ShapeDecoration(
          color: Color(0xFFFF8A00),
          shape: StadiumBorder(),
        ),
        child: SizedBox.expand(),
      ),
    ),
  );
}

const _digits = TextStyle(
  fontWeight: FontWeight.w600,
  fontFeatures: [FontFeature.tabularFigures()],
);
// #enddocregion

const demo = Demo(
  child: KitchenTimer(),
  backdrop: Backdrop.bloom,
  height: 460,
  zoom: 1.7,
);
