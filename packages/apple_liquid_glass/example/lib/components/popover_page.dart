import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// Popovers on the bench.
class const PopoverPage({super.key}) extends StatefulWidget {
  @override
  State<PopoverPage> createState() => _PopoverPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'showGlassPopover, as it ships.'),
  style('Style', 'GlassPopoverStyle: a tint in the glass and its own text.'),
}

enum _Sides() {
  any,
  aboveOrBelow,
  beside,
}

class _PopoverPageState() extends State<PopoverPage> {
  var _adapts = false;
  var _live = false;
  var _sides = _Sides.any;

  void _reset() => setState(() {
    _adapts = false;
    _live = false;
    _sides = _Sides.any;
  });

  Future<void> _show(BuildContext anchor, _Level level) =>
      showGlassPopover<void>(
        context: context,
        anchor: GlassAnchor.context(anchor),
        adaptation: _adapts
            ? const GlassPopoverAdaptation()
            : GlassPopoverAdaptation.none,
        modal: !_live,
        style: GlassPopoverStyle(
          backgroundColor: level == _Level.style
              ? const Color(0x4D2FA866)
              : null,
          textStyle: level == _Level.style
              ? const TextStyle(fontWeight: FontWeight.w600, height: 1.4)
              : null,
          margin: _live ? const EdgeInsets.symmetric(horizontal: 24) : null,
        ),
        permittedArrowDirections: switch (_sides) {
          _Sides.any => GlassPopoverArrowDirection.any,
          _Sides.aboveOrBelow => const {
            GlassPopoverArrowDirection.up,
            GlassPopoverArrowDirection.down,
          },
          _Sides.beside => const {
            GlassPopoverArrowDirection.left,
            GlassPopoverArrowDirection.right,
          },
        },
        // A popover squeezed into the room beside its source keeps the height
        // its content asked for, as UIKit's does, so the content scrolls there.
        builder: (context) => SizedBox(
          width: 270,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              const GlassDefaultTextStyle(
                role: GlassTextRole.headline,
                child: Text('Light'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Bright, but out of the noon sun. It grew out of the button '
                'and goes back into it.',
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: GlassButton.prominent(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'showGlassPopover',
    summary:
        'A bubble of glass that grows out of what it is about, points at it '
        'and fits its arrow to the room there is.',
    ground: BenchGround.alpine,
    stageHeight: 190,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 60,
      height: 50,
      child: CustomPaint(
        painter: _Picture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final name in const ['From here', 'Or here'])
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Builder(
                    builder: (anchor) => GlassButton(
                      onPressed: () => unawaited(_show(anchor, level)),
                      child: Text(name),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        Builder(
          builder: (anchor) => GlassButton(
            onPressed: () => unawaited(_show(anchor, level)),
            semanticLabel: 'From the middle',
            child: const Icon(CupertinoIcons.info),
          ),
        ),
      ],
    ),
    knobs: [
      BenchChoice<_Sides>(
        'Arrow on',
        value: _sides,
        options: const {
          _Sides.any: 'Any side',
          _Sides.aboveOrBelow: 'Up or down',
          _Sides.beside: 'Beside',
        },
        onChanged: (sides) => setState(() => _sides = sides),
      ),
      BenchToggle(
        'Sheet',
        icon: CupertinoIcons.rectangle_dock,
        semanticLabel: 'Becomes a sheet on a phone',
        value: _adapts,
        onChanged: (on) => setState(() => _adapts = on),
      ),
      BenchToggle(
        'Page live',
        icon: CupertinoIcons.hand_point_right,
        semanticLabel: 'Page stays live, 24 in from the sides',
        value: _live,
        onChanged: (on) => setState(() => _live = on),
      ),
    ],
    notes: const [
      BenchNote(
        'One body with its arrow',
        'The glass runs through the arrow without a seam, and the popover '
            "grows out of the arrow's tip and goes back into it.",
        icon: CupertinoIcons.bubble_left,
      ),
      BenchNote(
        'It finds the room',
        'It stands where most of it fits, and is squeezed beside its source '
            'where no side holds it whole: its content scrolls there.',
        icon: CupertinoIcons.arrow_up_left_arrow_down_right,
      ),
    ],
  );
}

class const _Picture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = level == _Level.style
          ? const Color(0x992FA866)
          : color.withValues(alpha: 0.4);
    final middle = size.width / 2;
    canvas.drawPath(
      Path()
        ..addRRect(
          RRect.fromLTRBR(0, 8, size.width, 40, const Radius.circular(9)),
        )
        ..addPolygon([
          Offset(middle - 7, 39),
          Offset(middle, 47),
          Offset(middle + 7, 39),
        ], true),
      fill,
    );
    final line = Paint()..color = color;
    canvas
      ..drawRect(const Rect.fromLTWH(9, 16, 24, 4), line)
      ..drawRect(
        Rect.fromLTWH(9, 26, size.width - 18, 3),
        Paint()..color = color.withValues(alpha: 0.6),
      );
  }

  @override
  bool shouldRepaint(_Picture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
