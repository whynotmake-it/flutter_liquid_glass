import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const HoldToReact({super.key}) extends StatefulWidget {
  @override
  State<HoldToReact> createState() => _HoldToReactState();
}

class _HoldToReactState() extends State<HoldToReact> {
  final _portal = PresentationPortalController();
  final _button = GlobalKey();
  IconData _reaction = CupertinoIcons.heart;
  ReactMotion? _open;

  // #docregion hold
  late final List<Interaction> _hold = [
    LongPressInteraction(
      duration: 0.3,
      onStart: (t) => _portal.present(),
    ).sequenced(FollowInteraction(_Finger(this))),
  ];

  late final _bar = Presentation<void, ReactMotion>(
    motion: (environment) =>
        _open = ReactMotion(_barRect(), clock: environment.clock),
    builder: (context, motion) => ReactBar(motion),
    semanticsLabel: 'Reactions',
  );
  // #enddocregion hold

  Rect _barRect() {
    final button = _button.currentContext!.findRenderObject()! as RenderBox;
    final overlay = _portal.overlay.context.findRenderObject()!;
    final center = button.localToGlobal(
      button.size.topCenter(const Offset(0, -46)),
      ancestor: overlay,
    );
    return Rect.fromCenter(
      center: center,
      width: ReactMotion.item * ReactMotion.icons.length + 16,
      height: 60,
    );
  }

  void _finger(double t, Offset inButton) {
    final motion = _open;
    if (motion == null || !_portal.isPresented) return;
    final button = _button.currentContext!.findRenderObject()! as RenderBox;
    motion.finger(
      t,
      button.localToGlobal(
        inButton,
        ancestor: _portal.overlay.context.findRenderObject(),
      ),
    );
  }

  void _lift() {
    final picked = _open?.under;
    if (picked != null) setState(() => _reaction = ReactMotion.icons[picked]);
    _portal.dismiss(DismissTrigger.programmatic);
  }

  @override
  Widget build(BuildContext context) => PresentationPortal(
    controller: _portal,
    presentation: _bar,
    child: InputRegion(
      key: _button,
      interactions: _hold,
      semantics: const SemanticsProperties(label: 'React', button: true),
      child: GlassSurface(
        child: SizedBox.square(
          dimension: 60,
          child: Icon(_reaction, size: 28, color: const Color(0xFFFFFFFF)),
        ),
      ),
    ),
  );
}

class const _Finger(final _HoldToReactState _state) implements PointerFollower {
  @override
  void down(PointerDownInput input) {}

  @override
  void move(PointerMoveInput input) =>
      _state._finger(input.time, input.position);

  @override
  void up(PointerUpInput input) => _state._lift();

  @override
  void cancel(PointerCancelInput input) =>
      _state._portal.dismiss(DismissTrigger.programmatic);

  @override
  void hover(PointerHoverInput input) {}
}

final class ReactMotion(final Rect bar, {super.clock})
    extends Motion
    with Presented {
  static const item = 52.0;
  static const icons = [
    CupertinoIcons.heart_fill,
    CupertinoIcons.hand_thumbsup_fill,
    CupertinoIcons.star_fill,
    CupertinoIcons.flame_fill,
  ];

  late final shown = own(
    Presence(openAnimation: Spring.bouncy, leaveAnimation: Spring.snappy),
  );
  late final scales = [
    for (final _ in icons) own(MotionValue<double>(1)),
  ];

  /// The icon under the finger.
  int? under;

  @override
  PresenceStatus get presence => shown.status;

  @override
  void open(double t) {
    advance(t);
    shown.open(t);
  }

  @override
  bool leave(double t) {
    advance(t);
    shown.leave(t);
    return true;
  }

  void finger(double t, Offset position) {
    advance(t);
    final index = (position.dx - bar.left - 8) ~/ item;
    final isInside = bar.inflate(20).contains(position) && index < icons.length;
    under = isInside ? index : null;
    for (final (i, scale) in scales.indexed) {
      scale.retarget(t, i == under ? 1.5 : 1, spring: Spring.snappy);
    }
  }
}

class const ReactBar(final ReactMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<ReactBar> createState() => _ReactBarState();
}

class _ReactBarState() extends State<ReactBar> {
  late final _opacity = widget.motion.select(
    (m) => m.shown.progress.clamp(0.0, 1.0),
  );
  late final _scale = widget.motion.select((m) => 0.4 + 0.6 * m.shown.progress);

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fromRect(
        rect: widget.motion.bar,
        child: MotionTransition(
          opacity: _opacity,
          scale: _scale,
          alignment: Alignment.bottomCenter,
          child: GlassSurface(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, icon) in ReactMotion.icons.indexed)
                  SizedBox(
                    width: ReactMotion.item,
                    child: MotionTransition(
                      scale: widget.motion.scales[i],
                      child: Icon(
                        icon,
                        size: 26,
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, 0.55), child: HoldToReact()),
  backdrop: Backdrop.bloom,
  height: 320,
  zoom: 1.5,
);
