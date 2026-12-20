import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/activity_page.dart';
import 'package:apple_liquid_glass_example/components/alert_page.dart';
import 'package:apple_liquid_glass_example/components/badge_page.dart';
import 'package:apple_liquid_glass_example/components/button_page.dart';
import 'package:apple_liquid_glass_example/components/date_picker_page.dart';
import 'package:apple_liquid_glass_example/components/island_page.dart';
import 'package:apple_liquid_glass_example/components/keyboard_page.dart';
import 'package:apple_liquid_glass_example/components/list_page.dart';
import 'package:apple_liquid_glass_example/components/menu_page.dart';
import 'package:apple_liquid_glass_example/components/navigation_bar_page.dart';
import 'package:apple_liquid_glass_example/components/page_control_page.dart';
import 'package:apple_liquid_glass_example/components/page_view_page.dart';
import 'package:apple_liquid_glass_example/components/picker_page.dart';
import 'package:apple_liquid_glass_example/components/popover_page.dart';
import 'package:apple_liquid_glass_example/components/progress_page.dart';
import 'package:apple_liquid_glass_example/components/refresh_page.dart';
import 'package:apple_liquid_glass_example/components/search_field_page.dart';
import 'package:apple_liquid_glass_example/components/segmented_page.dart';
import 'package:apple_liquid_glass_example/components/sheet_page.dart';
import 'package:apple_liquid_glass_example/components/slider_page.dart';
import 'package:apple_liquid_glass_example/components/split_view_page.dart';
import 'package:apple_liquid_glass_example/components/stepper_page.dart';
import 'package:apple_liquid_glass_example/components/surface_page.dart';
import 'package:apple_liquid_glass_example/components/switch_page.dart';
import 'package:apple_liquid_glass_example/components/tab_bar_page.dart';
import 'package:apple_liquid_glass_example/components/text_field_page.dart';
import 'package:apple_liquid_glass_example/components/toast_page.dart';
import 'package:apple_liquid_glass_example/components/tooltip_page.dart';
import 'package:apple_liquid_glass_example/gallery_bar.dart';
import 'package:apple_liquid_glass_example/greenhouse/greenhouse_card.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A component of the catalog: its icon, its plain name, the classes it is
/// in the package, and its page.
typedef Component = (IconData, Color, String, String, Widget Function());

