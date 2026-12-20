import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// An app's window in miniature, to stand a whole page on a bench's stage.
///
/// [home] lays out in a window [size] points large, its bars clear of the
/// round corners, under a navigator of its own, so its bars, pushes and menus
/// stay inside; the result scales down to the room there is.
class const MiniWindow({
  required final WidgetBuilder home,
  required final Size size,

  /// Whether the window is as wide as a tablet's, for a page to lay out its
  /// columns side by side.
  final bool regularWidth = false,
  super.key,
}) extends StatelessWidget {
  static const _inset = EdgeInsets.symmetric(vertical: 10);

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox.fromSize(
      size: size,
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(30),
        child: GlassEnvironmentOverride(
          formFactor: regularWidth ? GlassFormFactor.tablet : null,
          horizontalSizeClass: regularWidth
              ? GlassSizeClass.regular
              : GlassSizeClass.compact,
          verticalSizeClass: GlassSizeClass.regular,
          barColumn: GlassBarColumn.none,
          occlusions: const [],
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: size,
              padding: _inset,
              viewPadding: _inset,
              viewInsets: EdgeInsets.zero,
            ),
            child: _HomeScope(
              home: home,
              child: HeroControllerScope.none(
                child: Navigator(
                  onGenerateRoute: (settings) => GlassPageRoute<void>(
                    settings: settings,
                    builder: (context) => context
                        .dependOnInheritedWidgetOfExactType<_HomeScope>()!
                        .home(context),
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

// The home to the route it stands on, which a navigator builds once: what
// the bench changes reaches it in the same frame.
class const _HomeScope({
  required final WidgetBuilder home,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_HomeScope oldWidget) => home != oldWidget.home;
}
