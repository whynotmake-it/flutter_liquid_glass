import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/colors/_hex.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Accents({super.key}) extends StatelessWidget {
  static const _colors = {
    'systemBlue': GlassColors.systemBlue,
    'systemGreen': GlassColors.systemGreen,
    'systemRed': GlassColors.systemRed,
    'systemOrange': GlassColors.systemOrange,
    'systemYellow': GlassColors.systemYellow,
    'systemMint': GlassColors.systemMint,
    'systemTeal': GlassColors.systemTeal,
    'systemCyan': GlassColors.systemCyan,
    'systemIndigo': GlassColors.systemIndigo,
    'systemPurple': GlassColors.systemPurple,
    'systemPink': GlassColors.systemPink,
    'systemBrown': GlassColors.systemBrown,
    'systemGray': GlassColors.systemGray,
    'systemGray2': GlassColors.systemGray2,
    'systemGray3': GlassColors.systemGray3,
    'systemGray4': GlassColors.systemGray4,
    'systemGray5': GlassColors.systemGray5,
    'systemGray6': GlassColors.systemGray6,
  };

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Wrap(
        spacing: 14,
        runSpacing: 18,
        alignment: WrapAlignment.center,
        children: [
          for (final MapEntry(key: name, value: color) in _colors.entries)
            Swatch(name, color),
        ],
      ),
    ],
  );
}

class const Swatch(
  final String name,
  final GlassDynamicColor color, {
  super.key,
}) extends StatelessWidget {
  static const _cell = SizedBox(height: 40);

  List<(Color, Color)> get _pairs => [
    (color.color, color.darkColor),
    (color.highContrastColor, color.darkHighContrastColor),
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 106,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              for (final (light, dark) in _pairs)
                Row(
                  children: [
                    for (final color in [light, dark])
                      Expanded(
                        child: ColoredBox(color: color, child: _cell),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        GlassDefaultTextStyle(
          role: GlassTextRole.footnote,
          style: const TextStyle(fontWeight: FontWeight.w600),
          child: Text(name),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.caption2,
          style: TextStyle(color: GlassTheme.colorsOf(context).secondaryLabel),
          child: Column(
            children: [
              for (final (light, dark) in _pairs)
                Row(
                  children: [
                    for (final color in [light, dark])
                      Expanded(child: Text(hexOf(color))),
                  ],
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: Accents(), padding: EdgeInsets.zero, height: 480);
