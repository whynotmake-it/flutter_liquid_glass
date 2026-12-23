import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BareMenu(final MenuMotion motion, {super.key})
    extends StatefulWidget {
  static const room = Size(230, 250);
  static const button = Rect.fromLTWH(172, 10, 48, 48);
  static const items = ['Rename', 'Duplicate', 'Move', 'Archive'];

  @override
  State<BareMenu> createState() => _BareMenuState();
}

class _BareMenuState() extends State<BareMenu> {
  // #docregion frame
  late final _glass = MotionSelect(widget.motion).select((menu) {
    if (!menu.isPresented) return const GlassFrame(rect: BareMenu.button);
    final MenuBody(:shape, :outline) = menu.rootBody;
    if (outline != null) return GlassFrame(outline: outline);
    return GlassFrame(
      rect: shape.outerRect,
      shape: LiquidRoundedSuperellipse(radius: shape.tlRadiusX),
    );
  });
  // #enddocregion frame
  late final _body = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented ? menu.rootBody.shape : RRect.zero,
  );
  late final _contentPlace = MotionSelect(widget.motion).select(
    (menu) => menu.contentRect.topLeft,
  );
  late final _contentScale = MotionSelect(widget.motion)
      .select((menu) => menu.contentScale);
  late final _content = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented ? menu.contentOpacity.clamp(0.0, 1.0) : 0.0,
  );
  late final _glyphPlace = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented
        ? menu.buttonBlob.rect.center - BareMenu.button.center
        : Offset.zero,
  );
  late final _glyph = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented ? menu.buttonLookOpacity.clamp(0.0, 1.0) : 1.0,
  );

  void _toggle() {
    final menu = widget.motion;
    final now = menu.clock.now;
    menu.isOpen ? menu.close(now) : menu.open(now);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: SizedBox.fromSize(
        size: BareMenu.room,
        child: Stack(
          children: [
            Positioned.fill(
              child: GlassSurface.live(
                frame: _glass,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned.fromRect(
              rect: BareMenu.button,
              child: MotionTransition(
                offset: _glyphPlace,
                opacity: _glyph,
                child: const Icon(CupertinoIcons.ellipsis, size: 24),
              ),
            ),
            ClipRRect(
              clipper: MenuClip(_body),
              child: MotionTransition(
                offset: _contentPlace,
                scale: _contentScale,
                alignment: Alignment.topLeft,
                opacity: _content,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: widget.motion.metrics.topInset,
                    horizontal: widget.motion.metrics.plainTitleStart,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in BareMenu.items)
                        SizedBox(
                          height: widget.motion.rowHeight,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: 1,
                            child: Text(item),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class MenuClip(final ValueListenable<RRect> body) extends CustomClipper<RRect> {
  this : super(reclip: body);

  @override
  RRect getClip(Size size) => body.value;

  @override
  bool shouldReclip(MenuClip oldClipper) => oldClipper.body != body;
}
// #enddocregion

class const MenuDemo({super.key}) extends StatefulWidget {
  @override
  State<MenuDemo> createState() => _MenuDemoState();
}

class _MenuDemoState() extends State<MenuDemo> {
  final _motion = MenuMotion(
    source: MenuSource(BareMenu.button),
    bounds: BareMenu.room,
    itemCount: BareMenu.items.length,
    metrics: const GlassMenuMetrics(width: 160),
  );

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      lines: [
        Line('Progress', GlassColors.systemBlue, () => _motion.progress),
        Line('Content', GlassColors.systemOrange, () => _motion.contentOpacity),
        Line('Glyph', GlassColors.systemPink, () => _motion.buttonLookOpacity),
      ],
    ),
    child: BareMenu(_motion),
  );
}

const demo = Demo(
  child: MenuDemo(),
  frame: DemoFrame.bare,
  height: 400,
  zoom: 1.35,
  narrowest: 480,
);
