import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/settings_sheet.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// The rounded square icon of an iOS Settings row.
class const SettingsIcon({
  required final IconData icon,
  required final Color color,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: GlassDynamicColor.resolve(color, context),
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(8)),
    ),
    child: SizedBox.square(
      dimension: 30,
      child: Icon(icon, size: 18, color: const Color(0xFFFFFFFF)),
    ),
  );
}

/// The settings item of a page's navigation bar.
GlassBarItem settingsItem(BuildContext context) => GlassBarItem(
  icon: const Icon(CupertinoIcons.gear),
  semanticLabel: 'Settings',
  onPressed: () => showGallerySettings(context),
);

/// Text that stays legible on a photo.
class const PhotoText(
  final String text, {
  final double size = 15,
  final FontWeight? weight,
  final TextAlign align = TextAlign.center,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: TextStyle(
      color: const Color(0xFFFFFFFF),
      fontSize: size,
      fontWeight: weight,
      letterSpacing: size > 24 ? -0.6 : -0.2,
      shadows: const [Shadow(color: Color(0x66000000), blurRadius: 12)],
    ),
  );
}
