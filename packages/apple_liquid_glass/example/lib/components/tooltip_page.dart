import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/plant_tag.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// Tooltips on the bench, for a mouse.
class const TooltipPage({super.key}) extends StatefulWidget {
  @override
  State<TooltipPage> createState() => _TooltipPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'A GlassTooltip around a control, as it ships.'),
  style('Style', 'GlassTooltipStyle: the panel, its text and the shortcut.'),
  parts(
    'Parts',
    'GlassTooltipStyle.builder: the wooden tag of a plant, its point toward '
        'the control.',
  ),
}

class _TooltipPageState() extends State<TooltipPage> {
  var _shortcut = true;
  var _enabled = true;

  static GlassTooltipStyle? _styleOf(_Level level) => switch (level) {
    _Level.ios => null,
    _Level.style => const GlassTooltipStyle(
      backgroundColor: Color(0xE62B2F4A),
      textStyle: TextStyle(
        color: Color(0xFFFFFFFF),
        fontWeight: FontWeight.w600,
      ),
      shortcutColor: Color(0xFF9DB4FF),
    ),
    _Level.parts => GlassTooltipStyle(
      builder: (context, details) => PlantTag(details: details),
    ),
  };

  void _reset() => setState(() {
    _shortcut = true;
    _enabled = true;
  });

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'GlassTooltip',
    summary:
        'A hint on a small panel under a control, once a mouse has rested on '
        'it half a second. A touch shows nothing.',
    ground: BenchGround.alpine,
    stageHeight: 170,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => FittedBox(
      fit: BoxFit.scaleDown,
      child: level == _Level.parts
          ? const PlantTag(
              details: GlassTooltipDetails(
                message: 'Fern',
                metrics: GlassTooltipMetrics(),
              ),
            )
          : SizedBox(
              width: 80,
              height: 30,
              child: CustomPaint(
                painter: _Picture(
                  level,
                  GlassDynamicColor.resolve(
                    GlassColors.secondaryLabel,
                    context,
                  ),
                ),
              ),
            ),
    ),
    builder: (context, level) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, message, keys) in const [
            (CupertinoIcons.square_pencil, 'New note', 'Cmd N'),
            (CupertinoIcons.share, 'Share', 'Cmd Shift S'),
            (CupertinoIcons.trash, 'Delete', 'Cmd Delete'),
          ]) ...[
            GlassTooltip(
              message: message,
              style: _styleOf(level),
              enabled: _enabled,
              shortcut: _shortcut ? Text(keys) : null,
              child: GlassButton(onPressed: () {}, child: Icon(icon)),
            ),
            const SizedBox(width: 12),
          ],
          GlassTooltip(
            message: 'Text style',
            style: _styleOf(level),
            enabled: _enabled,
            configurationAt: (position) {
              const names = ['Bold', 'Italic', 'Underline'];
              final column = (position.dx ~/ 44).clamp(0, 2);
              final rtl = Directionality.of(context) == TextDirection.rtl;
              return GlassTooltipConfiguration(
                names[rtl ? 2 - column : column],
                rect: Rect.fromLTWH(column * 44.0, 0, 44, 44),
              );
            },
            child: GlassSurface(
              child: SizedBox(
                width: 132,
                height: 44,
                child: Row(
                  children: [
                    for (final glyph in const [
                      CupertinoIcons.bold,
                      CupertinoIcons.italic,
                      CupertinoIcons.underline,
                    ])
                      Expanded(child: Icon(glyph)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    knobs: [
      BenchToggle(
        'Shortcut',
        icon: CupertinoIcons.command,
        semanticLabel: 'Shortcut after the message',
        value: _shortcut,
        onChanged: (on) => setState(() => _shortcut = on),
      ),
      BenchToggle(
        'Enabled',
        icon: CupertinoIcons.power,
        semanticLabel: 'Shows under a resting mouse',
        value: _enabled,
        onChanged: (on) => setState(() => _enabled = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It names the control',
        'A screen reader reads the message as the name of a button that '
            'shows a glyph alone, on a phone too.',
        icon: CupertinoIcons.speaker_2,
      ),
      BenchNote(
        'One control, many hints',
        'The three glyphs at the end are one widget: configurationAt gives '
            'each part of it a message and a place.',
        icon: CupertinoIcons.textformat,
      ),
    ],
  );
}

class const _Picture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dark = level == _Level.style;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
        Paint()
          ..color = dark
              ? const Color(0xE62B2F4A)
              : color.withValues(alpha: 0.28),
      )
      ..drawRect(
        Rect.fromLTWH(10, size.height / 2 - 2, 34, 4),
        Paint()..color = dark ? const Color(0xFFFFFFFF) : color,
      )
      ..drawRect(
        Rect.fromLTWH(52, size.height / 2 - 2, 18, 4),
        Paint()
          ..color = dark
              ? const Color(0xFF9DB4FF)
              : color.withValues(alpha: 0.5),
      );
  }

  @override
  bool shouldRepaint(_Picture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
