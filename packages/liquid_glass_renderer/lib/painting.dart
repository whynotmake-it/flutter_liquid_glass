/// Liquid glass described as values: its shape, its glass and how it meets
/// what lies behind it.
///
/// `LiquidShape` and its kinds give the outline, `LiquidGlassSettings` the
/// glass of a layer (an iOS 27 kind, a lifted lens, or custom glass of a
/// `LiquidGlassColorModel`, a `LiquidGlassLens` and `LiquidGlassShadow`s),
/// `LiquidGlassThemeData` the system state glass follows and where it draws
/// fake glass (`LiquidGlassFallback`), `LiquidGlassBackdrop` where the glass
/// takes what it shows through, `LiquidGlassBackdropEffect` what a backdrop
/// filter layer of the renderer does to what lies under it (a
/// `LiquidGlassFilterEffect`, an image filter, a frost or a fragment shader of
/// the app's, or the band of a scroll edge), `LiquidGlassField` the outline of
/// a body its owner computed itself, `LiquidGlassGlow` the light a finger
/// raises on a shape, `LiquidGlassSilhouette` the outline glass casts its
/// shadows by, `LiquidGlassContentBend` how a shape bends what is drawn over
/// it at its rim, `LiquidGlassShapeFrame` and `LiquidGlassLayerFrame` one
/// frame of a live shape and of a live layer, and `LiquidGlassBody` where a
/// shape's frame draws its body. `LiquidGlassSupport` says whether the device
/// draws full glass, and on what GPU.
///
/// For anyone who describes glass without drawing it, such as a widget library
/// that maps its own shapes and materials onto glass.
///
/// Its types are immutable values. It creates no render object, no layer and no
/// shader: the libraries above it draw what these values describe. A shape
/// fills itself and glass casts its shadows on a canvas, so a widget library
/// paints a body as the renderer does.
library;

export 'src/painting/liquid_glass_backdrop.dart'
    show LiquidGlassBackdrop, LiquidGlassReadBackdrop, LiquidGlassSolidBackdrop;
export 'src/painting/liquid_glass_backdrop_cause.dart'
    show LiquidGlassBackdropCause;
export 'src/painting/liquid_glass_backdrop_effect.dart'
    show
        LiquidGlassBackdropEffect,
        LiquidGlassFilterEffect,
        LiquidGlassFrostBand,
        LiquidGlassFrostFill,
        LiquidGlassFrostFilterEffect,
        LiquidGlassFrostTaper,
        LiquidGlassHardFrostBand,
        LiquidGlassImageFilterEffect,
        LiquidGlassShaderFilterEffect,
        LiquidGlassSoftFrostBand;
export 'src/painting/liquid_glass_body.dart' show LiquidGlassBody;
export 'src/painting/liquid_glass_color_model.dart'
    show
        LiquidGlassColorModel,
        LiquidGlassDirectColorModel,
        LiquidGlassIos27ColorModel,
        LiquidGlassIos27LensColorModel;
export 'src/painting/liquid_glass_content_bend.dart'
    show LiquidGlassContentBend;
export 'src/painting/liquid_glass_field.dart' show LiquidGlassField;
export 'src/painting/liquid_glass_glow.dart' show LiquidGlassGlow;
export 'src/painting/liquid_glass_layer_frame.dart' show LiquidGlassLayerFrame;
export 'src/painting/liquid_glass_lens.dart' show LiquidGlassLens;
export 'src/painting/liquid_glass_pass_work.dart'
    show LiquidGlassPassKind, LiquidGlassPassWork;
export 'src/painting/liquid_glass_settings.dart'
    show
        LiquidGlassCustomSettings,
        LiquidGlassIos27LensSettings,
        LiquidGlassIos27LoupeSettings,
        LiquidGlassIos27Settings,
        LiquidGlassSettings;
export 'src/painting/liquid_glass_shadow.dart'
    show
        LiquidGlassPathSilhouette,
        LiquidGlassShadow,
        LiquidGlassShapeSilhouette,
        LiquidGlassSilhouette;
export 'src/painting/liquid_glass_shape_frame.dart' show LiquidGlassShapeFrame;
export 'src/painting/liquid_glass_support.dart'
    show
        LiquidGlassAvailableSupport,
        LiquidGlassDeviceClass,
        LiquidGlassPendingSupport,
        LiquidGlassSupport,
        LiquidGlassUnavailableSupport;
export 'src/painting/liquid_glass_theme_data.dart'
    show LiquidGlassFallback, LiquidGlassThemeData;
export 'src/painting/liquid_shape.dart'
    show
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape;
