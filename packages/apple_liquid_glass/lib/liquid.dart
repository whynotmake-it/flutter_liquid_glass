/// The liquid glass renderer and the renderers built on it, the root widget
/// `GlassScope` that sets them up for an app, and the only library of the
/// package that draws with the glass package `liquid_glass_renderer`.
///
/// The others take only its values (shapes, fields, looks), which draw nothing.
///
/// For the app developer who wants the package's glass with one widget at
/// the root: `GlassScope` holds the theme, animated when it changes, the
/// renderer, liquid glass where the device draws it well, and the frame
/// rate fed by the app's scrolls. Without a scope, controls draw flat.
///
/// For the app that picks a renderer or lets its user pick one:
/// `LiquidGlassRenderer` (real glass), `FakeGlassRenderer` (blurred and
/// lit, no refraction) and `AdaptiveGlassRenderer` (real glass where the
/// device draws it well, fake glass elsewhere and on the web), set in a
/// `GlassRendererScope`, and `precacheGlass`, which readies the glass
/// before the first frame and gives what the device supports
/// (`LiquidGlassSupport`). It also publishes what the liquid renderer
/// reports of a frame for debugging (`LiquidGlassFrameReport`,
/// `LiquidGlassFrameReports`, `LiquidGlassReportOverlay`,
/// `debugPrintLiquidGlassFrameReports`).
///
/// For the author of a renderer of their own whose lenses match the
/// package's: the laws a lifted lens follows (`GlassLensContentLaw`, whose
/// bends are `LiquidGlassContentBend`s, and `GlassLensShadowLaw`), the
/// widget that bends what a lens selects over it (`LiquidLensContent`) and
/// its shadows (`GlassLensShadows`).
///
/// It declares no control, and no renderer here knows a control by name:
/// what a body needs arrives as data in its description. Nothing but the
/// umbrella imports it, so no other library picks a glass renderer for
/// the app.
library;

export 'src/liquid/adaptive.dart'
    show
        AdaptiveGlassRenderer,
        GlassRenderer,
        LiquidGlassAvailableSupport,
        LiquidGlassDeviceClass,
        LiquidGlassPendingSupport,
        LiquidGlassSupport,
        LiquidGlassUnavailableSupport,
        precacheGlass;
export 'src/liquid/frame_report.dart'
    show
        LiquidGlassFrameReport,
        LiquidGlassFrameReportCallback,
        LiquidGlassFrameReports,
        LiquidGlassReadReport,
        LiquidGlassReadSource,
        LiquidGlassReportOverlay,
        debugPrintLiquidGlassFrameReports;
export 'src/liquid/lens_content.dart'
    show GlassLensContentLaw, LiquidGlassContentBend, LiquidLensContent;
export 'src/liquid/lens_shadows.dart'
    show
        GlassLensKind,
        GlassLensShadowLaw,
        GlassLensShadows,
        GlassSurfaceDetails;
export 'src/liquid/liquid.dart' show FakeGlassRenderer, LiquidGlassRenderer;
export 'src/liquid/scope.dart'
    show
        GlassBarColumnBehavior,
        GlassKeyboardReader,
        GlassScope,
        GlassThemeData,
        GlassTraitsOverrideData,
        Spring;
