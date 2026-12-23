/// A way to say "here is a body of glass": `GlassSurface`, described by
/// the glass values of `foundation` (material, shape, outline, frame), its
/// clip (`GlassClip`) and fusion group (`GlassGroup`, `GlassMerge`); what
/// the content at a place sits on, glass or an opaque fill whose color glass
/// draws over without reading the screen (`GlassMaterialContext`,
/// `GlassMaterialScope`), and the fill that
/// follows it (`GlassVibrantFill`); the boundary a presentation's content
/// stands in, one level up (`GlassPresentationBoundary`); and the renderer
/// seam, `GlassRenderer`, with the details it builds every surface, group
/// and scroll edge from.
///
/// For the app developer who makes glass bodies of their own, such as a
/// card or a panel, that follow the renderer the app picks, and for the
/// author of a renderer, who subclasses `GlassRenderer` and sets it in a
/// `GlassRendererScope` like the package's own. Without a scope above,
/// surfaces draw flat.
///
/// It promises that a surface describes what it needs and the renderer
/// decides how it is drawn: every renderer, the package's and an app's,
/// builds from the same details. It names no liquid renderer: this library
/// holds the seam and `FlatGlassRenderer`, which draws with no glass
/// shader and no backdrop read, with its body `FlatGlassSurface` for a
/// renderer of an app's own; the glass renderers are in `liquid`.
///
/// It declares no control.
library;

export 'src/surfaces/backdrop_fill.dart'
    show GlassBackdropFill, GlassBackdropFillDetails;
export 'src/surfaces/clip.dart' show GlassClip;
export 'src/surfaces/flat.dart' show FlatGlassRenderer, FlatGlassSurface;
export 'src/surfaces/group.dart' show GlassGroup, GlassMerge;
export 'src/surfaces/highlight.dart'
    show
        GlassHighlight,
        GlassHighlightLook,
        GlassHighlightPaint,
        GlassHighlights,
        GlassOutline,
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape,
        MotionClock,
        MotionTraits;
export 'src/surfaces/island.dart'
    show
        Glass,
        GlassContainer,
        GlassContainerChange,
        GlassContainerController,
        GlassContainerDrawing,
        GlassContainerSlot,
        GlassContainerVariant,
        GlassIsland,
        GlassIslandController,
        GlassIslandTransition,
        MotionAnimation,
        MotionNamespace,
        PointerFollower,
        withGlassContainerAnimation;
export 'src/surfaces/magnifier.dart'
    show
        FlatMagnifier,
        GlassFrame,
        GlassMagnifier,
        GlassMagnifierDetails,
        MotionSelection;
export 'src/surfaces/material_context.dart'
    show
        GlassMaterialContext,
        GlassMaterialScope,
        GlassVibrancy,
        GlassVibrantFill;
export 'src/surfaces/presentation_boundary.dart'
    show GlassInterfaceLevel, GlassPresentationBoundary, GlassStackHost;
export 'src/surfaces/renderer.dart'
    show
        GlassGroupDetails,
        GlassRenderer,
        GlassScrollEdgeDetails,
        GlassSurfaceDetails;
export 'src/surfaces/renderer_scope.dart' show GlassRendererScope;
export 'src/surfaces/scroll_edge.dart'
    show
        GlassScrollEdgeMask,
        LiquidGlassFrostBand,
        LiquidGlassHardFrostBand,
        LiquidGlassSoftFrostBand,
        RenderMotionFollowMixin,
        RenderScrollEdge,
        RenderScrollEdgeMasked,
        ScrollEdgeBand,
        ScrollEdgeMasked;
export 'src/surfaces/surface.dart'
    show GlassLens, GlassLensContent, GlassLensKind, GlassRole, GlassSurface;
