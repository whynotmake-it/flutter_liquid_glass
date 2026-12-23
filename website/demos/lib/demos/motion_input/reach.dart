import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SmallHeart({super.key}) extends StatefulWidget {
  @override
  State<SmallHeart> createState() => _SmallHeartState();
}

class _SmallHeartState()
    extends State<SmallHeart>
    with ControlStates<SmallHeart> {
  static const _reach = PressReach(
    minimumHit: Size.square(44),
    holdMargin: 40,
  );
  var _liked = false;
  late final List<Interaction> _interactions = [
    PressInteraction(onTap: (t) => setState(() => _liked = !_liked)),
  ];

  @override
  WidgetStatesController? get statesController => null;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 108,
    child: Stack(
      alignment: Alignment.center,
      children: [
        const Outline(size: 108),
        const Outline(size: 44),
        // #docregion region
        InputRegion(
          interactions: _interactions,
          statesController: widgetStates,
          reach: _reach,
          semantics: SemanticsProperties(label: 'Like', toggled: _liked),
          child: withStates(
            (context, states) => GlassSurface(
              glass: states.contains(WidgetState.pressed)
                  ? const Glass.regular(tint: Color(0xFFFF2D55))
                  : const Glass.regular(),
              child: SizedBox.square(
                dimension: 28,
                child: Icon(
                  _liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  size: 16,
                ),
              ),
            ),
          ),
        ),
        // #enddocregion region
      ],
    ),
  );
}
// #enddocregion

class const Outline({required final double size, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xB3FFFFFF)),
      ),
    ),
  );
}

const demo = Demo(
  child: SmallHeart(),
  backdrop: Backdrop.bloom,
  height: 360,
  zoom: 2.6,
);
