/**
 * The site map: topics of the header, their sidebar groups and pages.
 *
 * `api` names the source files (under lib/src/ of a package) whose public
 * names a page explains. The coverage check fails when a source file with
 * public names belongs to no page.
 *
 * `foot` says that what a page is about stands at the foot of its demo's phone.
 *
 * @typedef {{ slug: string, title: string, api?: string[], foot?: boolean }} NavPage
 * @typedef {{ title: string, pages: NavPage[] }} NavGroup
 * @typedef {{ id: string, title: string, href: string, groups: NavGroup[] }} NavTopic
 * @type {NavTopic[]}
 */
export const topics = [
  {
    id: 'guide',
    title: 'Guide',
    href: '/guide/overview/',
    groups: [
      {
        title: 'Start',
        pages: [
          { slug: 'guide/overview', title: 'Overview' },
          { slug: 'guide/install', title: 'Install' },
          { slug: 'guide/first-app', title: 'Your first app' },
          { slug: 'guide/platforms', title: 'Platforms' },
          { slug: 'guide/existing-app', title: 'In an app you already have' },
          { slug: 'guide/from-cupertino', title: 'Coming from Cupertino' },
          { slug: 'guide/agents', title: 'Working with AI agents' },
        ],
      },
      {
        title: 'Foundations',
        pages: [
          { slug: 'guide/scope', title: 'GlassScope', api: ['apple:liquid/scope.dart', 'apple:foundation/platform.dart'] },
          { slug: 'guide/renderers', title: 'Renderers', api: ['apple:liquid/adaptive.dart', 'apple:liquid/liquid.dart', 'apple:surfaces/flat.dart', 'apple:surfaces/renderer_scope.dart'] },
          { slug: 'guide/theme', title: 'Theme', api: ['apple:foundation/theme.dart'] },
          { slug: 'guide/customization', title: 'Four levels of customization' },
          { slug: 'guide/colors', title: 'Colors', api: ['apple:foundation/colors.dart', 'apple:foundation/tint_adjustment.dart'] },
          { slug: 'guide/typography', title: 'Typography', api: ['apple:foundation/typography.dart', 'apple:foundation/label_text.dart'] },
          { slug: 'guide/traits', title: 'Traits', api: ['apple:foundation/traits.dart'] },
          { slug: 'guide/environment', title: 'Windows and size classes', api: ['apple:foundation/environment.dart', 'apple:foundation/media.dart', 'apple:foundation/keyboard.dart', 'apple:raw/keyboard_guide.dart'] },
          { slug: 'guide/accessibility', title: 'Accessibility' },
          { slug: 'guide/localization', title: 'Localization', api: ['apple:foundation/localizations.dart'] },
          { slug: 'guide/performance', title: 'Keeping it fast' },
        ],
      },
      {
        title: 'Glass of your own',
        pages: [
          { slug: 'glass/surface', title: 'GlassSurface', api: ['apple:surfaces/surface.dart', 'apple:foundation/glass.dart', 'apple:foundation/body.dart', 'apple:foundation/frame.dart', 'apple:surfaces/clip.dart'] },
          { slug: 'glass/containers', title: 'Containers and islands', api: ['apple:surfaces/island.dart', 'apple:surfaces/group.dart', 'apple:surfaces/container_slot.dart'] },
          { slug: 'glass/outlines', title: 'Outlines', api: ['apple:foundation/outline.dart'] },
          { slug: 'glass/touch', title: 'Touch: glow and highlight', api: ['apple:surfaces/highlight.dart', 'apple:foundation/touch_glow.dart', 'apple:foundation/target.dart'] },
          { slug: 'glass/content', title: 'Content on glass', api: ['apple:surfaces/material_context.dart', 'apple:surfaces/backdrop_fill.dart', 'apple:surfaces/presentation_boundary.dart', 'apple:foundation/presentation_stack.dart'] },
          { slug: 'glass/lenses', title: 'Lenses and magnifiers', api: ['apple:surfaces/magnifier.dart', 'apple:liquid/lens_content.dart', 'apple:liquid/lens_shadows.dart'] },
          { slug: 'glass/custom-renderer', title: 'A renderer of your own', api: ['apple:surfaces/renderer.dart'] },
        ],
      },
      {
        title: 'Testing',
        pages: [
          { slug: 'testing/overview', title: 'Testing an app', api: ['test:'] },
          { slug: 'testing/goldens', title: 'Goldens' },
          { slug: 'testing/accessibility', title: 'Every setting, every window' },
          { slug: 'testing/motion', title: 'Motion under test', api: ['motion:widgets/haptic_recorder.dart'] },
        ],
      },
    ],
  },
  {
    id: 'widgets',
    title: 'Widgets',
    href: '/widgets/',
    groups: [
      {
        title: 'Controls',
        pages: [
          { slug: 'widgets/button', title: 'Button', api: ['apple:widgets/controls/button.dart', 'apple:widgets/controls/button_style.dart', 'apple:widgets/controls/clear_button.dart', 'apple:raw/button.dart'] },
          { slug: 'widgets/switch', title: 'Switch', api: ['apple:widgets/controls/switch.dart', 'apple:foundation/switch_metrics.dart', 'apple:raw/switch.dart'] },
          { slug: 'widgets/slider', title: 'Slider', api: ['apple:widgets/controls/slider.dart', 'apple:foundation/slider_metrics.dart', 'apple:raw/slider.dart'] },
          { slug: 'widgets/stepper', title: 'Stepper', api: ['apple:widgets/controls/stepper.dart', 'apple:raw/stepper.dart'] },
          { slug: 'widgets/segmented-control', title: 'Segmented control', api: ['apple:widgets/controls/segmented_control.dart', 'apple:widgets/controls/selector_glass.dart', 'apple:foundation/segmented_metrics.dart', 'apple:raw/selector.dart', 'apple:raw/selector_values.dart'] },
          { slug: 'widgets/page-control', title: 'Page control', api: ['apple:widgets/controls/page_control.dart', 'apple:raw/page_control.dart'] },
          { slug: 'widgets/picker', title: 'Picker', api: ['apple:widgets/controls/picker.dart', 'apple:widgets/controls/wheel_frame.dart', 'apple:raw/wheel.dart'] },
          { slug: 'widgets/date-picker', title: 'Date and time pickers', api: ['apple:widgets/controls/date_picker.dart', 'apple:widgets/controls/date_picker_style.dart', 'apple:widgets/presentations/date_picker.dart', 'apple:raw/date_picker.dart', 'apple:raw/date_picker_values.dart'] },
          { slug: 'widgets/progress', title: 'Progress and activity', api: ['apple:widgets/controls/progress_view.dart', 'apple:widgets/controls/activity_indicator.dart'] },
          { slug: 'widgets/badge', title: 'Badge', api: ['apple:widgets/controls/badge.dart'] },
        ],
      },
      {
        title: 'Text',
        pages: [
          { slug: 'widgets/text-field', title: 'Text field', api: ['apple:widgets/controls/text_field.dart', 'apple:raw/text_field.dart'] },
          { slug: 'widgets/text-view', title: 'Text view', api: ['apple:widgets/controls/text_view.dart'] },
          { slug: 'widgets/search-field', title: 'Search field', api: ['apple:widgets/controls/search_field.dart', 'apple:widgets/controls/search_glyphs.dart', 'apple:raw/search_field.dart', 'apple:raw/search_controller.dart'] },
          { slug: 'widgets/edit-menu', title: 'Edit menu and loupe', api: ['apple:widgets/presentations/edit_menu.dart', 'apple:widgets/controls/text_loupe.dart', 'apple:raw/text_loupe.dart'] },
        ],
      },
      {
        title: 'Lists',
        pages: [
          { slug: 'widgets/list', title: 'List', api: ['apple:widgets/controls/list.dart', 'apple:widgets/controls/list_style.dart', 'apple:raw/list.dart', 'apple:raw/list_row.dart', 'apple:foundation/list_row_animation.dart'] },
          { slug: 'widgets/list-editing', title: 'Editing, moving and selecting rows' },
          { slug: 'widgets/swipe-actions', title: 'Swipe actions', api: ['apple:widgets/controls/swipe_actions.dart', 'apple:raw/swipe_actions.dart'] },
          { slug: 'widgets/section-index', title: 'Section index', api: ['apple:widgets/controls/list_section_index.dart', 'apple:raw/section_index.dart'] },
          { slug: 'widgets/refresh', title: 'Pull to refresh', api: ['apple:widgets/controls/refresh_control.dart', 'apple:raw/refresh_control.dart'] },
          { slug: 'widgets/scroll-indicator', title: 'Scroll indicator', api: ['apple:widgets/controls/scroll_indicator.dart', 'apple:foundation/scroll_indicator_shade.dart'] },
        ],
      },
      {
        title: 'Bars and pages',
        pages: [
          { slug: 'widgets/page-scaffold', title: 'Page scaffold', api: ['apple:widgets/navigation/chrome_page_scaffold.dart', 'apple:widgets/navigation/chrome_content_scroll.dart', 'apple:widgets/navigation/pinned_headers.dart'] },
          { slug: 'widgets/navigation-bar', title: 'Navigation bar', api: ['apple:widgets/navigation/navigation_bar.dart', 'apple:widgets/navigation/navigation_bar_style.dart', 'apple:widgets/navigation/bar.dart', 'apple:foundation/bar_metrics.dart'] },
          { slug: 'widgets/toolbar', foot: true, title: 'Toolbar', api: ['apple:widgets/navigation/toolbar.dart'] },
          { slug: 'widgets/bar-items', title: 'Bar items', api: ['apple:widgets/navigation/bar_entry.dart'] },
          { slug: 'widgets/tab-bar', foot: true, title: 'Tab bar', api: ['apple:widgets/navigation/tab_bar.dart', 'apple:foundation/tab_bar_minimize_behavior.dart'] },
          { slug: 'widgets/tab-scaffold', title: 'Tabs and sidebar', api: ['apple:widgets/navigation/tab_scaffold.dart', 'apple:widgets/navigation/tab_scaffold_keys.dart', 'apple:widgets/navigation/tab_scaffold_stack.dart', 'apple:widgets/navigation/tab_sidebar.dart', 'apple:widgets/navigation/tab_sidebar_row.dart', 'apple:widgets/navigation/tab_layout.dart'] },
          { slug: 'widgets/floating-tab-bar', foot: true, title: 'Floating tab bar', api: ['apple:widgets/navigation/floating_tab_bar.dart'] },
          { slug: 'widgets/safe-area-bar', foot: true, title: 'Bars of your own', api: ['apple:widgets/navigation/chrome_safe_area_bar.dart', 'apple:widgets/navigation/chrome_keyboard_bar.dart'] },
          { slug: 'widgets/scroll-edge', title: 'Scroll edge effects', api: ['apple:widgets/navigation/chrome.dart', 'apple:surfaces/scroll_edge.dart'] },
          { slug: 'widgets/page-route', title: 'Page transitions', api: ['apple:widgets/navigation/page_route.dart'] },
          { slug: 'widgets/page-view', title: 'Page view', api: ['apple:widgets/navigation/page_view.dart', 'apple:widgets/navigation/page_scroll_physics.dart'] },
          { slug: 'widgets/split-view', title: 'Split view', api: ['apple:widgets/navigation/split_view.dart', 'apple:widgets/navigation/column_divider.dart'] },
          { slug: 'widgets/arrangement', title: 'Arrangements and panes', api: ['apple:widgets/navigation/arrangement.dart', 'apple:widgets/navigation/pane.dart'] },
        ],
      },
      {
        title: 'Presentations',
        pages: [
          { slug: 'widgets/menu', title: 'Menu', api: ['apple:widgets/presentations/menu_anchor.dart', 'apple:widgets/presentations/menu_anchor_widget.dart', 'apple:widgets/presentations/menu_entries.dart', 'apple:widgets/presentations/menu_parts.dart', 'apple:widgets/presentations/menu_style.dart', 'apple:foundation/menu_metrics.dart'] },
          { slug: 'widgets/context-menu', title: 'Context menu' },
          { slug: 'widgets/pop-up-button', title: 'Pop-up button', api: ['apple:widgets/presentations/pop_up_button.dart'] },
          { slug: 'widgets/alert', title: 'Alert and action sheet', api: ['apple:widgets/presentations/alert.dart', 'apple:foundation/alert_metrics.dart'] },
          { slug: 'widgets/sheet', foot: true, title: 'Sheet', api: ['apple:widgets/presentations/sheet.dart', 'apple:foundation/sheet_detent.dart', 'apple:raw/sheet.dart'] },
          { slug: 'widgets/popover', title: 'Popover', api: ['apple:widgets/presentations/popover.dart', 'apple:foundation/popover_arrow_direction.dart', 'apple:raw/popover.dart', 'apple:raw/anchor.dart'] },
          { slug: 'widgets/full-screen', title: 'Full screen', api: ['apple:widgets/presentations/full_screen.dart'] },
          { slug: 'widgets/toast', title: 'Toast', api: ['apple:widgets/presentations/toast.dart'] },
          { slug: 'widgets/tooltip', title: 'Tooltip', api: ['apple:widgets/presentations/tooltip.dart', 'apple:raw/tooltip_scope.dart'] },
        ],
      },
      {
        title: 'Behavior without a look',
        pages: [
          { slug: 'widgets/raw', title: 'Raw controls' },
          { slug: 'widgets/raw-source', title: 'Growing out of a control', api: ['apple:raw/source.dart'] },
        ],
      },
    ],
  },
  {
    id: 'motion',
    title: 'Motion',
    href: '/motion/overview/',
    groups: [
      {
        title: 'Values that move',
        pages: [
          { slug: 'motion/overview', title: 'Overview' },
          { slug: 'motion/springs', title: 'Springs and curves', api: ['motion:animation/animation.dart', 'motion:animation/simulation.dart', 'motion:animation/spring.dart', 'motion:animation/timing.dart', 'motion:animation/keyframes.dart', 'motion:animation/loop.dart', 'motion:animation/ramp.dart'] },
          { slug: 'motion/values', title: 'MotionValue', api: ['motion:animation/value.dart', 'motion:animation/value_animation.dart', 'motion:animation/converter.dart', 'motion:animation/transaction.dart', 'motion:animation/selection.dart', 'motion:animation/listen.dart', 'motion:widgets/controlled_value.dart', 'motion:widgets/driven.dart'] },
          { slug: 'motion/clock', title: 'The clock', api: ['motion:animation/clock.dart', 'motion:widgets/scope.dart', 'motion:widgets/resolve.dart', 'motion:widgets/visible_ticker_mode.dart', 'motion:widgets/wasted_frames.dart', 'motion:widgets/frame_cadence_scope.dart', 'motion:animation/caret_blink.dart'] },
          { slug: 'motion/reduce-motion', title: 'Reduce Motion', api: ['motion:animation/traits.dart'] },
        ],
      },
      {
        title: 'Widgets that move',
        pages: [
          { slug: 'motion/transitions', title: 'Transitions', api: ['motion:widgets/transition.dart', 'motion:widgets/visibility.dart', 'motion:animation/pose.dart', 'motion:widgets/drawn.dart', 'motion:widgets/transformed.dart', 'motion:animation/presence.dart'] },
          { slug: 'motion/layout', title: 'Layouts that animate', api: ['motion:widgets/layout.dart', 'motion:animation/layout.dart', 'motion:widgets/sliver_layout.dart', 'motion:widgets/measure.dart'] },
          { slug: 'motion/matched', title: 'Matched geometry', api: ['motion:widgets/matched.dart', 'motion:widgets/matched_identity.dart', 'motion:animation/match.dart', 'motion:animation/rect.dart', 'motion:widgets/source.dart', 'motion:animation/source_geometry.dart'] },
          { slug: 'motion/text-and-symbols', title: 'Text, numbers and symbols', api: ['motion:widgets/content_transition.dart', 'motion:widgets/motion_text.dart', 'motion:widgets/motion_numeric_text.dart', 'motion:animation/numeric_text.dart', 'motion:widgets/motion_symbol.dart', 'motion:animation/symbol_effect.dart'] },
          { slug: 'motion/scroll', title: 'Moving with a scroll', api: ['motion:widgets/scroll.dart', 'motion:widgets/whole_pixel_scroll_physics.dart', 'motion:widgets/follow.dart', 'motion:animation/scroll_physics.dart'] },
        ],
      },
      {
        title: 'Fingers',
        pages: [
          { slug: 'motion/input', title: 'Input regions', api: ['motion:widgets/input_region.dart', 'motion:widgets/input_capture.dart', 'motion:input/port.dart', 'motion:input/interaction.dart', 'motion:input/interaction_event.dart', 'motion:input/interaction_input.dart', 'motion:input/interaction_session.dart', 'motion:input/interaction_values.dart', 'motion:input/press_reach.dart'] },
          { slug: 'motion/gestures', title: 'Presses, drags and holds', api: ['motion:input/press_interaction.dart', 'motion:input/tap_interaction.dart', 'motion:input/drag_interaction.dart', 'motion:input/long_press_interaction.dart', 'motion:input/dwell_interaction.dart', 'motion:input/secondary_click_interaction.dart', 'motion:input/command_interaction.dart', 'motion:input/travel_limit.dart'] },
          { slug: 'motion/follow', title: 'Velocity, projection and follow', api: ['motion:input/follow.dart', 'motion:input/pan_velocity.dart', 'motion:animation/projection.dart', 'motion:animation/rubber_band.dart'] },
          { slug: 'motion/keyboard', title: 'Keys, commands and zones', api: ['motion:widgets/input_commands.dart', 'motion:widgets/input_intents.dart', 'motion:widgets/input_zone.dart', 'motion:widgets/input_zones.dart', 'motion:widgets/keyboard_use.dart', 'motion:widgets/control_states.dart'] },
          { slug: 'motion/haptics', title: 'Haptics', api: ['motion:widgets/haptics.dart'] },
          { slug: 'motion/own-control', title: 'Build a control' },
        ],
      },
      {
        title: 'Presentations',
        pages: [
          { slug: 'motion/presentations', title: 'Presentations of your own', api: ['motion:presentation/presentation.dart', 'motion:presentation/route.dart', 'motion:presentation/portal.dart', 'motion:presentation/level.dart', 'motion:presentation/dismiss.dart', 'motion:animation/presented.dart', 'motion:widgets/last_presented.dart', 'motion:widgets/inherited_theme_chain.dart'] },
          { slug: 'motion/motions', title: 'Motions of many parts', api: ['motion:animation/motion.dart', 'motion:animation/part.dart', 'motion:animation/animator.dart', 'motion:animation/rest.dart', 'motion:animation/signal.dart'] },
        ],
      },
      {
        title: 'Measured laws',
        pages: [
          { slug: 'motion/laws', title: 'The laws of iOS motion' },
          { slug: 'motion/laws-controls', title: 'Controls and lenses', api: ['laws:activity_motion.dart', 'laws:date_picker_motion.dart', 'laws:flex_interaction.dart', 'laws:glass_press_motion.dart', 'laws:hold_repeat.dart', 'laws:lens_motion.dart', 'laws:lens_values.dart', 'laws:list_highlight.dart', 'laws:list_reorder.dart', 'laws:list_row_animation.dart', 'laws:page_control_motion.dart', 'laws:picker_cylinder.dart', 'laws:progress_motion.dart', 'laws:refresh_motion.dart', 'laws:scroll_indicator_motion.dart', 'laws:segment_highlight_motion.dart', 'laws:selector_motion.dart', 'laws:slider_motion.dart', 'laws:small_lens_motion.dart', 'laws:swipe_actions_motion.dart', 'laws:switch_motion.dart', 'laws:text_loupe_motion.dart', 'laws:touch_glow.dart'] },
          { slug: 'motion/laws-bars', title: 'Bars, islands and pages', api: ['laws:arrangement_layout.dart', 'laws:bar_frames.dart', 'laws:bar_layout.dart', 'laws:column_fold.dart', 'laws:island_motion.dart', 'laws:large_title_snap.dart', 'laws:navigation_motion.dart', 'laws:part_presence.dart', 'laws:search_motion.dart', 'laws:search_tab_motion.dart', 'laws:split_view_motion.dart', 'laws:stacked_search_motion.dart', 'laws:tab_bar_hiding_motion.dart', 'laws:tab_bar_layout.dart', 'laws:tab_circle_motion.dart', 'laws:tab_minimize.dart', 'laws:tab_sidebar_motion.dart', 'laws:zoom_frame.dart', 'laws:zoom_page_motion.dart'] },
          { slug: 'motion/laws-presentations', title: 'Menus, sheets and alerts', api: ['laws:alert_motion.dart', 'laws:full_screen_motion.dart', 'laws:menu_context_hold.dart', 'laws:menu_event.dart', 'laws:menu_layout.dart', 'laws:menu_motion.dart', 'laws:menu_placed.dart', 'laws:menu_specs.dart', 'laws:menu_values.dart', 'laws:popover_motion.dart', 'laws:popover_shape.dart', 'laws:sheet_event.dart', 'laws:sheet_layout.dart', 'laws:sheet_motion.dart', 'laws:toast_motion.dart'] },
        ],
      },
    ],
  },
  {
    id: 'renderer',
    title: 'Renderer',
    href: '/renderer/overview/',
    groups: [
      {
        title: 'Glass in a widget tree',
        pages: [
          { slug: 'renderer/overview', title: 'Overview', api: ['renderer:widgets/liquid_glass_precache.dart', 'renderer:painting/liquid_glass_support.dart'] },
          { slug: 'renderer/lab', title: 'Glass lab' },
          { slug: 'renderer/layers', title: 'Layers and shapes of glass', api: ['renderer:widgets/liquid_glass.dart', 'renderer:widgets/liquid_glass_layer.dart', 'renderer:widgets/liquid_glass_place.dart', 'renderer:painting/liquid_shape.dart'] },
          { slug: 'renderer/settings', title: 'Kinds of glass', api: ['renderer:painting/liquid_glass_settings.dart'] },
          { slug: 'renderer/blending', title: 'Blending', api: ['renderer:widgets/liquid_glass_blend_group.dart'] },
          { slug: 'renderer/outlines', title: 'Outlines of any form', api: ['renderer:painting/liquid_glass_field.dart', 'renderer:painting/liquid_glass_body.dart'] },
        ],
      },
      {
        title: 'What glass looks like',
        pages: [
          { slug: 'renderer/color', title: 'Tint and color', api: ['renderer:painting/liquid_glass_color_model.dart'] },
          { slug: 'renderer/refraction', title: 'Refraction and lenses', api: ['renderer:painting/liquid_glass_lens.dart', 'renderer:painting/liquid_glass_content_bend.dart', 'renderer:rendering/bent_content.dart', 'renderer:widgets/liquid_glass_lens_of.dart'] },
          { slug: 'renderer/light', title: 'Glow and shadow', api: ['renderer:painting/liquid_glass_glow.dart', 'renderer:painting/liquid_glass_shadow.dart'] },
          { slug: 'renderer/theme', title: 'Following the system', api: ['renderer:widgets/liquid_glass_theme.dart', 'renderer:painting/liquid_glass_theme_data.dart'] },
          { slug: 'renderer/fake-glass', title: 'Fake glass' },
          { slug: 'renderer/live', title: 'Glass that moves', api: ['renderer:painting/liquid_glass_shape_frame.dart', 'renderer:painting/liquid_glass_layer_frame.dart', 'renderer:widgets/liquid_glass_visibility.dart'] },
          { slug: 'renderer/backdrop-filters', title: 'Backdrop filters', api: ['renderer:widgets/liquid_glass_backdrop_filter.dart', 'renderer:painting/liquid_glass_backdrop_effect.dart', 'renderer:rendering/backdrop_filter_layer.dart', 'renderer:rendering/render_backdrop_filter.dart', 'renderer:rendering/seeded_mask_layer.dart'] },
        ],
      },
      {
        title: 'What glass costs',
        pages: [
          { slug: 'renderer/composer', title: 'The composer', api: ['renderer:composer/composer_install.dart', 'renderer:composer/glass_composer.dart', 'renderer:composer/liquid_glass_underlay.dart', 'renderer:composer/backdrop_warning.dart', 'renderer:painting/liquid_glass_backdrop.dart'] },
          { slug: 'renderer/frame-report', title: 'Frame reports', api: ['renderer:composer/frame_report.dart', 'renderer:composer/liquid_glass_report_overlay.dart', 'renderer:painting/liquid_glass_backdrop_cause.dart', 'renderer:painting/liquid_glass_pass_work.dart'] },
          { slug: 'renderer/performance', title: 'Performance', api: ['renderer:rendering/ground_layer.dart', 'renderer:rendering/debug.dart'] },
          { slug: 'renderer/upgrading', title: 'Upgrading' },
        ],
      },
    ],
  },
  {
    id: 'inside',
    title: 'How it works',
    href: '/inside/frame/',
    groups: [
      {
        title: 'Under the glass',
        pages: [
          { slug: 'inside/frame', title: 'One frame of glass' },
          { slug: 'inside/shape', title: 'From a shape to a distance' },
          { slug: 'inside/shader', title: 'Inside the shader' },
          { slug: 'inside/look', title: 'The look and its laws' },
          { slug: 'inside/composer', title: 'Reading what lies behind' },
          { slug: 'inside/fake-glass', title: 'How fake glass is drawn' },
        ],
      },
      {
        title: 'Under the widgets',
        pages: [
          { slug: 'inside/motion', title: 'How motion runs' },
          { slug: 'inside/widgets', title: 'How a control is put together' },
          { slug: 'inside/measured', title: 'Measured on an iPhone' },
          { slug: 'inside/architecture', title: 'Libraries and layers' },
          { slug: 'inside/docs', title: 'How this site stays true' },
        ],
      },
    ],
  },
  {
    id: 'gallery',
    title: 'Gallery',
    href: '/gallery/',
    groups: [
      {
        title: 'Small apps',
        pages: [
          { slug: 'gallery/now-playing', title: 'Now playing' },
          { slug: 'gallery/map-sheet', title: 'Map and places' },
          { slug: 'gallery/camera', title: 'Camera' },
          { slug: 'gallery/chat', title: 'Chat' },
          { slug: 'gallery/photo-editor', title: 'Photo editor' },
          { slug: 'gallery/weather', title: 'Weather' },
          { slug: 'gallery/timer', title: 'Timer' },
          { slug: 'gallery/reader', title: 'Reader' },
          { slug: 'gallery/trips', title: 'Trips on an iPad' },
          { slug: 'gallery/greenhouse', title: 'Greenhouse' },
        ],
      },
      {
        title: 'Looks of your own',
        pages: [
          { slug: 'gallery/water-button', title: 'Water button' },
          { slug: 'gallery/hold-button', title: 'Hold to confirm' },
          { slug: 'gallery/lamp-switch', title: 'Lamp switch' },
          { slug: 'gallery/sky-track', title: 'Sky track' },
          { slug: 'gallery/day-track', title: 'Day track' },
          { slug: 'gallery/mode-selector', title: 'Mode selector' },
          { slug: 'gallery/drop-stepper', title: 'Drop stepper' },
          { slug: 'gallery/leaf-dots', title: 'Leaf dots' },
          { slug: 'gallery/sky-wheel', title: 'Sky wheel' },
          { slug: 'gallery/moon-day', title: 'Moon calendar' },
          { slug: 'gallery/water-tube', title: 'Water tube' },
          { slug: 'gallery/breathing-leaves', title: 'Breathing leaves' },
          { slug: 'gallery/ink-field', title: 'Ink field' },
          { slug: 'gallery/drop-search', title: 'Drop search' },
          { slug: 'gallery/rain-row', title: 'Rain row' },
          { slug: 'gallery/sprout-refresh', title: 'Sprout refresh' },
          { slug: 'gallery/bloom-item', title: 'Blooming bar item' },
          { slug: 'gallery/season-bar', title: 'Season tab bar' },
          { slug: 'gallery/leaf-menu', title: 'Leaf menu' },
          { slug: 'gallery/wilting-alert', title: 'Wilting alert' },
          { slug: 'gallery/pond-sheet', title: 'Pond sheet' },
          { slug: 'gallery/draining-toast', title: 'Draining toast' },
          { slug: 'gallery/plant-tag', title: 'Plant tag' },
          { slug: 'gallery/pulled-drop', title: 'Pulled drop' },
          { slug: 'gallery/water-island', title: 'Water island' },
          { slug: 'gallery/seed-packets', title: 'Seed packets' },
        ],
      },
      {
        title: 'Glass in motion',
        pages: [
          { slug: 'gallery/lava-lamp', title: 'Lava lamp' },
          { slug: 'gallery/pads', title: 'Glass pads' },
          { slug: 'gallery/tag-cloud', title: 'Tag cloud' },
          { slug: 'gallery/grid-to-list', title: 'Grid to list' },
          { slug: 'gallery/notes', title: 'Notes that swipe' },
          { slug: 'gallery/knob', title: 'A knob on a rubber band' },
          { slug: 'gallery/peek', title: 'Peek and reactions' },
        ],
      },
    ],
  },
  {
    id: 'api',
    title: 'API',
    href: '/api/',
    groups: [],
  },
];

export const guidePages = topics.flatMap((topic) =>
  topic.groups.flatMap((group) => group.pages.map((page) => ({ ...page, topic: topic.id, group: group.title }))),
);

export function topicOf(path) {
  const clean = path.replace(/^\/+|\/+$/g, '');
  if (clean.startsWith('api')) return topics.find((topic) => topic.id === 'api');
  if (clean.startsWith('gallery')) return topics.find((topic) => topic.id === 'gallery');
  const page = guidePages.find((entry) => entry.slug === clean);
  if (page) return topics.find((topic) => topic.id === page.topic);
  return topics.find((topic) => clean === topic.id || clean.startsWith(`${topic.id}/`));
}
