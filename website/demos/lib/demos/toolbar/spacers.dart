import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum Spread(final String name) {
  together('Together'),
  apart('Apart'),
  ends('Ends'),
  even('Even'),
}

class const SketchPage({super.key}) extends StatefulWidget {
  @override
  State<SketchPage> createState() => _SketchPageState();
}

class _SketchPageState() extends State<SketchPage> {
  var _spread = Spread.together;

  // #docregion look
  static final _pen = GlassBarButton(
    icon: const Icon(CupertinoIcons.pencil_outline),
    semanticLabel: 'Pen',
    onPressed: () {},
  );
  static final _brush = GlassBarButton(
    icon: const Icon(CupertinoIcons.paintbrush),
    semanticLabel: 'Brush',
    onPressed: () {},
  );
  static final _undo = GlassBarButton(
    icon: const Icon(CupertinoIcons.arrow_uturn_left),
    semanticLabel: 'Undo',
    onPressed: () {},
  );

  List<GlassBarEntry> get _items => switch (_spread) {
    Spread.together => [_pen, _brush, _undo],
    Spread.apart => [_pen, _brush, const GlassBarSpacer(), _undo],
    Spread.ends => [_pen, _brush, const GlassBarSpacer.flexible(), _undo],
    Spread.even => [
      _pen,
      const GlassBarSpacer.flexible(),
      _brush,
      const GlassBarSpacer.flexible(),
      _undo,
    ],
  };
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    toolbar: GlassToolbar(items: _items),
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: GlassSegmentedControl<Spread>(
              segments: [
                for (final spread in Spread.values)
                  GlassSegment(value: spread, label: Text(spread.name)),
              ],
              groupValue: _spread,
              onChanged: (spread) => setState(() => _spread = spread),
            ),
          ),
          Expanded(
            child: Image(
              image: Photo.dunes.image,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: SketchPage(), frame: DemoFrame.phone, height: 340);
