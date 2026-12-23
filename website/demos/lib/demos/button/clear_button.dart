import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LightFilter({super.key}) extends StatefulWidget {
  @override
  State<LightFilter> createState() => _LightFilterState();
}

class _LightFilterState() extends State<LightFilter> {
  final _filters = ['Low light', 'Pet safe'];

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      for (final filter in _filters)
        // #docregion look
        GlassSurface(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                GlassDefaultTextStyle(
                  role: GlassTextRole.body,
                  child: Text(filter),
                ),
                GlassClearButton.textField(
                  onPressed: () => setState(() => _filters.remove(filter)),
                  semanticLabel: 'Remove $filter',
                ),
              ],
            ),
          ),
        ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: LightFilter(),
  backdrop: Backdrop.dunes,
  height: 220,
  zoom: 2.2,
);
