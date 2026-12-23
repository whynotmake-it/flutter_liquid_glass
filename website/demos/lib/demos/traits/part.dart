import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const EpisodeCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassListSection(
    header: const Text('Up next'),
    children: [
      // #docregion look
      GlassTraitsOverride(
        data: const GlassTraitsOverrideData(brightness: Brightness.dark),
        child: SizedBox(
          height: 170,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(image: Photo.city.image, fit: BoxFit.cover),
              const Align(
                alignment: Alignment(0, 0.8),
                child: PlayerControls(),
              ),
            ],
          ),
        ),
      ),
      // #enddocregion look
      GlassListRow(
        title: const Text('The last night bus'),
        subtitle: const Text('42 minutes'),
        accessories: const [GlassListAccessory.disclosureIndicator()],
        onPressed: () {},
      ),
    ],
  );
}

class const PlayerControls({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      for (final (icon, label) in const [
        (CupertinoIcons.gobackward_15, 'Back 15 seconds'),
        (CupertinoIcons.play_fill, 'Play'),
        (CupertinoIcons.goforward_30, 'Forward 30 seconds'),
      ])
        GlassButton(
          onPressed: () {},
          semanticLabel: label,
          style: const GlassButtonStyle(controlSize: GlassControlSize.large),
          child: Icon(icon),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 360, child: EpisodeCard()),
  brightness: Brightness.light,
  height: 440,
  zoom: 1.4,
);
