import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A sheet of glass a picker stands on, as wide as the picker.
class const Card({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: GlassSurface(
      role: GlassRole.panel,
      shape: const LiquidRoundedSuperellipse(radius: 32),
      child: Padding(padding: const EdgeInsets.all(6), child: child),
    ),
  );
}
