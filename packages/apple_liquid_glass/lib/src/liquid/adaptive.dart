import 'package:apple_liquid_glass/src/liquid/liquid.dart';
import 'package:apple_liquid_glass/src/liquid/underlay_layers.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/widgets.dart';

export 'package:apple_liquid_glass/surfaces.dart' show GlassRenderer;
export 'package:liquid_glass_renderer/painting.dart'
    show
        LiquidGlassAvailableSupport,
        LiquidGlassDeviceClass,
        LiquidGlassPendingSupport,
        LiquidGlassSupport,
        LiquidGlassUnavailableSupport;

/// Readies the glass before its first frame, so that an
/// [AdaptiveGlassRenderer] draws its pick from that frame on, and gives
/// what this device supports; it may be awaited before `runApp`. It is
/// [precacheLiquidGlass], whose docs say what [warmUp] costs and how
/// failures are reported, with the renderer's composer installed first, so
/// a warm-up draws the pipelines of glass over copies too.
Future<LiquidGlassSupport> precacheGlass({bool warmUp = false}) {
  useLiquidComposer();
  return precacheLiquidGlass(warmUp: warmUp);
}

/// Draws with [capable] where the renderer's fallback policy draws full
/// glass on this device and with [fallback] elsewhere: the policy is the
/// one `LiquidGlassTheme` gives its glass (`LiquidGlassFallback`, by
/// default full glass where it runs well), as `liquidGlassSupport` says.
/// [capable] draws until full glass has loaded, which the first adaptive
/// surface starts if [precacheGlass] has not. Where the engine draws no
/// shader filters, as on the web, [fallback] draws from the first frame.
///
/// While the system prefers that the app reduce its resource usage
/// (`GlassTraits.prefersReducedResourceUsage`), the policy is fake glass
/// everywhere: [fallback] draws, and full glass does not start loading.
final class const AdaptiveGlassRenderer({
  /// The renderer for a GPU that draws full glass well.
  final GlassRenderer capable = const LiquidGlassRenderer(),

  /// The renderer for any other device.
  final GlassRenderer fallback = const FakeGlassRenderer(),
}) extends GlassRenderer {
  /// Creates an adaptive renderer, by default liquid glass where it runs
  /// well and fake glass elsewhere.
  this;

  GlassRenderer _of(LiquidGlassSupport support, LiquidGlassFallback policy) =>
      switch (support) {
        _ when policy == LiquidGlassFallback.always => fallback,
        LiquidGlassPendingSupport() => capable,
        _ when policy.drawsFullGlass(support) => capable,
        _ => fallback,
      };

  @override
  Widget buildSurface(BuildContext context, GlassSurfaceDetails details) =>
      _Resolve(
        this,
        builder: (context, renderer) => renderer.buildSurface(context, details),
      );

  @override
  Widget buildGroup(BuildContext context, GlassGroupDetails details) =>
      _Resolve(
        this,
        builder: (context, renderer) => renderer.buildGroup(context, details),
      );

  @override
  Widget buildScrollEdge(
    BuildContext context,
    GlassScrollEdgeDetails details,
  ) => _Resolve(
    this,
    builder: (context, renderer) => renderer.buildScrollEdge(context, details),
  );

  @override
  Widget buildMagnifier(BuildContext context, GlassMagnifierDetails details) =>
      _Resolve(
        this,
        builder: (context, renderer) =>
            renderer.buildMagnifier(context, details),
      );

  @override
  Widget buildBackdropFill(
    BuildContext context,
    GlassBackdropFillDetails details,
  ) => _Resolve(
    this,
    builder: (context, renderer) =>
        renderer.buildBackdropFill(context, details),
  );

  @override
  bool operator ==(Object other) =>
      other is AdaptiveGlassRenderer &&
      other.capable == capable &&
      other.fallback == fallback;

  @override
  int get hashCode => Object.hash(capable, fallback);

  @override
  String toString() => 'AdaptiveGlassRenderer($capable, $fallback)';
}

class const _Resolve(
  final AdaptiveGlassRenderer adaptive, {
  required final Widget Function(BuildContext context, GlassRenderer renderer)
  builder,
}) extends StatefulWidget {
  @override
  State<_Resolve> createState() => _ResolveState();
}

class _ResolveState() extends State<_Resolve> {
  late LiquidGlassFallback _policy;

  @override
  void initState() {
    super.initState();
    liquidGlassSupport.addListener(_rebuild);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = LiquidGlassTheme.of(context).effectiveFallback;
    if (_policy != LiquidGlassFallback.always &&
        liquidGlassSupport.value is LiquidGlassPendingSupport) {
      precacheLiquidGlass().ignore();
    }
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    liquidGlassSupport.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    widget.adaptive._of(liquidGlassSupport.value, _policy),
  );
}
