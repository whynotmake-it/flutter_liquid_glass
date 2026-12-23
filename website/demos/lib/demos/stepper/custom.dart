import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PotSize({super.key}) extends StatefulWidget {
  @override
  State<PotSize> createState() => _PotSizeState();
}

class _PotSizeState() extends State<PotSize> {
  static const _sizes = ['Small', 'Medium', 'Large'];
  var _at = 1;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      SizedBox(
        width: 84,
        child: GlassDefaultTextStyle(
          role: GlassTextRole.title3,
          textAlign: TextAlign.end,
          child: Text(_sizes[_at]),
        ),
      ),
      // #docregion look
      GlassStepper.custom(
        onDecrement: _at > 0 ? () => setState(() => _at--) : null,
        onIncrement: _at < _sizes.length - 1
            ? () => setState(() => _at++)
            : null,
        decrementIcon: const Icon(CupertinoIcons.chevron_down),
        incrementIcon: const Icon(CupertinoIcons.chevron_up),
        semanticLabel: 'Pot size, ${_sizes[_at]}',
        decrementSemanticLabel: 'Smaller',
        incrementSemanticLabel: 'Larger',
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(child: PotSize(), height: 220, zoom: 2.4);
