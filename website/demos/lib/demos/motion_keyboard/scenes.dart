import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/motion_keyboard/_keys.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum Scene(final String title, final IconData icon) {
  morning('Morning', CupertinoIcons.sunrise_fill),
  reading('Reading', CupertinoIcons.book_fill),
  dinner('Dinner', CupertinoIcons.flame_fill),
  film('Film', CupertinoIcons.film_fill),
  night('Night', CupertinoIcons.moon_fill),
  away('Away', CupertinoIcons.car_fill),
}

class const ScenePicker({super.key}) extends StatefulWidget {
  @override
  State<ScenePicker> createState() => _ScenePickerState();
}

class _ScenePickerState() extends State<ScenePicker> {
  static const _tile = Size(116, 76);
  static const _gap = 10.0;
  static const _still = AlwaysStoppedAnimation<double>(0);

  final _zones = InputZonesController<Scene>();
  var _on = Scene.morning;

  @override
  void dispose() {
    _zones.dispose();
    super.dispose();
  }

  static Rect _rectOf(Scene scene) =>
      Offset(
        (scene.index % 3) * (_tile.width + _gap),
        (scene.index ~/ 3) * (_tile.height + _gap),
      ) &
      _tile;

  // #docregion zones
  @override
  Widget build(BuildContext context) => InputZones<Scene>(
    controller: _zones,
    arrows: InputZoneArrows.grid,
    stops: InputZoneStops.one,
    current: _on,
    zones: [
      for (final scene in Scene.values)
        InputZone(
          id: scene,
          states: {if (scene == _on) WidgetState.selected},
          interactions: [
            PressInteraction(onTap: (t) => setState(() => _on = scene)),
          ],
          semantics: SemanticsProperties(
            label: scene.title,
            button: true,
            selected: scene == _on,
          ),
        ),
    ],
    frames: _still,
    frameOf: (scene) => InputZoneFrame(_rectOf(scene)),
    child: SizedBox(
      width: 3 * _tile.width + 2 * _gap,
      height: 2 * _tile.height + _gap,
      child: Stack(
        children: [
          for (final scene in Scene.values)
            Positioned.fromRect(
              rect: _rectOf(scene),
              child: _zones.withStates(
                scene,
                (context, states) => SceneTile(scene, states: states),
              ),
            ),
        ],
      ),
    ),
  );
  // #enddocregion zones
}

class const SceneTile(
  final Scene scene, {
  required final Set<WidgetState> states,
  super.key,
}) extends StatelessWidget {
  static const _corners = BorderRadius.all(Radius.circular(22));

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: ShapeDecoration(
      shape: RoundedSuperellipseBorder(
        borderRadius: _corners,
        side: states.contains(WidgetState.focused)
            ? const BorderSide(color: Color(0xFFFFFFFF), width: 3)
            : BorderSide.none,
      ),
    ),
    child: GlassSurface(
      shape: const LiquidRoundedSuperellipse(radius: 22),
      glass: states.contains(WidgetState.selected)
          ? const Glass.regular(tint: Color(0xFFFF9500))
          : const Glass.regular(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [Icon(scene.icon, size: 22), Text(scene.title)],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: KeyCaps(
    keys: [
      (LogicalKeyboardKey.arrowLeft, 'Left'),
      (LogicalKeyboardKey.arrowUp, 'Up'),
      (LogicalKeyboardKey.arrowDown, 'Down'),
      (LogicalKeyboardKey.arrowRight, 'Right'),
      (LogicalKeyboardKey.enter, 'Enter'),
    ],
    child: ScenePicker(),
  ),
  backdrop: Backdrop.dunes,
  height: 380,
  zoom: 1.35,
);
