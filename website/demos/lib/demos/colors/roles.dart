import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/colors/_hex.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Roles({super.key}) extends StatelessWidget {
  static const _labels = {
    'label': GlassColors.label,
    'secondaryLabel': GlassColors.secondaryLabel,
    'tertiaryLabel': GlassColors.tertiaryLabel,
    'quaternaryLabel': GlassColors.quaternaryLabel,
    'placeholderText': GlassColors.placeholderText,
    'link': GlassColors.link,
  };

  static const _surfaces = {
    'systemFill': GlassColors.systemFill,
    'secondarySystemFill': GlassColors.secondarySystemFill,
    'tertiarySystemFill': GlassColors.tertiarySystemFill,
    'quaternarySystemFill': GlassColors.quaternarySystemFill,
    'separator': GlassColors.separator,
    'opaqueSeparator': GlassColors.opaqueSeparator,
    'systemBackground': GlassColors.systemBackground,
    'secondarySystemBackground': GlassColors.secondarySystemBackground,
    'tertiarySystemBackground': GlassColors.tertiarySystemBackground,
    'systemGroupedBackground': GlassColors.systemGroupedBackground,
    'secondarySystemGroupedBackground':
        GlassColors.secondarySystemGroupedBackground,
    'tertiarySystemGroupedBackground':
        GlassColors.tertiarySystemGroupedBackground,
  };

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Wrap(
        spacing: 16,
        runSpacing: 16,
        alignment: WrapAlignment.center,
        children: [
          for (final brightness in Brightness.values.reversed)
            GlassTraitsOverride(
              data: GlassTraitsOverrideData(brightness: brightness),
              child: const RoleCard(_labels, _surfaces),
            ),
        ],
      ),
    ],
  );
}
// #enddocregion

class const RoleCard(
  final Map<String, Color> labels,
  final Map<String, Color> surfaces, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    Widget row(String name, Color color, Widget? swatch) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        spacing: 10,
        children: [
          ?swatch,
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              style: TextStyle(
                fontSize: swatch == null ? 17 : 12,
                color: resolved(swatch == null ? color : GlassColors.label),
              ),
            ),
          ),
          Text(
            hexOf(resolved(color)),
            style: TextStyle(
              fontSize: 11,
              color: resolved(GlassColors.secondaryLabel),
            ),
          ),
        ],
      ),
    );
    return Container(
      width: 356,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: ShapeDecoration(
        color: resolved(GlassColors.systemBackground),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: resolved(GlassColors.separator)),
        ),
      ),
      child: Column(
        children: [
          for (final MapEntry(key: name, value: color) in labels.entries)
            row(name, color, null),
          const SizedBox(height: 8),
          for (final MapEntry(key: name, value: color) in surfaces.entries)
            row(
              name,
              color,
              Container(
                width: 36,
                height: 26,
                decoration: ShapeDecoration(
                  color: resolved(color),
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(9),
                    side: BorderSide(
                      width: 0.5,
                      color: resolved(GlassColors.separator),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const demo = Demo(child: Roles(), padding: EdgeInsets.zero, height: 690);
