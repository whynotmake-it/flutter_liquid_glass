import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart' show PresentationContext;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/src/stage/backdrop.dart';
import 'package:glass_docs_demos/src/stage/demo.dart';

/// Shows [demo] in its frame, filling the box it is given: the one stage the
/// site's live views, the recordings and the tests share.
class const DemoHost({
  required final Demo demo,
  final GlassRenderer renderer = const AdaptiveGlassRenderer(),
  final GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),

  /// The color of [Backdrop.page]; the site's own when null.
  final Color? pageColor,

  /// Whether the view already draws its content at the size of the box, as
  /// the recorder's does by a higher pixel ratio, which draws the glass as a
  /// sharper screen would.
  final bool isZoomed = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      isZoomed ? _app() : _Scaled(demo, _app());

  Widget _app() => WidgetsApp(
    color: const Color(0xFF007AFF),
    debugShowCheckedModeBanner: false,
    builder: (context, _) => GlassScope(
      renderer: renderer,
      theme: const GlassThemeData(fontFamily: 'Inter'),
      traits: traits.copyWith(brightness: demo.brightness),
      child: PageColor(
        color: demo.brightness == null ? pageColor : null,
        child: ScrollConfiguration(
          behavior: const _TouchScrolling(),
          child: _Frame(demo),
        ),
      ),
    ),
  );
}

/// Draws [child] [Demo.zoom] times its size, and smaller than that in a box
/// that would leave it less room than it needs.
class const _Scaled(final Demo demo, final Widget child)
    extends StatelessWidget {
  double _scaleIn(Size box) {
    final Size(:width, :height) = demo.size / demo.zoom;
    final across = switch (demo.frame) {
      DemoFrame.phone => width,
      _ => math.min(width, demo.narrowest),
    };
    final down = switch (demo.frame) {
      DemoFrame.stage || DemoFrame.bare => box.height / height,
      DemoFrame.phone || DemoFrame.window => double.infinity,
    };
    return math.min(demo.zoom, math.min(box.width / across, down));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = _scaleIn(constraints.biggest);
      return FittedBox(
        fit: BoxFit.fill,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context) * scale,
          ),
          child: SizedBox.fromSize(
            size: constraints.biggest / scale,
            child: child,
          ),
        ),
      );
    },
  );
}

class const _Frame(final Demo demo) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(
            size: constraints.biggest,
            padding: demo.frame.insets,
            viewPadding: demo.frame.insets,
          )
          .applyDisplayCornerRadii(demo.frame.corners),
      child: GlassEnvironmentOverride(
        formFactor: demo.frame == DemoFrame.window
            ? GlassFormFactor.tablet
            : GlassFormFactor.phone,
        horizontalSizeClass:
            demo.frame == DemoFrame.window &&
                constraints.maxWidth >= GlassEnvironment.regularWidthFrom
            ? GlassSizeClass.regular
            : GlassSizeClass.compact,
        verticalSizeClass: GlassSizeClass.regular,
        child: ClipRect(
          child: GlassToaster(
            child: ColoredBox(
              color: PageColor.of(context),
              child: PresentationContext(
                child: Navigator(
                  onGenerateRoute: (settings) => GlassPageRoute<void>(
                    settings: settings,
                    builder: (context) => _Page(demo),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const _Page(final Demo demo) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (demo.frame) {
    DemoFrame.bare => demo.child,
    DemoFrame.phone || DemoFrame.window => Stack(
      fit: StackFit.expand,
      children: [demo.backdrop.build(context), demo.child],
    ),
    DemoFrame.stage => Stack(
      fit: StackFit.expand,
      children: [
        demo.backdrop.build(context),
        Padding(
          padding: demo.padding,
          child: Center(child: demo.child),
        ),
      ],
    ),
  };
}

/// Scrolls as on a phone wherever the page is read: any pointer drags, the
/// ends stretch and no scrollbar shows.
class const _TouchScrolling() extends ScrollBehavior {
  @override
  TargetPlatform getPlatform(BuildContext context) => TargetPlatform.iOS;

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
