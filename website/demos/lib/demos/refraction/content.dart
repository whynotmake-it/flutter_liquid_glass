import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';

// #docregion
class const Ranges({super.key}) extends StatefulWidget {
  @override
  State<Ranges> createState() => _RangesState();
}

class _RangesState() extends State<Ranges> {
  static const _names = ['Day', 'Week', 'Month', 'Year'];
  static const _glass = LiquidGlassSettings.ios27Lens(lift: 1);

  final _lens = ValueNotifier(const Rect.fromLTWH(0, 0, 176, 112));

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (drag) => _lens.value = Rect.fromLTWH(
        (_lens.value.left + drag.delta.dx).clamp(0, 504),
        0,
        176,
        112,
      ),
      child: SizedBox(
        width: 680,
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const LiquidGlassLayer(
              child: LiquidGlass(
                shape: LiquidRoundedSuperellipse.capsule,
                child: SizedBox(width: 680, height: 84),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: _lens,
              builder: (context, lens, glass) =>
                  Positioned.fromRect(rect: lens, child: glass!),
              child: const LiquidGlassLayer(
                settings: _glass,
                child: LiquidGlass(
                  shape: LiquidRoundedSuperellipse.capsule,
                  child: SizedBox.expand(),
                ),
              ),
            ),
            Positioned.fill(
              child: BentUnder(
                lens: _lens,
                glass: _glass,
                child: Row(
                  children: [
                    for (final name in _names)
                      Expanded(
                        child: Text(
                          name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: CupertinoColors.label.resolveFrom(context),
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _lens.dispose();
    super.dispose();
  }
}

/// Its child, shown the way a lens over it shows it.
class const BentUnder({
  required final ValueListenable<Rect> lens,
  required final LiquidGlassSettings glass,
  required super.child,
  super.key,
}) extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBentUnder(
    lens,
    glass,
    MediaQuery.devicePixelRatioOf(context),
  );
}

// #docregion look
class _RenderBentUnder(
  final ValueListenable<Rect> lens,
  final LiquidGlassSettings glass,
  final double devicePixelRatio,
) extends RenderProxyBox {
  final _bent = LiquidGlassBentContent();

  @override
  void paint(PaintingContext context, Offset offset) {
    final capsule = RRect.fromRectAndRadius(
      lens.value,
      Radius.circular(lens.value.shortestSide / 2),
    );
    context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(capsule),
      super.paint,
    );
    _bent.paint(
      context,
      offset,
      rect: lens.value.shift(offset),
      radius: capsule.blRadiusX,
      bends: const [LiquidGlassContentBend(amount: 20, depth: 32)],
      parting: liquidGlassLensOf(glass, shortSide: lens.value.shortestSide),
      devicePixelRatio: devicePixelRatio,
      content: super.paint,
    );
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    lens.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    lens.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _bent.dispose();
    super.dispose();
  }
}
// #enddocregion look
// #enddocregion

const demo = Demo(child: Ranges(), backdrop: Backdrop.dunes, height: 260);
