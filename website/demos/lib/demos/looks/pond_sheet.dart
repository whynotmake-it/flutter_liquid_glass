import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/pond_sheet.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PondPage({super.key}) extends StatelessWidget {
  void _open(BuildContext context) => unawaited(
    showGlassSheet<void>(
      context: context,
      style: pondSheet,
      showDragHandle: true,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      largestUndimmedDetent: GlassSheetDetent.medium,
      builder: (context) => const _Tenants(),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Lower pond')),
    child: SafeArea(
      minimum: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: double.infinity,
          height: 244,
          child: Stack(
            alignment: const Alignment(0, 0.86),
            children: [
              Positioned.fill(
                child: ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(28),
                  child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
                ),
              ),
              GlassButton(
                onPressed: () => _open(context),
                child: const Text('Who lives here'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class const _Tenants() extends StatelessWidget {
  static const _tenants = [
    ('Koi', 'Seven, the oldest from 2011'),
    ('Tench', 'Two, near the reeds'),
    ('Water lily', 'Opens at ten'),
    ('Marsh frog', 'Heard, never seen'),
    ('Pond skater', 'On the still side, by noon'),
    ('Ramshorn snail', 'Keeps the glass clean'),
    ('Emperor dragonfly', 'Since the second of June'),
    ('Kingfisher', 'Early, on the dead branch'),
    ('Grass snake', 'Swims across, does not stay'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(24, 34, 24, 24),
    children: [
      const GlassDefaultTextStyle(
        role: GlassTextRole.title2,
        child: Text('In the water'),
      ),
      const SizedBox(height: 10),
      for (final (name, note) in _tenants)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              const Icon(CupertinoIcons.drop_fill, color: Color(0xFF1E9BF0)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GlassDefaultTextStyle(
                      role: GlassTextRole.headline,
                      child: Text(name),
                    ),
                    GlassDefaultTextStyle(
                      role: GlassTextRole.subheadline,
                      child: Text(note),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: PondPage(), frame: DemoFrame.phone);
