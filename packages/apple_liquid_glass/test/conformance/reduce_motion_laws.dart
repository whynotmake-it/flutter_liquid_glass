/// What every entry of the registry does under Reduce Motion: the test that
/// holds its law, or the reason it moves the same.
///
/// The `reduce-motion` check holds that the preference reaches everything
/// an entry builds and presents; this map holds that someone decided what
/// it does there.
library;

/// What an entry does under Reduce Motion.
sealed class const ReduceMotionLaw();

/// The test that holds the entry's law under Reduce Motion: [file], a path
/// under the package, and [test], words of the test's name as the file
/// writes them.
final class const HeldBy(final String file, final String test)
    extends ReduceMotionLaw;

/// The entry moves the same under Reduce Motion, for the reason [because]:
/// the passport's word, or that nothing in it moves.
final class const Unchanged(final String because) extends ReduceMotionLaw;

const _button = HeldBy(
  'test/button_test.dart',
  r'Reduce Motion from $name keeps the glow and drops the',
);
const _press = HeldBy(
  'test/motion_laws/glass_press_test.dart',
  'under Reduce Motion it glows but never deforms',
);
const _menu = HeldBy(
  'test/menu/reduced_motion_test.dart',
  'under Reduce Motion a button and its menu cross-fade in place on',
);
const _switch = HeldBy(
  'test/switch_test.dart',
  'Reduce Motion from MotionTraitsOverride keeps the thumb',
);
const _slider = HeldBy(
  'test/slider_test.dart',
  'Reduce Motion from MotionTraitsOverride keeps the thumb',
);
const _stepper = Unchanged(
  'nothing moves but the press highlight; UIKit reads no Reduce Motion '
  'flag here (stepper passport)',
);
const _pageControl = Unchanged(
  'UIKit reads no Reduce Motion flag in the page control (page control '
  'passport)',
);
const _sectionIndex = Unchanged(
  'a scrub highlights the title under the finger and moves nothing',
);
const _row = Unchanged('a press fades the fill in and out; nothing moves');
const _swipe = Unchanged(
  'UIKit reads no Reduce Motion flag in swipe actions: the reveal, the '
  'snap back, the full swipe and the delete keep their springs (swipe '
  'actions passport)',
);
const _segmented = HeldBy(
  'test/motion_laws/reduced_motion_laws_test.dart',
  "'lens segmented'",
);
const _tabBar = HeldBy(
  'test/tab_minimize_widget_test.dart',
  'under Reduce Motion lifts nothing and still expands the',
);
const _sidebar = HeldBy(
  'test/tab_scaffold_regular_test.dart',
  "the sidebar's morph takes Reduce Motion from the traits of",
);
const _search = HeldBy(
  'test/motion_laws/search_replay_test.dart',
  'a quick tap barely lifts the field; reduced motion never does',
);
const _loupe = HeldBy(
  'test/motion_laws/text_loupe_test.dart',
  'under Reduce Motion the loupe opens, slides and closes the same',
);
const _datePicker = HeldBy(
  'test/motion_laws/date_picker_reduce_motion_test.dart',
  'reduced motion drops the label dim and fades the overlay',
);
const _wheel = Unchanged(
  'a wheel scrolls under the finger; UIKit reads Reduce Motion only for '
  "the compact picker's overlay (date picker passport)",
);
const _navigationBar = HeldBy(
  'test/navigation_bar_test.dart',
  'under Reduce Motion from the tree the inline title switches',
);
const _push = HeldBy(
  'test/page_route_test.dart',
  'under Reduce Motion a push cross-fades instead of sliding',
);
const _split = Unchanged(
  'UIKit reads no Reduce Motion flag for a column shown or hidden side by '
  'side: the same column motion (split view passport)',
);
const _sheet = HeldBy(
  'test/presentations/sheet_motion_style_test.dart',
  'under Reduce Motion a sheet keeps the measured law, whatever',
);
const _popover = HeldBy(
  'test/motion_laws/popover_replay_test.dart',
  'Reduce Motion keeps the size and only fades',
);
const _alert = HeldBy(
  'test/motion_laws/alert_replay_test.dart',
  'under Reduce Motion it presents at its size',
);
const _still = Unchanged('nothing in it moves');

