import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const VideoCall({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SelfView(room: box.biggest),
  );
}

class const SelfView({required final Size room, super.key})
    extends StatefulWidget {
  static const size = Size(132, 96);

  @override
  State<SelfView> createState() => _SelfViewState();
}

class _SelfViewState() extends State<SelfView> {
  late final _place = MotionValue(_bounds.bottomRight);
  var _grabbed = Offset.zero;

  // Where the window's top left corner may rest.
  Rect get _bounds =>
      const Offset(18, 18) &
      Size(
        widget.room.width - SelfView.size.width - 36,
        widget.room.height - SelfView.size.height - 36,
      );

  // #docregion drag
  late final List<Interaction> _interactions = [
    DragInteraction(
      onStart: (drag) => _grabbed = _place.value,
      onUpdate: (drag) => _place.target = _grabbed + drag.translation,
      onEnd: (drag) => _throw(drag.velocity),
      onCancel: (t) => _throw(Offset.zero),
    ),
  ];

  void _throw(Offset velocity) {
    final from = _place.value;
    final lands = Offset(
      Projection.normal.landing(from.dx, velocity.dx),
      Projection.normal.landing(from.dy, velocity.dy),
    );
    _place.velocity = velocity;
    withSpring(
      const Spring(duration: 0.55, bounce: 0.2),
      () => _place.target = _nearestCorner(lands),
    );
  }
  // #enddocregion drag

  Offset _nearestCorner(Offset lands) => Offset(
    lands.dx < _bounds.center.dx ? _bounds.left : _bounds.right,
    lands.dy < _bounds.center.dy ? _bounds.top : _bounds.bottom,
  );

  @override
  void didUpdateWidget(SelfView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room != widget.room) _place.target = _bounds.bottomRight;
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: MotionTransition(
      offset: _place,
      child: InputRegion(
        interactions: _interactions,
        child: SizedBox.fromSize(
          size: SelfView.size,
          child: GlassSurface(
            shape: const LiquidRoundedSuperellipse(radius: 24),
            glass: const Glass.clear(),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image(image: Photo.bloom.image, fit: BoxFit.cover),
                    const Icon(
                      CupertinoIcons.person_crop_circle_fill,
                      color: Color(0xF2FFFFFF),
                      size: 38,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: VideoCall(),
  backdrop: Backdrop.coast,
  height: 400,
  padding: EdgeInsets.zero,
);
