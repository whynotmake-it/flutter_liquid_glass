import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/glass_appearance.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_shadow.dart';
import 'package:liquid_glass_renderer/src/painting/raw_layer_frame.dart';
import 'package:liquid_glass_renderer/src/rendering/full_glass.dart';
import 'package:liquid_glass_renderer/src/rendering/geometry_render_link.dart';
import 'package:liquid_glass_renderer/src/rendering/glass_place.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/widgets/consolidated_fake_glass_layer.dart';
import 'package:liquid_glass_renderer/src/widgets/glass_host.dart';
import 'package:liquid_glass_renderer/src/widgets/glass_pixel_ratio.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_blend_group.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_precache.dart';
import 'package:liquid_glass_renderer/src/widgets/liquid_glass_render_scope.dart';
import 'package:liquid_glass_renderer/src/widgets/platform_blur.dart';

const LiquidGlassBackdrop _defaultBackdrop = LiquidGlassBackdrop.read();

/// Represents a layer of multiple `LiquidGlass` shapes or
/// [LiquidGlassBlendGroup]s that have shared [GlassOptics] and will be
/// rendered together.
///
/// If you create a `LiquidGlassLayer` with one or more `LiquidGlass` or
/// [LiquidGlassBlendGroup] widgets, the liquid glass effect will be rendered
/// where this layer is.
///
/// Widgets between the layer and its `LiquidGlass` widgets that paint, such
/// as a colored background, paint over the glass: the layer draws all of its
/// glass before its child.
///
/// A layer draws up to three iOS 27 looks exactly, a look being the glass's
/// kind and its size, which changes the look between 64 and 160 points.
/// Glass past them draws with the look nearest its own, and debug builds
/// say so: give glass of many sizes or kinds layers of its own.
///
/// ## Example
///
/// ```dart
/// Widget build(BuildContext context) {
///   return LiquidGlassLayer(
///     child: Column(
///       children: [
///         LiquidGlass(
///           shape: LiquidRoundedSuperellipse(
///             radius: 10,
///           ),
///           child: const SizedBox.square(
///             dimension: 100,
///           ),
///         ),
///         const SizedBox(height: 100),
///         LiquidGlassBlendGroup(
///           blend: 20,
///           child: Row(
///             children: [
///               LiquidGlass(
///                 shape: const LiquidOval(),
///                 child: const SizedBox.square(
///                   dimension: 100,
///                 ),
///               ),
///               LiquidGlass(
///                 shape: const LiquidRoundedSuperellipse(
///                   radius: 20,
///                 ),
///                 child: const SizedBox.square(
///                   dimension: 100,
///                 ),
///               ),
///             ],
///           ),
///         ),
///       ],
///     ),
///   );
/// }
/// ```
class RawGlassLayer extends StatefulWidget {
  /// Creates a layer of [settings] over [child].
  const RawGlassLayer({
    required this.child,
    this.settings,
    this.defaultAppearance,
    this.shadows = const [],
    this.fake = false,
    this.field,
    this.backdrop = _defaultBackdrop,
    this.lens,
    super.key,
  }) : frame = null;

  /// Creates a layer whose settings, field, default appearance and shadows
  /// follow [frame].
  ///
  /// Every notification writes the new frame straight into the layer's
  /// render object, real or fake, so the glass the layer draws shows it in
  /// the same frame, its shapes that set no appearance or shadows of their
  /// own included; nothing rebuilds. A frame's content blur
  /// (`LiquidGlassLayerFrame.contentBlurSigma`) blurs the layer's glass and
  /// child together where its glass reads a copy of what lies under it. Widgets
  /// below that read the settings or the default appearance from the tree
  /// ([settingsOf], a nested `LiquidGlass` that opens its own layer, the
  /// fade of a `LiquidGlass`'s child that sets no appearance) see those of
  /// the frame the layer last built with.
  const RawGlassLayer.live({
    required ValueListenable<RawLayerFrame> this.frame,
    required this.child,
    this.fake = false,
    this.backdrop = _defaultBackdrop,
    super.key,
  }) : settings = null,
       field = null,
       defaultAppearance = null,
       shadows = const [],
       lens = null;

  /// The subtree in which you should include at least one `LiquidGlass` widget.
  ///
  /// The `LiquidGlassLayer` will automatically register all `LiquidGlass`
  /// widgets in the subtree as shapes and render them.
  final Widget child;

  /// The settings for the liquid glass effect for all shapes in this layer.
  ///
  /// When omitted, `const GlassOptics()`, iOS 27 regular glass's
  /// lens and blur; the brightness of glass given
  /// neither settings nor [defaultAppearance] follows the platform through
  /// its default appearance. A layer made with [RawGlassLayer.live] takes
  /// them from its frame.
  final GlassOptics? settings;

  /// Appearance inherited by shapes that do not provide an override.
  ///
  /// When omitted, the iOS 27 regular appearance follows the ambient
  /// platform brightness and Increase Contrast setting
  /// ([MediaQuery.highContrastOf]). A layer made with [RawGlassLayer.live]
  /// takes it from its frame.
  final GlassAppearance? defaultAppearance;

