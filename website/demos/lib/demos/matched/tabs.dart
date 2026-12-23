import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Seasons({super.key}) extends StatefulWidget {
  @override
  State<Seasons> createState() => _SeasonsState();
}

class _SeasonsState() extends State<Seasons> {
  static const _seasons = ['Spring', 'Summer', 'Autumn', 'Winter'];

  var _season = 'Summer';

  // #docregion look
  final _namespace = MotionNamespace();

  Widget _tab(String season) => GestureDetector(
    onTap: () => withSpring(
      const Spring(duration: 0.45, bounce: 0.3),
      () => setState(() => _season = season),
    ),
    child: Stack(
      children: [
        if (season == _season)
          Positioned.fill(
            child: Matched(
              id: 'selection',
              namespace: _namespace,
            ),
          ),
        _Label(season),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Matched(
        id: 'selection',
        namespace: _namespace,
        role: MatchRole.follower,
        child: const _Pill(),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (final season in _seasons) _tab(season)],
      ),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const _yellow = GlassDynamicColor.withBrightness(
  color: Color(0xFFFFD60A),
  darkColor: Color(0xFF8A6A00),
);

class const _Pill() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 84,
    height: 38,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: GlassDynamicColor.resolve(_yellow, context),
      ),
    ),
  );
}

class const _Label(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: GlassDynamicColor.resolve(GlassColors.label, context),
      ),
    ),
  );
}

const demo = Demo(
  child: FittedBox(fit: BoxFit.scaleDown, child: Seasons()),
  height: 220,
  zoom: 2,
);
