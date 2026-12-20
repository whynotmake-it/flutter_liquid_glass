/// The laws of iOS motion: how the switch, slider, lens, sheet, bars, menus,
/// alert, search, text loupe and page zoom move, as pure classes on
/// `Motion`, and the bar and menu layouts as plain math.
///
/// For the authors of components that move as iOS does, as this package's
/// controls do, and for the tests that replay recordings from an iPhone
/// against the same laws. The main import, `apple_liquid_glass.dart`, leaves
/// it out: import it on its own. A host tells a law what happened and reads
/// its values; the springs and tuning classes stay inside.
///
/// It promises that a number that comes from iOS says where it comes from, in
/// its dartdoc or in its class's: "Measured" on the iOS simulator, an iPhone
/// or a Mac, or "Fitted to" recorded frames. The passport and section in
/// parentheses name the page of the package's private measurement notes that
/// records it. A number whose source is not recorded says so.
///
/// It never imports Flutter's widgets or rendering libraries, and never
/// decides what is drawn.
library;

export 'src/motion_laws/activity_motion.dart' show ActivityMotion;
export 'src/motion_laws/alert_motion.dart'
    show AlertMotion, MotionPose, PresentedProgress;
export 'src/motion_laws/arrangement_layout.dart'
    show
        GlassArrangementFrames,
        GlassArrangementLayout,
        GlassArrangementPlacement,
        GlassArrangementState,
        GlassDimension,
        GlassDimensionRange,
        GlassOverlayArrangement,
        GlassSplitArrangement,
        GlassSplitProperties,
        resolveGlassArrangement;
export 'src/motion_laws/bar_frames.dart'
    show GlassBarCapsuleLayout, GlassBarItemLayout;
export 'src/motion_laws/bar_layout.dart'
    show
        GlassBarButtonKind,
        GlassBarButtonSpec,
        GlassBarCapsuleSpec,
        GlassBarItemId,
        GlassBarMetrics,
        GlassBarSegment,
        GlassBarTitleKind,
        GlassNavigationBarOverflow,
        GlassToolbarOverflow,
        glassBarTitleMinWidth,
        glassBarTitleShows,
        layoutGlassBar,
        overflowGlassNavigationBar,
        overflowGlassToolbar;
export 'src/motion_laws/column_fold.dart'
    show ColumnFold, ColumnFoldStep, ColumnForm;
export 'src/motion_laws/date_picker_motion.dart'
    show
        DatePickerCalendarMotion,
        DatePickerLabelMotion,
        DatePickerMotion,
        DatePickerPlacement,
        Motion,
        MotionClock,
        Presented,
        placeDatePicker;
export 'src/motion_laws/flex_interaction.dart' show FlexValues;
export 'src/motion_laws/full_screen_motion.dart'
    show FullScreenMotion, MotionAnimation;
export 'src/motion_laws/glass_press_motion.dart'
    show
        FlexLaw,
        GlassPressContent,
        GlassPressMotion,
        GlassPressing,
        GlassTouchGlow,
        MotionSelection,
        PointerFollower;
export 'src/motion_laws/hold_repeat.dart' show HoldRepeat;
export 'src/motion_laws/island_motion.dart'
    show
        GlassContainerVariant,
        GlassFrame,
        GlassIslandAppearance,
        GlassIslandCut,
        GlassIslandLaw,
        GlassIslandLeaveMotion,
        GlassIslandMatches,
        GlassIslandMaterializes,
        GlassIslandMomentum,
        GlassIslandMotion,
        GlassIslandPlan,
        GlassIslandStays,
        GlassIslandTransition,
        GlassPartnerMotionStyle,
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape,
        MatchPolicy,
        MotionTraits,
        RectAnimation,
        RectVelocity,
        Spring;
export 'src/motion_laws/large_title_snap.dart' show LargeTitleSnap;
export 'src/motion_laws/lens_motion.dart' show LensMotion;
export 'src/motion_laws/lens_values.dart'
    show LensEvent, LensSelected, LensSlot;
export 'src/motion_laws/list_highlight.dart' show ListRowHighlightMotion;
export 'src/motion_laws/list_reorder.dart'
    show LayoutMotion, ListReorder, ListReorderPlacement;
export 'src/motion_laws/list_row_animation.dart'
    show
        GlassListRowAnimation,
        LayoutPlanner,
        ListEditMotion,
        ListRowPlanner,
        MotionValue,
        OutlineDisclosureMotion;
export 'src/motion_laws/menu_context_hold.dart' show ContextHoldMotion;
export 'src/motion_laws/menu_event.dart'
    show MenuActivated, MenuEvent, MenuHighlightChanged;
export 'src/motion_laws/menu_layout.dart' show GlassMenuMetrics, MenuLayout;
export 'src/motion_laws/menu_motion.dart' show MenuMotion;
export 'src/motion_laws/menu_placed.dart'
    show MenuPlaced, MenuPlacedKind, MenuTarget, MenuTargetKind;
