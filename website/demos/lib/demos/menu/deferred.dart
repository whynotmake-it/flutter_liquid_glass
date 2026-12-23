import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SpeakerMenu({super.key}) extends StatelessWidget {
  // #docregion look
  static Future<List<GlassMenuEntry>> _nearby() async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    return [
      for (final (room, state) in const [
        ('Kitchen', 'Playing'),
        ('Workshop', 'Idle'),
        ('Balcony', 'Idle'),
      ])
        GlassMenuItem(
          title: room,
          subtitle: state,
          icon: const Icon(CupertinoIcons.hifispeaker),
          onPressed: () {},
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      GlassMenuItem(
        title: 'This phone',
        icon: const Icon(CupertinoIcons.device_phone_portrait),
        onPressed: () {},
      ),
      const GlassMenuDivider(),
      const GlassMenuDeferred(
        _nearby,
        cache: false,
        loadingTitle: 'Looking around',
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: const Text('Play on'),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment.topCenter, child: SpeakerMenu()),
  backdrop: Backdrop.coast,
  height: 470,
  zoom: 1.5,
);
