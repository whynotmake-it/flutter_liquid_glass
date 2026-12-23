import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrailPage({super.key}) extends StatefulWidget {
  @override
  State<TrailPage> createState() => _TrailPageState();
}

class _TrailPageState() extends State<TrailPage> {
  static const double _tall = 300;
  static const double _short = 96;

  // #docregion look
  final _scroll = MotionScroll();

  late final _height = _scroll.select(
    (scroll) => math.max(_short, _tall - (scroll.metrics?.pixels ?? 0)),
  );
  late final _title = _scroll.select((_) {
    final gone = Ramp.fraction(_height.value, _tall, _short);
    return MotionPose(scale: 1 - 0.42 * gone, offset: Offset(0, 6 * gone));
  });
  late final _mist = _scroll.select(
    (_) => 9 * Ramp.fraction(_height.value, 200, _short),
  );

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _scroll,
    child: NotificationListener<Notification>(
      onNotification: _scroll.handle,
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(top: _tall),
            children: [for (var km = 1; km < 13; km++) _Stage(km)],
          ),
          MotionDriven(
            template: () => SizedBox(height: _height.value),
            child: _Header(title: _title, mist: _mist),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}

class const _Header({
  required final MotionSelection<MotionPose> title,
  required final MotionSelection<double> mist,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          left: -24,
          top: -24,
          right: -24,
          bottom: -24,
          child: MotionTransition(
            blur: mist,
            child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
          ),
        ),
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: MotionTransition(
              pose: title,
              alignment: Alignment.bottomLeft,
              child: const Text(
                'Lake Orun loop',
                style: TextStyle(
                  fontSize: 38,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFFFFFF),
                  shadows: [Shadow(color: Color(0x80000000), blurRadius: 16)],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

class const _Stage(final int km) extends StatelessWidget {
  static const _notes = [
    'Boathouse, coffee until four',
    'Boardwalk, slippery when wet',
    'First view of the glacier',
    'Rope handrail, one at a time',
    'Spring water, safe to drink',
    'Bench with the famous photo',
  ];

  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Row(
        spacing: 16,
        children: [
          SizedBox(
            width: 46,
            child: Text(
              '$km km',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: resolved(GlassColors.systemBlue),
              ),
            ),
          ),
          Expanded(
            child: Text(
              _notes[(km - 1) % _notes.length],
              style: TextStyle(
                fontSize: 16,
                color: resolved(GlassColors.label),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const demo = Demo(child: TrailPage(), frame: DemoFrame.phone, height: 640);