export 'src/motion_laws/menu_specs.dart'
    show
        MenuDividerSpec,
        MenuLoadingSpec,
        MenuRowSpec,
        MenuSectionSpec,
        MenuSpec,
        MenuSpecSize,
        MenuWidgetSpec;
export 'src/motion_laws/menu_values.dart'
    show
        GlassOutline,
        MenuArea,
        MenuAttachment,
        MenuBlob,
        MenuBody,
        MenuCapsuleSource,
        MenuCard,
        MenuFlexShape,
        MenuPlacement,
        MenuSource;
export 'src/motion_laws/navigation_motion.dart'
    show
        NavigationPopMotion,
        PageFadeOpacity,
        PageMotion,
        PageSlideMotion,
        PredictiveBack;
export 'src/motion_laws/page_control_motion.dart'
    show PageControlEvent, PageControlMotion, PageControlPicked;
export 'src/motion_laws/part_presence.dart' show PartPresence, Presence;
export 'src/motion_laws/picker_cylinder.dart' show GlassPickerCylinder;
export 'src/motion_laws/popover_motion.dart'
    show
        GlassPopoverArrowDirection,
        PopoverMotion,
        PopoverPlacement,
        placePopover;
export 'src/motion_laws/popover_shape.dart' show PopoverShape;
export 'src/motion_laws/progress_motion.dart' show ProgressMotion;
export 'src/motion_laws/refresh_motion.dart' show RefreshMotion;
export 'src/motion_laws/scroll_indicator_motion.dart'
    show GlassScrollIndicatorShade, ScrollIndicatorMotion;
export 'src/motion_laws/search_motion.dart'
    show SearchMotion, SearchTabGeometry, TabBarGroupSpan, searchTabLayout;
export 'src/motion_laws/search_tab_motion.dart' show SearchTabMotion;
export 'src/motion_laws/segment_highlight_motion.dart'
    show SegmentHighlightMotion;
export 'src/motion_laws/selector_motion.dart'
    show
        GlassSegmentedMetrics,
        SegmentedSelectorLayout,
        SelectorGeometry,
        SelectorLayout,
        TabBarSelectorLayout;
export 'src/motion_laws/sheet_event.dart'
    show SheetDetentChanged, SheetDismissRefused, SheetDismissed, SheetEvent;
export 'src/motion_laws/sheet_layout.dart'
    show
        EdgeAttachedSheetStance,
        FloatingSheetStance,
        FormSheetStance,
        FullScreenSheetStance,
        GlassSheetDetent,
        GlassSizeClass,
        SheetDetentHeights,
        SheetLayout,
        SheetRecede,
        SheetStance;
export 'src/motion_laws/sheet_motion.dart'
    show Projection, SheetMotion, SheetZoom, Sourced;
export 'src/motion_laws/slider_motion.dart'
    show
        GlassSliderMetrics,
        SliderChangeEnded,
        SliderChanged,
        SliderEvent,
        SliderFelt,
        SliderMotion,
        SliderTrackEnds;
export 'src/motion_laws/small_lens_motion.dart' show SmallLensMotion;
export 'src/motion_laws/split_view_motion.dart' show SplitViewMotion;
export 'src/motion_laws/stacked_search_motion.dart' show StackedSearchMotion;
export 'src/motion_laws/swipe_actions_motion.dart'
    show GlassSwipeSide, SwipeActionsMotion, SwipeRelease, SwipeReleaseResult;
export 'src/motion_laws/switch_motion.dart'
    show
        GlassSwitchMetrics,
        SwitchChanged,
        SwitchEvent,
        SwitchMotion,
        SwitchShown;
export 'src/motion_laws/tab_bar_hiding_motion.dart' show TabBarHidingMotion;
export 'src/motion_laws/tab_bar_layout.dart'
    show
        GlassEnvironment,
        GlassTabBarMetrics,
        TabBarButtonSpan,
        TabBarGroupGeometry,
        TabBarHost,
        TabBarLayout,
        tabBarGroupGeometry;
export 'src/motion_laws/tab_circle_motion.dart' show TabCircleMotion;
export 'src/motion_laws/tab_minimize.dart'
    show GlassTabBarMinimizeBehavior, ScrollAway, TabBarMinimizeMotion;
export 'src/motion_laws/tab_sidebar_motion.dart' show TabSidebarMotion;
export 'src/motion_laws/text_loupe_motion.dart' show TextLoupeMotion;
export 'src/motion_laws/toast_motion.dart' show RubberBand, ToastMotion;
export 'src/motion_laws/touch_glow.dart' show TouchGlowMotion;
export 'src/motion_laws/zoom_frame.dart' show ZoomPlacement;
export 'src/motion_laws/zoom_page_motion.dart' show ZoomPageMotion;
