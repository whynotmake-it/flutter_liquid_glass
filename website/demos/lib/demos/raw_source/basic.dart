import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const MapStyleMenu({super.key}) extends StatefulWidget {
  @override
  State<MapStyleMenu> createState() => _MapStyleMenuState();
}

class _MapStyleMenuState() extends State<MapStyleMenu> {
  static const _styles = [
    ('Explore', CupertinoIcons.map),
    ('Satellite', CupertinoIcons.globe),
    ('Transit', CupertinoIcons.tram_fill),
  ];
  var _style = 0;

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      for (final (i, (title, icon)) in _styles.indexed)
        GlassMenuItem(
          title: title,
          icon: Icon(icon),
          state: i == _style ? GlassMenuItemState.on : GlassMenuItemState.off,
          onPressed: () => setState(() => _style = i),
        ),
    ],
    builder: (context, controller, child) => Compass(onTap: controller.open),
  );
}

/// A control of the app's own: a round pane of glass with a needle.
class const Compass({required final VoidCallback onTap, super.key})
    extends StatelessWidget {
  static const _tint = Color(0xCC0C5C63);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Map style',
    child: GestureDetector(
      onTap: onTap,
      child: const GlassSource(
        description: GlassSourceDescription(
          shape: LiquidOval(),
          tint: _tint,
          semanticLabel: 'Map style',
        ),
        child: GlassSurface(
          shape: LiquidOval(),
          glass: Glass.regular(tint: _tint),
          child: GlassSourceContent(
            child: CustomPaint(painter: _Needle(), size: Size.square(72)),
          ),
        ),
      ),
    ),
  );
}

class const _Needle() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..rotate(0.5);
    for (final (color, tip) in const [
      (Color(0xFFFF6A4D), -25.0),
      (Color(0xFFFFFFFF), 25.0),
    ]) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(0, tip),
          const Offset(8, 0),
          const Offset(-8, 0),
        ], true),
        Paint()..color = color,
      );
    }
    canvas.drawCircle(
      Offset.zero,
      2.5,
      Paint()..color = const Color(0xFF0C5C63),
    );
  }

  @override
  bool shouldRepaint(_Needle oldDelegate) => false;
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, -0.9), child: MapStyleMenu()),
  backdrop: Backdrop.coast,
  height: 420,
  zoom: 1.6,
);
