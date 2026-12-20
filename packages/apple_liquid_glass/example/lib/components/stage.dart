import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:flutter/widgets.dart';

/// Where a component stands to be looked at: a photo, for glass to have
/// something under it, or a card of the page's grouped color.
class const Stage({
  required final Widget child,
  final Wallpaper? backdrop,
  final double? height = 190,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(28),
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: height ?? 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: switch (backdrop) {
              final photo? => Image(image: photo.image, fit: BoxFit.cover),
              null => ColoredBox(
                color: GlassDynamicColor.resolve(
                  GlassColors.secondarySystemGroupedBackground,
                  context,
                ),
              ),
            },
          ),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ],
      ),
    ),
  );
}
