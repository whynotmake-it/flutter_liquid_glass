import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/rendering.dart';

// #docregion
// #docregion look
class const Ground({super.key, required final Color color, super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => RenderGround(color);

  @override
  void updateRenderObject(BuildContext context, RenderGround renderObject) =>
      renderObject.color = color;
}

class RenderGround(var Color _color) extends RenderProxyBox {
  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.addLayer(LiquidGlassGroundLayer(offset & size, color: _color));
    super.paint(context, offset);
  }
}
// #enddocregion look

class const PhotoPager({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PageView(
    children: const [
      Ground(
        color: Color(0xFFE3F0E6),
        child: PhotoPage('The lake', photo: Photo.alpine),
      ),
      Ground(
        color: Color(0xFFF7E8DC),
        child: PhotoPage('The garden', photo: Photo.bloom),
      ),
    ],
  );
}
// #enddocregion

class const PhotoPage(
  final String name, {
  super.key,
  required final Photo photo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        Text(
          name,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1B2A22),
          ),
        ),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRSuperellipse(
                borderRadius: BorderRadius.circular(32),
                child: Image(image: photo.image, fit: BoxFit.cover),
              ),
              const Align(
                alignment: Alignment(0, 0.82),
                child: LiquidGlassLayer(
                  child: LiquidGlass(
                    shape: LiquidRoundedSuperellipse(radius: 34),
                    child: SizedBox(
                      width: 210,
                      height: 68,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Icon(CupertinoIcons.heart, color: Color(0xFFFFFFFF)),
                          Icon(
                            CupertinoIcons.share,
                            color: Color(0xFFFFFFFF),
                          ),
                          Icon(CupertinoIcons.trash, color: Color(0xFFFFFFFF)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

const demo = Demo(
  child: PhotoPager(),
  frame: DemoFrame.bare,
  width: 440,
  height: 460,
  brightness: Brightness.dark,
);
