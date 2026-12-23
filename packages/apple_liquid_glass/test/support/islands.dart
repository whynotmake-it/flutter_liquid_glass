import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../scenarios/scenario_support.dart';

/// Islands in a row as an app's root ([scenarioApp]), each
/// [IslandRow.letterWidth] points per letter of its id and 44 tall, [gap]
/// apart, in a container of [variant] with a spacing of 12; in a
/// MotionLayout when [slides], all in one union when [united], under Reduce
/// Motion when [reduceMotion], Prefer Cross-Fade off. An island's content,
/// keyed `content-<id>`, shows its id and [count] when one is given.
class const IslandRow({
  required final List<String> ids,
  final double gap = 8,
  final GlassContainerVariant variant = GlassContainerVariant.standard,
  final bool slides = false,
  final bool united = false,
  final bool reduceMotion = false,
  final GlassContainerController? controller,
  final ValueListenable<int>? count,
  super.key,
}) extends StatefulWidget {
  /// The width of an island per letter of its id.
  static const double letterWidth = 20;

  @override
  State<IslandRow> createState() => IslandRowState();
}

/// The ids an [IslandRow] shows now.
class IslandRowState() extends State<IslandRow> {
  late List<String> _ids = widget.ids;

  /// Shows the islands of [next] instead.
  void change(List<String> next) => setState(() => _ids = next);

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    final children = [
      for (final id in _ids) ...[
        if (id != _ids.first)
          SizedBox(key: ValueKey('gap-$id'), width: widget.gap),
        GlassIsland(
          key: ValueKey(id),
          id: id,
          union: widget.united ? 'capsule' : null,
          child: SizedBox(
            key: ValueKey('content-$id'),
            width: id.length * IslandRow.letterWidth,
            height: 44,
            child: count == null
                ? null
                : ValueListenableBuilder(
                    valueListenable: count,
                    builder: (context, count, _) => Text('$id $count'),
                  ),
          ),
        ),
      ],
    ];
    return scenarioApp(
      GlassContainer(
        spacing: 12,
        variant: widget.variant,
        controller: widget.controller,
        child: widget.slides
            ? MotionLayout(
                layoutBuilder: (context, children) =>
                    Row(mainAxisSize: MainAxisSize.min, children: children),
                children: children,
              )
            : Row(mainAxisSize: MainAxisSize.min, children: children),
      ),
      reduceMotion: widget.reduceMotion,
      prefersCrossFade: false,
    );
  }
}

/// The sigma of the blur over an island's [content] alone, from the layers
/// right above its own: 0 where none is pushed.
double contentBlurOf(WidgetTester tester, Finder content) {
  RenderObject? box = tester.renderObject(content);
  while (box != null && !box.isRepaintBoundary) {
    box = box.parent;
  }
  for (
    var layer = box?.debugLayer?.parent;
    layer != null;
    layer = layer.parent
  ) {
    switch (layer) {
      case ImageFilterLayer(:final imageFilter?):
        return double.parse(
          RegExp(r'blur\(([0-9.]+),').firstMatch('$imageFilter')!.group(1)!,
        );
      case OpacityLayer() || TransformLayer():
        continue;
      default:
        return 0;
    }
  }
  return 0;
}

/// The images of the contents of leaving islands, in their containers.
final leavingContents = find.descendant(
  of: find.byType(GlassContainer),
  matching: find.byWidgetPredicate(
    (widget) => widget.runtimeType.toString() == '_LeavingContentImage',
  ),
);

/// Expects that the content of an island that left is drawn over [rect] on
/// screen: its image centered in its box, which its body moves to where it
/// stands.
void expectLeavingContentOver(WidgetTester tester, Rect rect) {
  final painters = tester.renderObjectList<RenderBox>(leavingContents);
  final centered = Alignment.center.inscribe(
    rect.size,
    Offset.zero & painters.first.size,
  );
  expect(painters, contains(paints..drawImageRect(destination: centered)));
  expect(
    [
      for (final painter in painters)
        MatrixUtils.transformRect(painter.getTransformTo(null), centered),
    ],
    contains(rectMoreOrLessEquals(rect, epsilon: 1e-6)),
  );
}