  /// The shadows its shapes that set none of their own cast; a layer made
  /// with [RawGlassLayer.live] takes them from its frame.
  final List<ShapeShadow> shadows;

  /// Whether the layer draws fake glass: its backdrop blurred and filtered
  /// inside its shapes and their surfaces drawn analytically, without
  /// refraction.
  ///
  /// The layer also draws fake glass while full glass loads and where it
  /// does not draw, for example on Skia ([liquidGlassSupport]).
  final bool fake;

  /// The distance field of the one body this layer's shapes form, when the
  /// caller has fused them already.
  ///
  /// The layer then shades the body the field describes instead of its
  /// shapes' outlines and blend groups, and casts its shadows by the
  /// field's edge. See [LiquidGlassField].
  final LiquidGlassField? field;

  /// Where the glass takes what it shows through: read behind the layer by
  /// default, or a backdrop the caller knows. See [LiquidGlassBackdrop].
  ///
  /// A layer that draws fake glass reads what is behind it whatever this
  /// says.
  final LiquidGlassBackdrop backdrop;

  /// The frames of a layer made with [RawGlassLayer.live], or null for
  /// one that uses [settings], [field] and [defaultAppearance].
  final ValueListenable<RawLayerFrame>? frame;

  /// The law a lifted lens's optics follow at its short side, which then
  /// stand in for [settings]; a live layer takes its frame's.
  final GlassOpticsLaw? lens;

  /// The settings of the nearest `LiquidGlassLayer` above [context], which
  /// its glass draws with, or null where there is no layer; [context]
  /// rebuilds when they change. Under a layer made with
  /// [RawGlassLayer.live] they are those of the frame the layer last
  /// built with: its frames rebuild nothing.
  static GlassOptics? maybeSettingsOf(BuildContext context) =>
      LiquidGlassRenderScope.maybeSettingsOf(context);

  /// The settings of the nearest `LiquidGlassLayer` above [context], which
  /// its glass draws with; [context] rebuilds when they change, and under a
  /// live layer they are as [maybeSettingsOf] says.
  ///
  /// There must be such a layer: [maybeSettingsOf] gives null where there is
  /// none.
  static GlassOptics settingsOf(BuildContext context) =>
      maybeSettingsOf(context) ?? (throw noLiquidGlassLayerError(context));

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('settings', settings, defaultValue: null))
      ..add(
        DiagnosticsProperty(
          'defaultAppearance',
          defaultAppearance,
          defaultValue: null,
        ),
      )
      ..add(IterableProperty('shadows', shadows, ifEmpty: null))
      ..add(FlagProperty('fake', value: fake, ifTrue: 'fake'))
      ..add(DiagnosticsProperty('field', field, defaultValue: null))
      ..add(
        DiagnosticsProperty(
          'backdrop',
          backdrop,
          defaultValue: _defaultBackdrop,
        ),
      )
      ..add(DiagnosticsProperty('frame', frame, defaultValue: null));
  }

  @override
  State<RawGlassLayer> createState() => _LiquidGlassLayerState();
}

class _LiquidGlassLayerState extends State<RawGlassLayer> {
  final _link = GeometryRenderLink();

  static bool _loggedFallback = false;

  // Fake and real subtrees never coexist, so one key keeps the user's subtree
  // alive across a renderer swap without ever being mounted twice.
  final _childKey = GlobalKey(debugLabel: 'LiquidGlassLayer.child');

  // The layer's render object, real or fake, which a live frame is written
  // into.
  final _layerKey = GlobalKey(debugLabel: 'LiquidGlassLayer.layer');

  GlassOptics get _settings =>
      widget.frame?.value.settings ?? widget.settings ?? const GlassOptics();

  LiquidGlassField? get _field => widget.frame?.value.field ?? widget.field;

  GlassOpticsLaw? get _lens =>
      widget.frame == null ? widget.lens : widget.frame!.value.lens;

  double get _blur => widget.frame?.value.blur ?? 0;

  late GlassAppearance _platformAppearance;
  Brightness? _platformBrightness;
  bool _platformContrast = false;

  GlassAppearance get _defaultAppearance => withPlatformBlur(
    widget.frame?.value.defaultAppearance ??
        widget.defaultAppearance ??
        _platformAppearance,
  );

  List<ShapeShadow> get _shadows => switch (widget.frame) {
    final frame? => frame.value.shadows ?? const [],
    null => widget.shadows,
  };

  void _onLiveFrame() {
    if (_layerKey.currentContext?.findRenderObject()
        case final LiquidGlassRenderObject layer) {
      layer
        ..lens = _lens
        ..settings = _settings
        ..field = _field
        ..defaultAppearance = _defaultAppearance
        ..defaultShadows = _shadows
        ..blur = _blur;
    }
  }

  void _onFullGlass() {
    if (!widget.fake) setState(() {});
  }

