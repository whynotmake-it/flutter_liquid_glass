import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ParkButton({super.key}) extends StatefulWidget {
  @override
  State<ParkButton> createState() => _ParkButtonState();
}

class _ParkButtonState() extends State<ParkButton> {
  final _source = MotionSource(debugLabel: 'park');

  // #docregion present
  void _show() => showPresentation<void>(
    context,
    PresentationRoute(
      presentation: Presentation<void, CardMotion>(
        source: _source,
        motion: (environment) => CardMotion(
          Alignment.center.inscribe(
            Size(math.min(environment.bounds.width - 40, 330), 300),
            Offset.zero & environment.bounds,
          ),
          clock: environment.clock,
        ),
        dim: (motion) => 0.3 * motion.shown.progress.clamp(0.0, 1.0),
        builder: (context, motion) => ParkCard(motion),
        semanticsLabel: 'Lake path',
        barrierLabel: 'Close',
      ),
    ),
  );
  // #enddocregion present

  @override
  Widget build(BuildContext context) => MotionSourceBox(
    source: _source,
    borderRadius: BorderRadius.circular(25),
    child: GlassButton(onPressed: _show, child: const Text('Lake path')),
  );
}

// #docregion motion
final class CardMotion(final Rect card, {super.clock})
    extends Motion
    with Presented, Sourced {
  late final shown = own(
    Presence(openAnimation: Spring.smooth, leaveAnimation: Spring.snappy),
  );
  late final _frame = own(
    MotionRect(
      Rect.zero,
      animation: const RectAnimation.all(Spring(duration: 0.45, bounce: 0.2)),
    ),
  );
  late final _pull = own(MotionValue<double>(0));
  Rect? _home;

  @override
  PresenceStatus get presence => shown.status;

  @override
  void sourceMoved(double t, SourceGeometry? geometry) {
    if (geometry == null) return;
    if (_home == null) _frame.snap(t, geometry.rect);
    _home = geometry.rect;
  }

  @override
  void open(double t) {
    advance(t);
    shown.open(t);
    _frame.retarget(t, card);
  }

  @override
  bool leave(double t) {
    advance(t);
    shown.leave(t);
    _frame.retarget(t, _home ?? card);
    _pull.retarget(t, 0, spring: Spring.snappy);
    return true;
  }

  void pull(double t, double by) {
    advance(t);
    _pull.snap(t, by);
  }

  void release(double t, double velocity) {
    advance(t);
    _pull
      ..setVelocity(t, velocity)
      ..retarget(t, 0, spring: Spring.snappy);
  }

  /// The glass, in the card's own coordinates.
  GlassFrame get glass => GlassFrame(
    shape: const LiquidRoundedSuperellipse(radius: 34),
    rect: _frame
        .valueAt(now)
        .shift(Offset(0, _pull.valueAt(now)) - card.topLeft),
  );
}
// #enddocregion motion

// #docregion card
class const ParkCard(final CardMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<ParkCard> createState() => _ParkCardState();
}

class _ParkCardState() extends State<ParkCard> {
  late final _glass = widget.motion.select((m) => m.glass);
  late final _content = widget.motion.select(
    (m) => m.shown.progress.clamp(0.0, 1.0),
  );
  late final _label = widget.motion.select(
    (m) => 1 - m.shown.progress.clamp(0.0, 1.0),
  );

  late final List<Interaction> _interactions = [
    DragInteraction(
      axis: Axis.vertical,
      onUpdate: (drag) => widget.motion.pull(
        drag.time,
        const RubberBand(0, 400, dimension: 80).apply(drag.translation.dy),
      ),
      onEnd: _release,
      onCancel: (t) => widget.motion.release(t, 0),
    ),
  ];

  void _release(DragInteractionDetails drag) {
    widget.motion.release(drag.time, drag.velocity.dy);
    final leaves = Projection.fast.exitFor(
      drag.translation.dy,
      drag.velocity.dy,
      const [ProjectionExit(threshold: 110)],
    );
    if (leaves == null) return;
    PresentationHandle.of(context).dismiss(DismissTrigger.interaction);
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fromRect(
        rect: widget.motion.card,
        child: InputRegion(
          interactions: _interactions,
          child: GlassSurface.live(
            frame: _glass,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MotionTransition(
                  opacity: _label,
                  child: const Center(child: Text('Lake path')),
                ),
                MotionTransition(opacity: _content, child: const ParkDetails()),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
// #enddocregion card

class const ParkDetails({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(22),
            child: Image(
              image: Photo.alpine.image,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const GlassDefaultTextStyle(
          role: GlassTextRole.headline,
          child: Text('Lake path'),
        ),
        const Text('7.2 km, two hours on foot'),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, 0.75), child: ParkButton()),
  backdrop: Backdrop.coast,
  height: 420,
  zoom: 1.15,
);
