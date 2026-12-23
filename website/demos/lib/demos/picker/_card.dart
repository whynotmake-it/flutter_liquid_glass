import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A sheet of glass a picker stands on.
class const Card({
  required final Widget child,
  final double width = 344,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: GlassSurface(
      role: GlassRole.panel,
      shape: const LiquidRoundedSuperellipse(radius: 32),
      child: Padding(padding: const EdgeInsets.all(8), child: child),
    ),
  );
}
