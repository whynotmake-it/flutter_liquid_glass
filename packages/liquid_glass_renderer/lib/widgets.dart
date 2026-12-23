/// Liquid glass as widgets: `LiquidGlass` puts a shape of glass in the tree,
/// `LiquidGlassLayer` lets glass share one layer and its settings,
/// `LiquidGlassBlendGroup` makes nearby glass blend into one surface,
/// `LiquidGlassPlace` has glass draw on a layer further up than its nearest,
/// `LiquidGlassTheme` gives glass the system's state and says where it draws
/// fake glass, blurred and lit without refraction, and
/// `LiquidGlassBackdropFilter` frosts or filters what lies under it in its
/// bounds, as a `BackdropFilter` in a `ClipRect` does.
/// `LiquidGlassVisibility` fades glass in and out, `precacheLiquidGlass`
/// loads the shaders before the first frame, `liquidGlassSupport` says
/// whether the device draws full glass.
///
/// For app developers who want glass.
///
/// Out of the box glass reads what lies under it through Flutter's own
/// backdrop filters. `installLiquidGlassComposer` (`composer.dart`) has it
/// draw from copies of the layers under it instead, which spares most of a
/// frame's GPU time where much glass shows at once.
library;

export 'src/widgets/liquid_glass.dart' show LiquidGlass;
export 'src/widgets/liquid_glass_backdrop_filter.dart'
    show LiquidGlassBackdropFilter;
export 'src/widgets/liquid_glass_blend_group.dart' show LiquidGlassBlendGroup;
export 'src/widgets/liquid_glass_layer.dart' show LiquidGlassLayer;
export 'src/widgets/liquid_glass_lens_of.dart' show liquidGlassLensOf;
export 'src/widgets/liquid_glass_place.dart' show LiquidGlassPlace;
export 'src/widgets/liquid_glass_precache.dart'
    show
        debugOverrideLiquidGlassSupport,
        liquidGlassSupport,
        precacheLiquidGlass;
export 'src/widgets/liquid_glass_theme.dart' show LiquidGlassTheme;
export 'src/widgets/liquid_glass_visibility.dart' show LiquidGlassVisibility;
