/// The iOS design language as values, for anyone who wants iOS's colours
/// and type in their own widgets.
///
/// Colours that resolve against the brightness, contrast and interface
/// level around them (`GlassDynamicColor`, the palette `GlassColors`); text
/// roles and their typography (`GlassTextRole`, `GlassDefaultTextStyle`);
/// the traits of the environment (`GlassTraits`) and an app's own over the
/// platform's (`GlassTraitsOverride`, `GlassTraitsOverrideData`); how the
/// tint shows under a presentation (`GlassTintAdjustment`, and
/// `GlassTintDimming`, which a presentation's content stands in); what the
/// system decides about the window and takes of it (`GlassEnvironment`:
/// phone, tablet or desktop, the size classes, a window's buttons, iPhone
/// Duo's bar column) and the insets a floating layer keeps clear
/// (`GlassInsets`); the values that describe a glass body, which
/// pick no renderer: its material (`Glass`, `GlassRole`), free outline
/// (`GlassOutline`, and `GlassPathBorder` for any box), touch glow
/// (`GlassTouchGlow`) and one frame of it (`GlassFrame`), whose shape is
/// one of the glass renderer's values (`LiquidShape`); and the theme
/// (`GlassTheme`, `GlassThemeData`, `GlassColorScheme` and the colours it
/// resolves to, `GlassResolvedColorScheme`, and its type, `GlassTextTheme`): a
/// container of colours, type and a list of component styles (`GlassStyle`),
/// found by type, that names no component and does nothing by itself; the
/// values an app hands the package's controls and presentations: the heights a
/// sheet rests at (`GlassSheetDetent`), the
/// geometry of the switch, slider, segmented control, bars, alert and menu
/// (`GlassSwitchMetrics`, `GlassSliderMetrics`, `GlassSegmentedMetrics`,
/// `GlassBarMetrics`, `GlassAlertMetrics`, `GlassMenuMetrics`), the side a
/// popover points from (`GlassPopoverArrowDirection`), when a tab bar
/// minimizes (`GlassTabBarMinimizeBehavior`), a scroll indicator's shade
/// (`GlassScrollIndicatorShade`) and how a list row comes and goes
/// (`GlassListRowAnimation`); and the words the widgets say to assistive
/// technology (`GlassLocalizations`), English unless the app loads a
/// translation through Flutter's `Localizations`.
///
/// It promises that the traits report what Flutter reports (contrast, bold
/// text) and Reduce Motion through the motion libraries' one channel,
/// `MotionTraitsOverride`. Flutter reports no Reduce Transparency: on iOS,
/// macOS and Windows a `GlassPlatformScope` reads it, and the other settings
/// Flutter does not know, through FFI, and an app overrides them with
/// `GlassTraitsOverride`. On iOS the scope also reads the kind of device,
/// the size classes, iPhone Duo's column and crease and what the hardware
/// covers from UIKit, synchronously; elsewhere the environment derives them
/// from the display and the window, and an app gives what it knows with
/// `GlassEnvironmentOverride`.
///
/// It declares no control and no presentation.
library;

export 'src/foundation/alert_metrics.dart' show GlassAlertMetrics;
export 'src/foundation/bar_metrics.dart' show GlassBarMetrics;
export 'src/foundation/body.dart'
    show
        GlassBody,
        GlassCornerRadii,
        LiquidGlassBody,
        LiquidGlassPathSilhouette,
        LiquidGlassShapeSilhouette,
        LiquidGlassSilhouette,
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape,
        glassCornerRadii;
export 'src/foundation/colors.dart' show GlassColors, GlassDynamicColor;
export 'src/foundation/environment.dart'
    show
        GlassBarColumn,
        GlassBarColumnSide,
        GlassEnvironment,
        GlassEnvironmentOverride,
        GlassFormFactor,
        GlassSizeClass,
        GlassWindowControls;
export 'src/foundation/frame.dart' show GlassFrame;
export 'src/foundation/glass.dart'
    show Glass, GlassLens, GlassLensContent, GlassLensKind, GlassRole;
export 'src/foundation/keyboard.dart'
    show
        GlassKeyboard,
        GlassKeyboardDismissBehavior,
        GlassKeyboardDismissRegion,
        GlassKeyboardInsets,
        GlassKeyboardPhase,
        GlassKeyboardReading,
        glassKeyboardDuration;
export 'src/foundation/label_text.dart' show glassLabelTextOf;
export 'src/foundation/list_row_animation.dart' show GlassListRowAnimation;
export 'src/foundation/localizations.dart'
    show DefaultGlassLocalizations, GlassLocalizations;
export 'src/foundation/media.dart' show GlassInsets;
export 'src/foundation/menu_metrics.dart' show GlassMenuMetrics;
export 'src/foundation/outline.dart'
    show GlassOutline, GlassPathBorder, LiquidGlassField;
export 'src/foundation/platform.dart'
    show GlassBarColumnBehavior, GlassKeyboardReader, GlassPlatformScope;
export 'src/foundation/popover_arrow_direction.dart'
    show GlassPopoverArrowDirection;
export 'src/foundation/presentation_stack.dart'
    show GlassStackHost, GlassStackedPresence, PresenceStatus;
export 'src/foundation/scroll_indicator_shade.dart'
    show GlassScrollIndicatorShade;
export 'src/foundation/segmented_metrics.dart' show GlassSegmentedMetrics;
export 'src/foundation/sheet_detent.dart'
    show GlassSheetDetent, GlassSheetDetentContext, GlassSheetDetentResolver;
export 'src/foundation/slider_metrics.dart' show GlassSliderMetrics;
export 'src/foundation/switch_metrics.dart' show GlassSwitchMetrics;
export 'src/foundation/tab_bar_minimize_behavior.dart'
    show GlassTabBarMinimizeBehavior;
export 'src/foundation/target.dart'
    show
        PressReach,
        glassButtonReach,
        glassMinimumTargetExtent,
        glassTargetReach;
export 'src/foundation/theme.dart'
    show
        GlassColorScheme,
        GlassResolvedColorScheme,
        GlassStyle,
        GlassTheme,
        GlassThemeData;
export 'src/foundation/tint_adjustment.dart'
    show GlassTintAdjustment, GlassTintAdjustmentMode, GlassTintDimming;
export 'src/foundation/touch_glow.dart' show GlassTouchGlow;
export 'src/foundation/traits.dart'
    show
        GlassInterfaceLevel,
        GlassTraits,
        GlassTraitsOverride,
        GlassTraitsOverrideData;
export 'src/foundation/typography.dart'
    show
        GlassDefaultTextStyle,
        GlassTextMeasure,
        GlassTextRole,
        GlassTextScale,
        GlassTextTheme;
