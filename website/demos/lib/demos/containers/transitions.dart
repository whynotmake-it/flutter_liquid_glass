import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Transitions({super.key}) extends StatefulWidget {
  @override
  State<Transitions> createState() => _TransitionsState();
}

class _TransitionsState() extends State<Transitions> {
  var _shown = true;

  // #docregion look
  Widget _sample(GlassIslandTransition transition) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      GlassContainer(
        spacing: 24,
        child: SizedBox(
          width: 122,
          height: 56,
          child: Row(
            spacing: 10,
            children: [
              _island(CupertinoIcons.bell_fill),
              if (_shown)
                _island(CupertinoIcons.sparkles, transition: transition),
            ],
          ),
        ),
      ),
      Text(transition.name, style: const TextStyle(color: Color(0xFFFFFFFF))),
    ],
  );

  Widget _island(
    IconData icon, {
    GlassIslandTransition transition = GlassIslandTransition.matched,
  }) => GlassIsland(
    key: ValueKey(icon),
    id: icon,
    transition: transition,
    child: SizedBox.square(dimension: 56, child: Icon(icon)),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 22,
    children: [
      Wrap(
        spacing: 24,
        runSpacing: 16,
        children: GlassIslandTransition.values.map(_sample).toList(),
      ),
      GlassButton(
        onPressed: () => setState(() => _shown = !_shown),
        child: Text(_shown ? 'Take away' : 'Bring back'),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Transitions(),
  backdrop: Backdrop.aurora,
  height: 320,
  zoom: 1.6,
  narrowest: 475,
);
