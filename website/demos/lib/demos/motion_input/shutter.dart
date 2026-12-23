import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Shutter({super.key}) extends StatefulWidget {
  @override
  State<Shutter> createState() => _ShutterState();
}

class _ShutterState() extends State<Shutter> {
  final _scale = MotionValue<double>(1);
  final _filming = MotionValue<double>(0);
  var _caption = 'Tap or hold';

  // #docregion interactions
  late final List<Interaction> _interactions = [
    PressInteraction(
      onHighlightChanged: (t, {required highlighted}) => withSpring(
        Spring.snappy,
        () => _scale.target = highlighted ? 0.86 : 1,
      ),
      onTap: (t) => _say('Photo saved'),
    ),
    LongPressInteraction(
      onStart: (t) => _film(1, 'Filming'),
      onCommit: (t) => _film(0, 'Film saved'),
      onCancel: (t) => _film(0, 'Tap or hold'),
    ),
  ];
  // #enddocregion interactions

  void _say(String caption) => setState(() => _caption = caption);

  void _film(double filming, String caption) {
    withSpring(Spring.snappy, () => _filming.target = filming);
    _say(caption);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      GlassSurface(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(_caption),
        ),
      ),
      // #docregion region
      InputRegion(
        interactions: _interactions,
        semantics: const SemanticsProperties(label: 'Shutter', button: true),
        child: MotionTransition(
          scale: _scale,
          child: GlassSurface(
            glass: const Glass.clear(),
            child: SizedBox.square(
              dimension: 88,
              child: MotionDriven(template: _disc),
            ),
          ),
        ),
      ),
      // #enddocregion region
    ],
  );

  SingleChildRenderObjectWidget _disc() {
    final filming = _filming.value.clamp(0.0, 1.0);
    return Padding(
      padding: EdgeInsets.all(8 + 20 * filming),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(const Color(0xFFFFFFFF), _red, filming),
          borderRadius: BorderRadius.circular(36 - 28 * filming),
        ),
      ),
    );
  }

  static const _red = Color(0xFFFF383C);
}
// #enddocregion

const demo = Demo(
  child: Shutter(),
  backdrop: Backdrop.alpine,
  height: 340,
  zoom: 1.6,
);
