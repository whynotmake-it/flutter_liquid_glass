import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/environment/_fold.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TonightPage({super.key}) extends StatelessWidget {
  // #docregion look
  @override
  Widget build(BuildContext context) {
    final fold = GlassInsets.verticalBandOf(context);
    return Row(
      children: [
        Expanded(
          child: Image(
            image: Photo.aurora.image,
            height: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        SizedBox(width: fold?.width ?? 0),
        const Expanded(child: CameraSettings()),
      ],
    );
  }
  // #enddocregion look
}

class const CameraSettings({super.key}) extends StatelessWidget {
  static const _settings = {
    'Shutter': '8 s',
    'Aperture': 'f/1.8',
    'ISO': '1600',
    'Focus': 'Infinity',
  };

  Future<void> _save(BuildContext context) => showGlassAlert(
    context: context,
    title: const Text("Replace last night's setup?"),
    actions: const [
      GlassAlertAction.cancel(child: Text('Cancel')),
      GlassAlertAction(child: Text('Replace'), isDefaultAction: true),
    ],
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Tonight'),
      trailing: [
        GlassBarItem(
          label: const Text('Save'),
          onPressed: () => unawaited(_save(context)),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Camera'),
            children: [
              for (final MapEntry(key: name, :value) in _settings.entries)
                GlassListRow(title: Text(name), detail: Text(value)),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: HalfOpenPhone(child: TonightPage()),
  frame: DemoFrame.window,
  width: 951,
  height: 560,
);
