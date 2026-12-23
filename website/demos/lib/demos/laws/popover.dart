import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PinnedNote({super.key}) extends StatefulWidget {
  @override
  State<PinnedNote> createState() => _PinnedNoteState();
}

class _PinnedNoteState() extends State<PinnedNote> {
  static const _pinSize = Size.square(48);
  static const _noteSize = Size(178, 66);

  final _popover = PopoverMotion();
  late final _pose = _popover.select((popover) => popover.pose);

  var _pin = const Offset(56, 52);
  late var _dropped = _pin;

  late final _interactions = [
    DragInteraction(
      onStart: (drag) => _popover.leave(drag.time),
      onUpdate: (drag) => setState(() => _pin = _dropped + drag.translation),
      onEnd: (drag) => _drop(drag.time),
      onCancel: _drop,
    ),
  ];

  static Rect _around(Offset pin) => Rect.fromCenter(
    center: pin,
    width: _pinSize.width,
    height: _pinSize.height,
  );

  void _drop(double t) {
    setState(() => _dropped = _pin);
    _popover.open(t);
  }

  @override
  void initState() {
    super.initState();
    _popover.open(_popover.clock.now);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = constraints.biggest;
      // #docregion place
      final place = placePopover(
        size: _noteSize,
        source: _around(_dropped),
        screen: room,
      );
      final shape = PopoverShape(
        content: place.content,
        arrowDirection: place.arrowDirection,
        arrowCenter: place.arrowCenter,
        cornerRadius: 22,
      );
      // #enddocregion place
      return Stack(
        children: [
          Positioned.fill(
            child: MotionScope(
              motion: _popover,
              child: MotionTransition(
                pose: _pose,
                alignment: FractionalOffset(
                  place.anchor.dx / room.width,
                  place.anchor.dy / room.height,
                ),
                child: GlassSurface.written(
                  role: GlassRole.panel,
                  frame: AlwaysStoppedAnimation(
                    GlassFrame(outline: shape.outline),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fromRect(
                        rect: place.content,
                        child: const Center(
                          child: Text(
                            'Last boat at 18:40\nfrom the north pier',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fromRect(
            rect: _around(_pin),
            child: InputRegion(
              interactions: _interactions,
              child: const GlassSurface.interactive(
                glass: Glass.regular(tint: Color(0xFFFF3B30)),
                shape: LiquidOval(),
                child: Center(child: Icon(CupertinoIcons.location_solid)),
              ),
            ),
          ),
        ],
      );
    },
  );
}
// #enddocregion

const demo = Demo(
  child: PinnedNote(),
  backdrop: Backdrop.coast,
  height: 380,
  zoom: 1.4,
  padding: EdgeInsets.zero,
);
