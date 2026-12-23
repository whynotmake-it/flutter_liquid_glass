import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/frame_meter.dart';
import 'package:apple_liquid_glass_example/home.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:flutter/widgets.dart';

class const GalleryApp({
  final GallerySettings settings = const GallerySettings(),

  /// Holds the settings instead of the app, for a caller that reads or
  /// changes them.
  final ValueNotifier<GallerySettings>? notifier,

  /// The page the app opens on.
  final Widget home = const GalleryHome(),
  super.key,
}) extends StatefulWidget {
  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState() extends State<GalleryApp> {
  late final _settings = widget.notifier ?? ValueNotifier(widget.settings);

  @override
  void dispose() {
    if (widget.notifier == null) _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GallerySettingsScope(
    notifier: _settings,
    child: ValueListenableBuilder(
      valueListenable: _settings,
      builder: (context, settings, _) => WidgetsApp(
        title: 'Liquid Glass',
        color: settings.accent.light,
        debugShowCheckedModeBanner: false,
        pageRouteBuilder: <T>(routeSettings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: routeSettings),
        builder: (context, child) => GlassScope(
          renderer: settings.renderer.renderer,
          theme: GlassThemeData(primaryColor: settings.accent.color),
          traits: GlassTraitsOverrideData(
            brightness: settings.brightness,
            reduceTransparency: settings.reduceTransparency ? true : null,
            showBorders: settings.showBorders ? true : null,
            prefersCrossFade: settings.crossFade ? true : null,
            glassSliderPosition: settings.glassTint,
          ),
          child: FrameMeter(
            shown: settings.frameMeter,
            child: const bool.fromEnvironment('GLASS_REPORT_OVERLAY')
                ? LiquidGlassReportOverlay(
                    child: _Ambient(
                      child: GlassToaster(
                        child: _Posed(pose: settings.pose, child: child!),
                      ),
                    ),
                  )
                : _Ambient(
                    child: GlassToaster(
                      child: _Posed(pose: settings.pose, child: child!),
                    ),
                  ),
          ),
        ),
        home: widget.home,
      ),
    ),
  );
}

/// The window as [pose] says, for every route of the app: the iPhone Duo's
/// column and status cluster on the right, a fold half open down the
/// middle, an iPad window's buttons or a desktop window's.
class const _Posed({
  required final GalleryPose pose,
  required final Widget child,
}) extends StatelessWidget {
  static const double _column = 84;
  static const double _clusterHeight = 124;
  static const double _crease = 40;
  static const double _iPadButtons = 62;
  static const double _desktopButtons = 78;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final buttonsLine = media.padding.top + GlassWindowControls.rowCenter;
    final column = pose == GalleryPose.duoColumn;
    // One tree for every pose: the root navigator moved under other
    // parents would carry its semantics into the tree it left.
    return MediaQuery(
      data: switch (pose) {
        GalleryPose.duoColumn => media.copyWith(
          padding: media.padding.copyWith(top: 0, right: _column),
          viewPadding: media.viewPadding.copyWith(top: 0, right: _column),
        ),
        GalleryPose.halfOpen => media.copyWith(
          displayFeatures: [
            DisplayFeature(
              bounds: Rect.fromLTWH(
                (size.width - _crease) / 2,
                0,
                _crease,
                size.height,
              ),
              type: DisplayFeatureType.fold,
              state: DisplayFeatureState.postureHalfOpened,
            ),
          ],
        ),
        _ => media,
      },
      child: GlassEnvironmentOverride(
        formFactor: switch (pose) {
          GalleryPose.duoColumn => GlassFormFactor.phone,
          GalleryPose.iPadWindow => GlassFormFactor.tablet,
          GalleryPose.desktopWindow => GlassFormFactor.desktop,
          _ => null,
        },
        horizontalSizeClass: column
            ? size.width >= GlassEnvironment.phoneRegularWidthFrom
                  ? GlassSizeClass.regular
                  : GlassSizeClass.compact
            : null,
        verticalSizeClass: column
            ? size.height < GlassEnvironment.phoneCompactHeightBelow
                  ? GlassSizeClass.compact
                  : GlassSizeClass.regular
            : null,
        windowControls: switch (pose) {
          GalleryPose.iPadWindow => GlassWindowControls(
            left: _iPadButtons,
            lineCenter: buttonsLine,
          ),
          GalleryPose.desktopWindow => GlassWindowControls(
            left: _desktopButtons,
            lineCenter: buttonsLine,
          ),
          _ => null,
        },
        barColumn: column
            ? const GlassBarColumn(
                side: GlassBarColumnSide.right,
                reservedWidth: _column,
              )
            : null,
        occlusions: column
            ? [Rect.fromLTWH(size.width - _column, 0, _column, _clusterHeight)]
            : null,
        child: child,
      ),
    );
  }
}

/// The text and icon style of everything the gallery draws itself.
class const _Ambient({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      IconTheme.merge(data: const IconThemeData(size: 22), child: child);
}
