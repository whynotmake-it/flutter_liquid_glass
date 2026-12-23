import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/looks/mode_selector.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RideMode({super.key}) extends StatefulWidget {
  @override
  State<RideMode> createState() => _RideModeState();
}

class _RideModeState() extends State<RideMode> {
  static const _modes = [
    Mode(CupertinoIcons.leaf_arrow_circlepath, 'Eco', Color(0xFF22A35A)),
    Mode(CupertinoIcons.map_fill, 'Tour', Color(0xFF0A84FF)),
    Mode(CupertinoIcons.flame_fill, 'Sport', Color(0xFFF07A1F)),
    Mode(CupertinoIcons.bolt_fill, 'Turbo', Color(0xFFE8384F)),
  ];
  static const _range = [124, 86, 58, 37];

  var _mode = 0;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 340),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 8,
          children: [
            MotionNumericText(
              '${_range[_mode]}',
              style: TextStyle(
                color: GlassDynamicColor.resolve(GlassColors.label, context),
                fontSize: 44,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
              ),
            ),
            Expanded(
              child: Text(
                'km left',
                style: TextStyle(
                  color: GlassDynamicColor.resolve(
                    GlassColors.secondaryLabel,
                    context,
                  ),
                  fontSize: 19,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // #docregion look
        ModeSelector(
          modes: _modes,
          selected: _mode,
          semanticLabel: 'Ride mode',
          onChanged: (mode) => setState(() => _mode = mode),
        ),
        // #enddocregion look
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: RideMode(),
  height: 340,
  zoom: 2,
  padding: EdgeInsets.all(14),
);
