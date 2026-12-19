/// The frame's composer: glass and backdrop filters drawn from copies of
/// what lies under them, in place of reading the backdrop.
///
/// It is off until an app or a widget library calls
/// `installLiquidGlassComposer`; without it every glass and every
/// `LiquidGlassBackdropFilterLayer` reads its own backdrop, as a
/// `BackdropFilter` does.
///
/// A backdrop filter anywhere in a frame makes Impeller render the whole
/// frame offscreen and split it at every read. Once installed, the composer
/// plans each view's frame after paint: it lays out copies of the layer tree
/// under glass, shares one read among glass that lies together, and holds an
/// image of a copy while what it shows rests, so a frame whose backdrop
/// effects all draw from copies renders straight to the screen.
/// `debugLiquidGlassReadsCopies` turns the copies off for tests and
/// measurements, in debug and profile builds.
///
/// `LiquidGlassUnderlay` teaches the composer how layer types of other
/// packages draw, so it can copy past them: a layer type it does not know
/// makes the glass over it read its backdrop.
///
/// What a frame's glass took: `LiquidGlassFrameReport` tells which copies of
/// the screen the frame's plan read, at what cost, for budgets held in tests
/// and for tuning; `LiquidGlassFrameReports` hands every frame's report to its
/// listeners, `debugPrintLiquidGlassFrameReports` prints them, and
/// `LiquidGlassReportOverlay` shows them over the app.
library;

export 'src/composer/backdrop_warning.dart'
    show debugWarnLiquidGlassBackdropReads;
export 'src/composer/composer_install.dart' show installLiquidGlassComposer;
export 'src/composer/frame_report.dart'
    show
        LiquidGlassFrameReport,
        LiquidGlassFrameReportCallback,
        LiquidGlassFrameReports,
        LiquidGlassReadReport,
        LiquidGlassReadSource,
        debugPrintLiquidGlassFrameReports;
export 'src/composer/glass_composer.dart' show debugLiquidGlassReadsCopies;
export 'src/composer/liquid_glass_report_overlay.dart'
    show LiquidGlassReportOverlay;
export 'src/composer/liquid_glass_underlay.dart'
    show LiquidGlassUnderlay, LiquidGlassUnderlayEffects;
