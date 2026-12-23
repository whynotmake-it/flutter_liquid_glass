import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/day_track.dart';
import 'package:flutter/widgets.dart';

/// One choice of a [ModeSelector]: its icon, its name and the color the lens
/// takes over it.
class const Mode(
  final IconData icon,
  final String title,
  final Color color,
) {}

/// A selector of an app's own: tall tiles of an icon over a name, and a lens
/// that changes color on its way from one to the next.
///
/// `RawGlassSelector` brings the drag, the lift, the keys and the semantics;
/// the layout's metrics make it twice a segmented control's height.
class const ModeSelector({
  required final List<Mode> modes,
  required final int selected,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 68,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final resting = GlassDynamicColor.resolve(GlassColors.label, context);
    return RawGlassSelector(
      itemCount: modes.length,
      selectedIndex: selected,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      itemLabels: [for (final mode in modes) mode.title],
      layout: SegmentedSelectorLayout(
        metrics: GlassSegmentedMetrics(height: height, inset: 4, padding: 8),
      ),
      itemBuilder: (context, item) {
        final mode = modes[item.index];
        final color = item.states.contains(WidgetState.selected)
            ? const Color(0xFFFFFFFF)
            : resting;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(mode.icon, size: height * 0.34, color: color),
            if (height >= 60) ...[
              const SizedBox(height: 3),
              Text(
                mode.title,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        );
      },
      builder: (context, details) => LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            Positioned.fill(child: GlassSelectorBody(details: details)),
            details.items(
              lens: GlassSurface.live(
                role: GlassRole.lens,
                lensContent: details.lensContent,
                frame: MotionSelection(() {
                  final lens = details.lens.value;
                  return lens.copyWith(
                    tint: colorAlong(
                      [for (final mode in modes) mode.color],
                      lensPosition(
                        lens,
                        box.biggest,
                        modes.length,
                        direction,
                      ),
                    ),
                  );
                }),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