  void _logFallback(String reason) {
    if (!kDebugMode || _loggedFallback) return;
    _loggedFallback = true;
    debugPrint(
      'liquid_glass_renderer: LiquidGlassLayer draws fake glass. '
      '$reason Enable Impeller and Flutter GPU for the full glass effect.',
    );
  }

  @override
  void initState() {
    super.initState();
    FullGlass.state.addListener(_onFullGlass);
    widget.frame?.addListener(_onLiveFrame);
  }

  @override
  void didUpdateWidget(covariant RawGlassLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.frame, widget.frame)) {
      oldWidget.frame?.removeListener(_onLiveFrame);
      widget.frame?.addListener(_onLiveFrame);
    }
  }

  @override
  void dispose() {
    FullGlass.state.removeListener(_onFullGlass);
    widget.frame?.removeListener(_onLiveFrame);
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    if (brightness != _platformBrightness ||
        highContrast != _platformContrast) {
      _platformBrightness = brightness;
      _platformContrast = highContrast;
      _platformAppearance = GlassAppearance(
        colorModel: Ios27RegularLook(
          brightness: brightness,
          highContrast: highContrast,
        ),
      );
    }
    final defaultAppearance = _defaultAppearance;
    final glass = widget.fake ? null : FullGlass.state.value;
    switch (glass) {
      case FullGlassPending():
        FullGlass.loadAfterFrame();
      case FullGlassUnavailable(:final reason):
        _logFallback(reason);
      case FullGlassReady() || null:
        break;
    }
    final layer = glass is FullGlassReady
        ? _buildLayer(glass, defaultAppearance)
        : _buildFakeLayer(
            defaultAppearance: defaultAppearance,
            shadows: _shadows,
            settings: _settings,
            child: KeyedSubtree(key: _childKey, child: widget.child),
          );
    return layer;
  }

  Widget _buildLayer(FullGlassReady glass, GlassAppearance defaultAppearance) {
    return RepaintBoundary(
      child: LiquidGlassRenderScope(
        settings: _settings,
        defaultAppearance: defaultAppearance,
        shadows: _shadows,
        child: GlassHost(
          place: OnLayer(_link),
          child: _RawShapes(
            key: _layerKey,
            glass: glass,
            field: _field,
            solidBackdrop: switch (widget.backdrop) {
              LiquidGlassSolidBackdrop(:final color) => color,
              LiquidGlassReadBackdrop() => null,
            },
            settings: _settings,
            lens: _lens,
            blur: _blur,
            defaultAppearance: defaultAppearance,
            shadows: _shadows,
            link: _link,
            child: KeyedSubtree(key: _childKey, child: widget.child),
          ),
        ),
      ),
    );
  }

  Widget _buildFakeLayer({
    required GlassAppearance defaultAppearance,
    required List<ShapeShadow> shadows,
    required GlassOptics settings,
    required Widget child,
  }) {
    // A boundary of its own, as the real layer has: ancestor motion moves
    // the retained surfaces without recording them again.
    return RepaintBoundary(
      child: LiquidGlassRenderScope(
        settings: settings,
        defaultAppearance: defaultAppearance,
        shadows: shadows,
        fake: true,
        child: GlassHost(
          place: OnLayer(_link),
          child: ConsolidatedFakeGlassLayer(
            key: _layerKey,
            link: _link,
            settings: settings,
            lens: _lens,
            blur: _blur,
            defaultAppearance: defaultAppearance,
            shadows: shadows,
            field: _field,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _RawShapes extends SingleChildRenderObjectWidget {
  const _RawShapes({
    required this.glass,
    required this.field,
    required this.solidBackdrop,
    required this.settings,
    required this.lens,
    required this.blur,
    required this.defaultAppearance,
    required this.shadows,
    required Widget super.child,
    required this.link,
    super.key,
  });

  final FullGlassReady glass;
  final LiquidGlassField? field;

  final Color? solidBackdrop;
  final GlassOptics settings;
  final GlassOpticsLaw? lens;
  final double blur;
  final GlassAppearance defaultAppearance;
  final List<ShapeShadow> shadows;
  final GeometryRenderLink link;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderLiquidGlassLayer(
        glass: glass,
        devicePixelRatio: glassDevicePixelRatioOf(context),
        settings: settings,
        defaultAppearance: defaultAppearance,
        defaultShadows: shadows,
        link: link,
      )
      ..lens = lens
      ..blur = blur
      ..field = field
      ..solidBackdrop = solidBackdrop
      ..backdropGroup = BackdropGroup.of(context)?.backdropKey;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLiquidGlassLayer renderObject,
  ) {
    renderObject
      ..link = link
      ..devicePixelRatio = glassDevicePixelRatioOf(context)
      ..lens = lens
      ..blur = blur
      ..settings = settings
      ..defaultAppearance = defaultAppearance
      ..defaultShadows = shadows
      ..field = field
      ..solidBackdrop = solidBackdrop
      ..backdropGroup = BackdropGroup.of(context)?.backdropKey;
  }
}
