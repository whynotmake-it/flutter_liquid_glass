import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PackingList({super.key}) extends StatefulWidget {
  @override
  State<PackingList> createState() => _PackingListState();
}

class _PackingListState() extends State<PackingList> {
  static const _things = ['Passport', 'Charger', 'Rain jacket', 'Camera'];

  final _packed = <String>{};

  // #docregion look
  void _toggle(String thing) => withSpring(
    Spring.snappy,
    () => setState(() {
      if (!_packed.remove(thing)) _packed.add(thing);
    }),
  );

  @override
  Widget build(BuildContext context) => MotionLayout(
    layoutBuilder: (context, rows) => Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: rows,
    ),
    children: [
      for (final packed in const [false, true])
        for (final thing in _things)
          if (_packed.contains(thing) == packed)
            _Row(
              thing,
              key: ValueKey(thing),
              packed: packed,
              onTap: () => _toggle(thing),
            ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

class const _Row(
  final String thing, {
  required final bool packed,
  required final VoidCallback onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 250,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: resolved(GlassColors.secondarySystemGroupedBackground),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          spacing: 12,
          children: [
            Icon(
              packed
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              size: 22,
              color: resolved(
                packed ? GlassColors.systemGreen : GlassColors.tertiaryLabel,
              ),
            ),
            Text(
              thing,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: resolved(
                  packed ? GlassColors.secondaryLabel : GlassColors.label,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const demo = Demo(
  child: PackingList(),
  height: 400,
  zoom: 1.6,
);
