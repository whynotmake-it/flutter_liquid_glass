import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BothWays({super.key}) extends StatefulWidget {
  @override
  State<BothWays> createState() => _BothWaysState();
}

class _BothWaysState() extends State<BothWays> {
  var _arrived = true;

  // #docregion look
  static const _arrival = LayoutPlanner.flip(
    animation: Spring(duration: 0.6, bounce: 0.35),
    insert: MotionPose(
      offset: Offset(0, -50),
      scale: 0.6,
      rotation: -0.3,
      blur: 10,
      opacity: 0,
    ),
    remove: MotionPose(offset: Offset(0, 40), scale: 0.8, opacity: 0),
  );

  Widget _slot({required bool reduceMotion}) => MotionTraitsOverride(
    reduceMotion: reduceMotion,
    child: MotionLayout(
      planner: _arrival,
      layoutBuilder: (context, children) =>
          Stack(alignment: Alignment.center, children: children),
      children: [
        const SizedBox(key: ValueKey('room'), width: 168, height: 130),
        if (_arrived) const _Parcel(key: ValueKey('parcel')),
      ],
    ),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _arrived = !_arrived),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 16,
      children: [
        for (final reduceMotion in const [false, true])
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _slot(reduceMotion: reduceMotion),
              const SizedBox(height: 8),
              Text(
                reduceMotion ? 'Reduce Motion' : 'Full motion',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: GlassDynamicColor.resolve(
                    GlassColors.secondaryLabel,
                    context,
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
// #enddocregion

class const _Parcel({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFF9F0A),
      borderRadius: BorderRadius.circular(22),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(CupertinoIcons.cube_box_fill, size: 34, color: Color(0xFF3B2200)),
        SizedBox(height: 14),
        Text(
          'Parcel is here',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF3B2200),
          ),
        ),
        Text(
          'Left at the door',
          style: TextStyle(fontSize: 13, color: Color(0xCC3B2200)),
        ),
      ],
    ),
  );
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: BothWays()),
  height: 380,
  zoom: 1.75,
);