/// The gallery's home: every component of the package, each a row that
/// opens the component live, with its parameters to try and what can be
/// made of it: over the catalog on a phone, beside it on a wider window.
class const ComponentsPage({super.key}) extends StatelessWidget {
  static const sections = <(String, List<Component>)>[
    (
      'Material',
      [
        (
          CupertinoIcons.drop_fill,
          GlassColors.systemBlue,
          'Surface',
          'GlassSurface, GlassGroup, Glass',
          SurfacePage.new,
        ),
        (
          CupertinoIcons.circle_grid_hex_fill,
          GlassColors.systemBlue,
          'Island',
          'GlassContainer, GlassIsland',
          IslandPage.new,
        ),
      ],
    ),
    (
      'Controls',
      [
        (
          CupertinoIcons.capsule_fill,
          GlassColors.systemBlue,
          'Button',
          'GlassButton, GlassPopUpButton',
          ButtonPage.new,
        ),
        (
          CupertinoIcons.power,
          GlassColors.systemGreen,
          'Switch',
          'GlassSwitch',
          SwitchPage.new,
        ),
        (
          CupertinoIcons.slider_horizontal_3,
          GlassColors.systemOrange,
          'Slider',
          'GlassSlider',
          SliderPage.new,
        ),
        (
          CupertinoIcons.plus_slash_minus,
          GlassColors.systemGray,
          'Stepper',
          'GlassStepper',
          StepperPage.new,
        ),
        (
          CupertinoIcons.rectangle_split_3x1_fill,
          Color(0xFF5E5CE6),
          'Segmented control',
          'GlassSegmentedControl',
          SegmentedPage.new,
        ),
        (
          CupertinoIcons.ellipsis,
          Color(0xFF40C8E0),
          'Page control',
          'GlassPageControl',
          PageControlPage.new,
        ),
        (
          CupertinoIcons.slider_horizontal_below_rectangle,
          Color(0xFF5856D6),
          'Picker',
          'GlassPicker',
          PickerPage.new,
        ),
        (
          CupertinoIcons.rectangle_on_rectangle,
          Color(0xFF30B0C7),
          'Pages',
          'GlassPageScrollPhysics',
          PageViewPage.new,
        ),
      ],
    ),
    (
      'Indicators',
      [
        (
          CupertinoIcons.slowmo,
          GlassColors.systemGray,
          'Activity indicator',
          'GlassActivityIndicator',
          ActivityIndicatorPage.new,
        ),
        (
          CupertinoIcons.chart_bar_fill,
          GlassColors.systemBlue,
          'Progress view',
          'GlassProgressView, GlassProgressView.timer',
          ProgressViewPage.new,
        ),
        (
          CupertinoIcons.arrow_clockwise,
          GlassColors.systemGreen,
          'Refresh control',
          'GlassSliverRefreshControl',
          RefreshControlPage.new,
        ),
      ],
    ),
    (
      'Content',
      [
        (
          CupertinoIcons.list_bullet,
          GlassColors.systemGray,
          'List',
          'GlassListSection, GlassListRow, GlassSwipeActions',
          ListPage.new,
        ),
        (
          CupertinoIcons.calendar,
          GlassColors.systemRed,
          'Date picker',
          'GlassCompactDatePicker, GlassDatePicker, GlassTimePicker, '
              'GlassCountDownPicker, GlassMonthYearPicker',
          DatePickerPage.new,
        ),
        (
          CupertinoIcons.search,
          GlassColors.systemGray,
          'Search field',
          'GlassSearchField',
          SearchFieldPage.new,
        ),
        (
          CupertinoIcons.textformat,
          GlassColors.systemBlue,
          'Text field',
          'GlassTextField, GlassEditMenu',
          TextFieldPage.new,
        ),
        (
          CupertinoIcons.keyboard,
          GlassColors.systemGray,
          'Keyboard',
          'GlassKeyboardBar, GlassKeyboardDismissBehavior',
          KeyboardPage.new,
        ),
        (
          CupertinoIcons.app_badge_fill,
          GlassColors.systemRed,
          'Badge',
          'GlassBadge',
          BadgePage.new,
        ),
      ],
    ),
    (
      'Menus and presentations',
      [
        (
          CupertinoIcons.ellipsis_circle_fill,
          Color(0xFF5E5CE6),
          'Menu',
          'GlassMenuAnchor, GlassMenuItem, GlassSubmenu, GlassContextMenu',
          MenuPage.new,
        ),
        (
          CupertinoIcons.exclamationmark_bubble_fill,
          Color(0xFFFF375F),
          'Alert',
          'showGlassAlert, showGlassActionSheet, GlassAlertTextField',
          AlertPage.new,
        ),
        (
          CupertinoIcons.rectangle_stack_fill,
          Color(0xFF40C8E0),
          'Sheet',
          'showGlassSheet, showGlassFullScreen',
          SheetPage.new,
        ),
        (
          CupertinoIcons.bubble_middle_bottom_fill,
          GlassColors.systemOrange,
          'Popover',
          'showGlassPopover',
          PopoverPage.new,
        ),
        (
          CupertinoIcons.text_bubble_fill,
          GlassColors.systemGreen,
          'Toast',
          'showGlassToast, GlassToast, GlassToaster',
          ToastPage.new,
        ),
        (
          CupertinoIcons.text_bubble,
          GlassColors.systemGray,
          'Tooltip',
          'GlassTooltip',
          TooltipPage.new,
        ),
      ],
    ),
    (
      'Bars',
      [
        (
          CupertinoIcons.rectangle_dock,
          Color(0xFFBF5AF2),
          'Navigation bar and toolbar',
          'GlassNavigationBar, GlassToolbar, GlassPageScaffold',
          NavigationBarPage.new,
        ),
        (
          CupertinoIcons.square_split_1x2_fill,
          GlassColors.systemBlue,
          'Tab bar',
          'GlassTabBar, GlassTabScaffold',
          TabBarPage.new,
        ),
        (
          CupertinoIcons.rectangle_split_3x1_fill,
          Color(0xFF5E5CE6),
          'Split view',
          'GlassSplitView, GlassSplitViewController',
          SplitViewPage.new,
        ),
      ],
    ),
  ];

  /// Every component, in the catalog's order.
  static List<Component> get all => [
    for (final (_, components) in sections) ...components,
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Components'),
      trailing: galleryItems(context),
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Text(
                'Open one to try it: the component itself, its parameters '
                'to turn, and what can be made of it. The drop in the bar '
                'draws everything flat or in glass.',
                style: TextStyle(
                  color: GlassDynamicColor.resolve(
                    GlassColors.secondaryLabel,
                    context,
                  ),
                  fontSize: 16,
                  height: 1.3,
                ),
              ),
            ),
          ),
          const SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: GreenhouseCard(),
            ),
          ),
          for (final (header, components) in sections)
            GlassListSection(
              header: Text(header),
              children: [
                for (final (icon, color, title, classes, page) in components)
                  GlassListRow(
                    leading: SettingsIcon(icon: icon, color: color),
                    title: Text(title),
                    subtitle: Text(classes),
                    accessories: const [
                      GlassListAccessory.disclosureIndicator(),
                    ],
                    onPressed: () => GlassTabStack.of(
                      context,
                    ).push(GlassPage(title: title, child: page())),
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// What stands beside the catalog on a wider window until a component is
/// open.
class const ComponentsPlaceholder({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = GlassDynamicColor.resolve(
      GlassColors.secondaryLabel,
      context,
    );
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.square_grid_2x2, size: 48, color: color),
          const SizedBox(height: 12),
          Text(
            'Choose a component',
            style: TextStyle(color: color, fontSize: 17),
          ),
        ],
      ),
    );
  }
}