/// The law of each entry, by its id.
const Map<String, ReduceMotionLaw> reduceMotionLaws = {
  'GlassButton': _button,
  'GlassButton.prominent': _button,
  'GlassButton.gray': _button,
  'RawGlassButton': _button,
  'GlassPopUpButton': _menu,
  'GlassMenuAnchor': HeldBy(
    'test/menu_anchor_test.dart',
    'under Reduce Motion a first open from code fades the menu in',
  ),
  'GlassContextMenu': HeldBy(
    'test/context_menu_test.dart',
    'under Reduce Motion the held view keeps its size until the',
  ),
  'GlassSwitch': _switch,
  'RawGlassSwitch': _switch,
  'GlassListRow.switch': _switch,
  'GlassSlider': _slider,
  'RawGlassSlider': _slider,
  'GlassStepper': _stepper,
  'RawGlassStepper': _stepper,
  'GlassPageControl': _pageControl,
  'RawGlassPageControl': _pageControl,
  'GlassSectionIndex': _sectionIndex,
  'RawGlassSectionIndex': _sectionIndex,
  'GlassListRow': _row,
  'GlassListRow.detail': _row,
  'RawGlassListRow': _row,
  'GlassSwipeActions': _swipe,
  'RawGlassSwipeActions': _swipe,
  'GlassSwipeActions.row': _swipe,
  'GlassSegmentedControl': _segmented,
  'RawGlassSelector': _segmented,
  'GlassTabBar': _tabBar,
  'GlassTabBarSearch': HeldBy(
    'test/motion_laws/search_tab_motion_test.dart',
    'under Reduce Motion the bar turns into the field on the reduced',
  ),
  'GlassTabBarAction': _press,
  'GlassTabBarCustomTrailing': _press,
  'GlassTabSidebar': _sidebar,
  'GlassTabSidebar.action': _sidebar,
  'GlassTabSidebar.rowBuilder': _sidebar,
  'GlassSearchField': _search,
  'GlassSearchField.clear': _press,
  'RawGlassSearchField': _search,
  'GlassTextField': _loupe,
  'GlassTextView': _loupe,
  'RawGlassTextField': _loupe,
  'GlassCompactDatePicker': _datePicker,
  'GlassListRow.datePicker': _datePicker,
  'GlassDatePicker': _datePicker,
  'RawGlassDatePicker': _datePicker,
  'GlassTimePicker': _wheel,
  'GlassCountDownPicker': _wheel,
  'GlassMonthYearPicker': _wheel,
  'GlassPicker': _wheel,
  'RawGlassWheel': _wheel,
  'GlassNavigationBar': _navigationBar,
  'GlassNavigationBar.titleItem': _navigationBar,
  'GlassToolbar': HeldBy(
    'test/toolbar_reduced_motion_test.dart',
    'on a push under Reduce Motion a group born beside one that',
  ),
  'GlassBarItem.menu': HeldBy(
    'test/bar_menu_test.dart',
    "under Reduce Motion a bar item's menu fades in on its",
  ),
  'GlassPageRoute': _push,
  'GlassPageRoute.zoom': HeldBy(
    'test/zoom_page_test.dart',
    'under Reduce Motion the page fades in and out in place, the',
  ),
  'GlassSplitView': _split,
  'GlassSplitView.style': _split,
  'GlassSplitView.secondaryOnly': _split,
  'GlassSplitView.sidebarButton': _press,
  'GlassSplitView.sidebarButtonBuilder': _press,
  'GlassSplitView.stacked': _push,
  'showGlassAlert': _alert,
  'showGlassActionSheet': _alert,
  'showGlassSheet': _sheet,
  'showGlassSheet.sheet': _sheet,
  'showGlassFullScreen': HeldBy(
    'test/full_screen_zoom_test.dart',
    'under Reduce Motion it fades in and out in place, the source',
  ),
  'showGlassPopover': _popover,
  'showGlassPopover.popover': _popover,
  'GlassToast': HeldBy(
    'test/motion/layout_motion_test.dart',
    'under Reduce Motion an item enters with its absent opacity alone',
  ),
  'GlassActivityIndicator': Unchanged(
    'the spinner keeps turning; UIKit reads no Reduce Motion flag in it '
    '(activity indicator passport)',
  ),
  'GlassProgressView': Unchanged(
    'no UIKit read or recording backs a change under Reduce Motion '
    '(progress view passport)',
  ),
  'GlassBadge': _still,
  'GlassBadge.text': _still,
  'GlassSearchIcon': _still,
  'GlassCloseIcon': _still,
};
