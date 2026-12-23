import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RadioApp({super.key}) extends StatefulWidget {
  @override
  State<RadioApp> createState() => _RadioAppState();
}

class _RadioAppState() extends State<RadioApp> {
  var _dark = false;
  var _accent = Accent.blue;
  var _glass = true;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassScope(
    traits: GlassTraitsOverrideData(brightness: _dark ? Brightness.dark : null),
    theme: GlassThemeData(primaryColor: _accent.color),
    renderer: _glass ? const LiquidGlassRenderer() : const FlatGlassRenderer(),
    child: SettingsPage(
      dark: _dark,
      onDark: (dark) => setState(() => _dark = dark),
      accent: _accent,
      onAccent: (accent) => setState(() => _accent = accent),
      glass: _glass,
      onGlass: (glass) => setState(() => _glass = glass),
    ),
  );
  // #enddocregion look
}

enum Accent(final String title, final Color color) {
  blue('Blue', GlassColors.systemBlue),
  pink('Pink', GlassColors.systemPink),
  mint('Mint', GlassColors.systemMint),
}
// #enddocregion

class const SettingsPage({
  required final bool dark,
  required final ValueChanged<bool> onDark,
  required final Accent accent,
  required final ValueChanged<Accent> onAccent,
  required final bool glass,
  required final ValueChanged<bool> onGlass,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Radio')),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.backward_fill),
          semanticLabel: 'Back',
          onPressed: () {},
        ),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.forward_fill),
          semanticLabel: 'Forward',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarItem.prominent(
          label: const Text('Listen'),
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              GlassListRow(
                leading: const Icon(CupertinoIcons.moon_fill),
                title: const Text('Dark'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: dark,
                      onChanged: onDark,
                      semanticLabel: 'Dark',
                    ),
                  ),
                ],
              ),
              GlassListRow(
                leading: const Icon(CupertinoIcons.drop_fill),
                title: const Text('Glass'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: glass,
                      onChanged: onGlass,
                      semanticLabel: 'Glass',
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
            child: GlassSegmentedControl<Accent>(
              groupValue: accent,
              onChanged: onAccent,
              segments: [
                for (final accent in Accent.values)
                  GlassSegment(value: accent, label: Text(accent.title)),
              ],
            ),
          ),
          for (final photo in const [Photo.city, Photo.aurora])
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(26),
                child: SizedBox(
                  height: 210,
                  child: Image(image: photo.image, fit: BoxFit.cover),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

const demo = Demo(
  child: RadioApp(),
  frame: DemoFrame.phone,
  brightness: Brightness.light,
);
