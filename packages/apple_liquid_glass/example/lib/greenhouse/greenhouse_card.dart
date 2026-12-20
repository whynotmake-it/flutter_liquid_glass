import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/greenhouse/greenhouse_page.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:flutter/widgets.dart';

/// The way into [GreenhousePage], which grows out of it over the whole app.
class const GreenhouseCard({super.key}) extends StatefulWidget {
  @override
  State<GreenhouseCard> createState() => _GreenhouseCardState();
}

class _GreenhouseCardState() extends State<GreenhouseCard> {
  static const _corners = BorderRadius.all(Radius.circular(26));

  final _source = MotionSource();

  void _open() => unawaited(
    showGlassFullScreen<void>(
      context: context,
      source: _source,
      builder: (context) => const GreenhousePage(),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassZoomSource(
    source: _source,
    borderRadius: _corners,
    child: GestureDetector(
      onTap: _open,
      excludeFromSemantics: true,
      child: ClipRSuperellipse(
        borderRadius: _corners,
        child: SizedBox(
          height: 190,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(image: Wallpaper.bloom.image, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(0, -0.2),
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB3000000)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: PhotoText(
                              'Greenhouse',
                              size: 26,
                              weight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          PhotoText(
                            'The whole package on one screen',
                            align: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GlassButton(
                      onPressed: _open,
                      semanticLabel: 'Open Greenhouse',
                      child: const Text('Open'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
