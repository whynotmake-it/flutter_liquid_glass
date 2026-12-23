import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

/// An app's window on a desktop, with an edge to drag it wider by.
class const AppWindow({
  required final Widget child,
  final double startWidth = 380,
  super.key,
}) extends StatefulWidget {
  @override
  State<AppWindow> createState() => _AppWindowState();
}

class _AppWindowState() extends State<AppWindow> {
  static const _margin = 24.0;
  static const _narrowest = 340.0;
  static const _insets = EdgeInsets.only(top: 10, bottom: 10);

  late var _width = widget.startWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final widest = box.maxWidth - 2 * _margin;
      final width = math.min(math.max(_width, _narrowest), widest);
      final height = box.maxHeight - 2 * _margin;
      return Stack(
        children: [
          Positioned.fill(
            child: Image(image: Photo.aurora.image, fit: BoxFit.cover),
          ),
          Positioned(
            left: _margin,
            top: _margin,
            width: width,
            height: height,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
                shadows: const [
                  BoxShadow(
                    color: Color(0x59000000),
                    blurRadius: 40,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(26),
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: Size(width, height),
                    padding: _insets,
                    viewPadding: _insets,
                  ),
                  child: GlassEnvironmentOverride(
                    formFactor: GlassFormFactor.tablet,
                    horizontalSizeClass:
                        width >= GlassEnvironment.regularWidthFrom
                        ? GlassSizeClass.regular
                        : GlassSizeClass.compact,
                    verticalSizeClass: GlassSizeClass.regular,
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: _margin + width - 10,
            top: 0,
            bottom: 0,
            width: 26,
            child: WindowEdge(
              onDrag: (by) => setState(() => _width = width + by),
            ),
          ),
        ],
      );
    },
  );
}

/// Leaves the room of a window's title bar above [child].
class const TitleBarRoom({required final Widget child, super.key})
    extends StatelessWidget {
  static const _insets = EdgeInsets.only(top: 14);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: _insets, viewPadding: _insets),
    child: child,
  );
}

/// The edge a pointer drags a window by.
class const WindowEdge({required final ValueChanged<double> onDrag, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.resizeLeftRight,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
      child: const Align(
        alignment: Alignment(0.7, 0),
        child: SizedBox(
          width: 5,
          height: 56,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: Color(0xE6FFFFFF),
              shape: StadiumBorder(),
            ),
          ),
        ),
      ),
    ),
  );
}
