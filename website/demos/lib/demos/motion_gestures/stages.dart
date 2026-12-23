import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const HoldToUnlock({super.key}) extends StatefulWidget {
  @override
  State<HoldToUnlock> createState() => _HoldToUnlockState();
}

class _HoldToUnlockState() extends State<HoldToUnlock> {
  final _scale = MotionValue<double>(1);
  String? _stage;
  var _open = false;

  // #docregion hold
  late final List<Interaction> _interactions = [
    LongPressInteraction(
      duration: 0.8,
      armAfter: 0.25,
      onArmed: (t) => _reach('onArmed', scale: 0.92),
      onStart: (t) => _reach('onStart', scale: 1.12),
      onCommit: (t) {
        _open = !_open;
        _reach('onCommit', scale: 1);
      },
      onFail: (t) => _reach('onFail', scale: 1),
      onCancel: (t) => _reach('onCancel', scale: 1),
    ),
  ];
  // #enddocregion hold

  void _reach(String stage, {required double scale}) {
    setState(() => _stage = stage);
    withSpring(Spring.snappy, () => _scale.target = scale);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 22,
    children: [
      InputRegion(
        interactions: _interactions,
        child: MotionTransition(
          scale: _scale,
          child: GlassSurface(
            child: SizedBox.square(
              dimension: 92,
              child: Icon(
                _open
                    ? CupertinoIcons.lock_open_fill
                    : CupertinoIcons.lock_fill,
                size: 36,
              ),
            ),
          ),
        ),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          for (final stage in ['onArmed', 'onStart', 'onCommit', 'onFail'])
            StageChip(stage, isLit: stage == _stage),
        ],
      ),
    ],
  );
}
// #enddocregion

class const StageChip(
  final String name, {
  required final bool isLit,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: Color(isLit ? 0xFFFFFFFF : 0x40000000),
      shape: const StadiumBorder(),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      child: Text(
        name,
        style: TextStyle(
          color: Color(isLit ? 0xFF000000 : 0xE6FFFFFF),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

const demo = Demo(
  child: HoldToUnlock(),
  backdrop: Backdrop.dunes,
  height: 340,
  zoom: 1.45,
  padding: EdgeInsets.all(12),
  narrowest: 350,
);
