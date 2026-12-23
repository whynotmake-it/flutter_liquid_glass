import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ScrollsAway({
  required final TabBarMinimizeMotion motion,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  // #docregion scroll
  bool _scrolled(ScrollNotification scroll) {
    motion.advance(motion.clock.now);
    final away = motion.scrollAway;
    switch (scroll) {
      case ScrollStartNotification(:final metrics, dragDetails: _?):
        away
          ..last = metrics.pixels
          ..beginDrag();
      case ScrollUpdateNotification(:final metrics, :final dragDetails):
        if (dragDetails == null) away.endDrag(decelerates: true);
        away.scroll(
          metrics.pixels,
          min: metrics.minScrollExtent,
          max: metrics.maxScrollExtent,
          tracking: dragDetails != null,
        );
      case ScrollEndNotification():
        away.endDeceleration();
    }
    return false;
  }
  // #enddocregion scroll

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: motion,
    child: NotificationListener(onNotification: _scrolled, child: child),
  );
}

class const ComposeButton(
  final TabBarMinimizeMotion motion, {
  final VoidCallback? onPressed,
  super.key,
}) extends StatefulWidget {
  static const size = Size(150, 52);

  @override
  State<ComposeButton> createState() => _ComposeButtonState();
}

class _ComposeButtonState() extends State<ComposeButton> {
  // #docregion frame
  late final _glass = widget.motion.select((motion) {
    final Size(:width, :height) = ComposeButton.size;
    return GlassFrame(
      rect: Rect.fromLTRB(
        lerpDouble(0, width - height, motion.morph)!,
        0,
        width,
        height,
      ),
      scaleX: motion.hint,
      scaleY: motion.hint,
      tint: const Color(0xFF0A84FF),
    );
  });
  // #enddocregion frame
  late final _label = widget.motion.select(
    (motion) => (1 - 2 * motion.morph).clamp(0.0, 1.0),
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: widget.onPressed,
    child: SizedBox.fromSize(
      size: ComposeButton.size,
      child: Stack(
        children: [
          Positioned.fill(
            child: GlassSurface.live(
              frame: _glass,
              child: const SizedBox.expand(),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: MotionTransition(
                  opacity: _label,
                  child: const Padding(
                    padding: EdgeInsets.only(left: 20),
                    child: Text('Compose', maxLines: 1),
                  ),
                ),
              ),
              const SizedBox.square(
                dimension: 52,
                child: Icon(CupertinoIcons.square_pencil, size: 24),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

class const ComposeDemo({super.key}) extends StatefulWidget {
  @override
  State<ComposeDemo> createState() => _ComposeDemoState();
}

class _ComposeDemoState() extends State<ComposeDemo> {
  final _motion = TabBarMinimizeMotion();

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.dunes,
    plot: LawPlot(
      law: _motion,
      seconds: 1.5,
      lines: [
        Line('Morph', GlassColors.systemBlue, () => _motion.morph),
        Line('Scrolled', GlassColors.systemOrange, () {
          return _motion.scrollAway.progress;
        }),
      ],
    ),
    child: Stack(
      children: [
        ScrollsAway(
          motion: _motion,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            itemCount: 24,
            itemBuilder: (context, index) => _Letter(index),
          ),
        ),
        Positioned(right: 16, bottom: 16, child: ComposeButton(_motion)),
      ],
    ),
  );
}

class const _Letter(final int index) extends StatelessWidget {
  static const _letters = [
    ('Ada', 'The boat is ready for Saturday'),
    ('Kofi', 'Photos from the ridge'),
    ('Mina', 'Dinner moved to eight'),
    ('Jonas', 'Your ticket for the night train'),
    ('Lena', 'Can you water the ferns?'),
  ];

  @override
  Widget build(BuildContext context) {
    final (name, subject) = _letters[index % _letters.length];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: GlassColors.systemBackground
              .resolveFrom(context)
              .withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(subject, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

const demo = Demo(
  child: ComposeDemo(),
  frame: DemoFrame.bare,
  height: 400,
  zoom: 1.35,
);
