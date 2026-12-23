import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/sidebar_glyph.dart'
    show GlassSidebarGlyph;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'reference.dart';

// Why a section index fails the checks of a value it would step back to.
const _indexHoldsNoValue =
    "an index holds no value of its own, as UIKit's: it has none until a "
    'title is picked, and a step from none picks the first title or the '
    'last, so no step leads back to none';

/// Every public interactive widget of the package, and the reference
/// controls that calibrate the checks.
final List<Entry> registry = [
  Entry(
    'GlassButton',
    covers: const ['GlassButton'],
    kind: Kind.pressable,
    build: (probe, {required enabled}) => GlassButton(
      onPressed: enabled ? () => probe.add('pressed') : null,
      child: const Text('Save'),
    ),
  ),
  Entry(
    'GlassButton.prominent',
    covers: const [],
    kind: Kind.pressable,
    exempt: const {
      'contrast-light': Exemption(
        '"Save": expected contrast ratio of at least 4.5 but found 3.52 for '
        'a font size of 17.0',
        because:
            'iOS 27 colours: a prominent button is a white label on '
            'systemBlue, measured as #0088FF (GlassColors.systemBlue, states '
            'passport), which is 3.52:1 on iOS too; with Increase Contrast '
            'systemBlue is #1E6EF4, 4.58:1',
      ),
      'contrast-dark': Exemption(
        '"Save": expected contrast ratio of at least 4.5 but found 3.23 for '
        'a font size of 17.0',
        because:
            'iOS 27 colours: a white label on dark systemBlue, measured as '
            '#0091FF (GlassColors.systemBlue, states passport), is 3.23:1 on '
            'iOS too',
      ),
    },
    build: (probe, {required enabled}) => GlassButton.prominent(
      onPressed: enabled ? () => probe.add('pressed') : null,
      child: const Text('Save'),
    ),
  ),
  Entry(
    'GlassButton.gray',
    covers: const [],
    kind: Kind.pressable,
    build: (probe, {required enabled}) => GlassButton.gray(
      onPressed: enabled ? () => probe.add('pressed') : null,
      child: const Text('Save'),
    ),
  ),
  Entry(
    'GlassPopUpButton',
    covers: const ['GlassPopUpButton', 'GlassPopUpItem'],
    kind: Kind.opener,
    marker: find.text('Second'),
    inside: find.text('Second'),
    build: (probe, {required enabled}) => GlassPopUpButton<int>(
      value: 1,
      menuChildren: const [
        GlassPopUpItem(value: 1, title: 'First'),
        GlassPopUpItem(value: 2, title: 'Second'),
      ],
      onChanged: enabled ? (value) => probe.add('chosen') : null,
    ),
  ),
  Entry(
    'RawGlassButton',
    covers: const ['RawGlassButton'],
    look: Look.builder,
    kind: Kind.pressable,
    build: (probe, {required enabled}) => RawGlassButton(
      onPressed: enabled ? () => probe.add('pressed') : null,
      builder: (context, details) {
        probe.states = details.states;
        return GlassSurface.live(frame: details.body, child: details.label);
      },
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: GlassDefaultTextStyle(
          role: GlassTextRole.body,
          child: Text('Press'),
        ),
      ),
    ),
  ),
  Entry(
    'GlassMenuAnchor',
    covers: const [
      'GlassMenuAnchor',
      'GlassMenuController',
      'GlassMenuDeferred',
      'GlassMenuDivider',
      'GlassMenuItem',
      'GlassMenuSection',
      'GlassMenuSelection',
      'GlassMenuWidget',
      'GlassSubmenu',
    ],
    exempt: const {
      'contrast-light': Exemption(
        '"Section": expected contrast ratio of at least 4.5 but found 3.44 '
        'for a font size of 13.0',
        because:
            'iOS 27 colours: a menu section header is secondaryLabel, '
            '#3C3C43 at 0.6 (menu API passport), on the menu glass, which '
            'is this ratio on iOS too',
      ),
    },
    kind: Kind.opener,
    marker: find.text('First item'),
    inside: find.text('First item'),
    build: (probe, {required enabled}) => GlassMenuAnchor(
      enabled: enabled,
      menuChildren: _menu(probe),
      builder: (context, controller, child) => GlassButton(
        onPressed: enabled ? controller.open : null,
        semanticLabel: 'More',
        child: const Text('More'),
      ),
    ),
  ),
  Entry(
    'GlassContextMenu',
    covers: const ['GlassContextMenu'],
    exempt: const {
      'contrast-light': Exemption(
        '"Section": expected contrast ratio of at least 4.5 but found 3.34 '
        'for a font size of 13.0',
        because:
            'iOS 27 colours: a menu section header is secondaryLabel, '
            '#3C3C43 at 0.6 (menu API passport), on the menu glass, which '
            'is this ratio on iOS too',
      ),
    },
    kind: Kind.opener,
    openGesture: OpenGesture.longPress,
    contextMenu: true,
    marker: find.text('First item'),
    inside: find.text('First item'),
    build: (probe, {required enabled}) => GlassContextMenu(
      enabled: enabled,
      menuChildren: _menu(probe),
      child: const SizedBox(
        width: 120,
        height: 80,
        child: ColoredBox(
          color: Color(0xFF3478F6),
          child: Center(child: Text('Photo')),
        ),
      ),
    ),
  ),
  Entry(
    'GlassSwitch',
    covers: const ['GlassSwitch'],
    kind: Kind.toggle,
    build: (probe, {required enabled}) => Held<bool>(
      probe: probe,
      initial: false,
      builder: (context, value, set) => GlassSwitch(
        value: value,
        semanticLabel: 'Wi-Fi',
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'RawGlassSwitch',
    covers: const ['RawGlassSwitch'],
    look: Look.builder,
    kind: Kind.toggle,
    build: (probe, {required enabled}) => Held<bool>(
      probe: probe,
      initial: false,
      builder: (context, value, set) => RawGlassSwitch(
        value: value,
        semanticLabel: 'Wi-Fi',
        onChanged: enabled ? set : null,
        builder: (context, details) {
          probe.states = details.states;
          return GlassSurface.live(
            frame: details.thumb,
            child: const SizedBox.expand(),
          );
        },
      ),
    ),
  ),
  Entry(
    'GlassSlider',
    covers: const ['GlassSlider'],
    kind: Kind.value,
    width: 300,
    build: (probe, {required enabled}) => Held<double>(
      probe: probe,
      initial: 0.5,
      builder: (context, value, set) => GlassSlider(
        value: value,
        semanticLabel: 'Volume',
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'RawGlassSlider',
    covers: const ['RawGlassSlider'],
    look: Look.builder,
    kind: Kind.value,
    width: 300,
    build: (probe, {required enabled}) => Held<double>(
      probe: probe,
      initial: 0.5,
      builder: (context, value, set) => RawGlassSlider(
        value: value,
        semanticLabel: 'Volume',
        onChanged: enabled ? set : null,
        builder: (context, details) {
          probe.states = details.states;
          return GlassSurface.live(
            frame: details.thumb,
            child: const SizedBox.expand(),
          );
        },
      ),
    ),
  ),
  Entry(
    'GlassStepper',
    covers: const ['GlassStepper'],
    kind: Kind.value,
    build: (probe, {required enabled}) => Held<double>(
      probe: probe,
      initial: 5,
      builder: (context, value, set) => GlassStepper(
        value: value,
        max: 10,
        semanticLabel: 'Quantity',
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'RawGlassStepper',
    covers: const ['RawGlassStepper'],
    look: Look.builder,
    kind: Kind.value,
    build: (probe, {required enabled}) => Held<double>(
      probe: probe,
      initial: 5,
      builder: (context, value, set) => RawGlassStepper(
        value: value,
        max: 10,
        semanticLabel: 'Quantity',
        onChanged: enabled ? set : null,
        builder: (context, details) {
          probe.states = details.states;
          return const ColoredBox(color: Color(0xFFE5E5EA));
        },
      ),
    ),
  ),
  Entry(
    'GlassPageControl',
    covers: const ['GlassPageControl'],
    kind: Kind.value,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 2,
      builder: (context, value, set) => GlassPageControl(
        count: 5,
        page: value,
        semanticLabel: 'Page',
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'RawGlassPageControl',
    covers: const ['RawGlassPageControl'],
    look: Look.builder,
    kind: Kind.value,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 2,
      builder: (context, value, set) => RawGlassPageControl(
        count: 5,
        page: value,
        semanticLabel: 'Page',
        onChanged: enabled ? set : null,
        builder: (context, details) {
          probe.states = details.states;
          return const ColoredBox(color: Color(0xFF8E8E93));
        },
      ),
    ),
  ),
  Entry(
    'GlassSectionIndex',
    covers: const ['GlassSectionIndex'],
    kind: Kind.value,
    noDisabledForm:
        'the section index has no disabled state in UIKit; a table '
        'view with nothing to jump to shows none',
    arrowAxis: Axis.vertical,
    part: find.byType(InputRegion).last,
    exempt: const {
      'semantics-role': Exemption(
        'no node has a value with increase and decrease',
        because: _indexHoldsNoValue,
      ),
      'semantics-actions': Exemption(
        'decrease did not lower the value',
        because: _indexHoldsNoValue,
      ),
      'tap-target': Exemption(
        '"Section index": expected an adjustable target of at least '
        'Size(44.0, 44.0), but found Size(15.0, 160.0)',
        because:
            "UIKit's index is 15 points wide beside a plain list, measured "
            'on the iOS 27.2 simulator (list API passport, "Section index"), '
            'and as tall as the list',
      ),
      'key-arrows': Exemption(
        'Arrow Up does not step it back',
        because: _indexHoldsNoValue,
      ),
      'key-arrows-rtl': Exemption(
        'Arrow Up does not step it back',
        because: _indexHoldsNoValue,
      ),
      'key-home-end': Exemption(
        'Home does not reach the start',
        because: _indexHoldsNoValue,
      ),
      'mouse-hover': Exemption(
        'hover draws nothing',
        because:
            "UIKit's index draws nothing behind its titles, at rest or "
            'tracked, by default (list API passport, "Index glyphs and '
            "scrubbing\"); an app's hoverColor draws one",
      ),
    },
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: -1,
      builder: (context, value, set) => GlassSectionIndex(
        titles: const ['A', 'B', 'C', 'D', 'E'],
        onSelected: set,
        child: const SizedBox(width: 200, height: 160),
      ),
    ),
  ),
  Entry(
    'RawGlassSectionIndex',
    covers: const [
      'RawGlassSectionIndex',
      'GlassSectionIndexTarget',
      'GlassSectionIndexDetails',
      'GlassSectionIndexTitleDetails',
    ],
    look: Look.builder,
    kind: Kind.value,
    noDisabledForm:
        'the section index has no disabled state in UIKit; a table '
        'view with nothing to jump to shows none',
    arrowAxis: Axis.vertical,
    part: find.byType(InputRegion).last,
    exempt: const {
      'semantics-role': Exemption(
        'no node has a value with increase and decrease',
        because: _indexHoldsNoValue,
      ),
      'semantics-actions': Exemption(
        'decrease did not lower the value',
        because: _indexHoldsNoValue,
      ),
      'tap-target': Exemption(
        '"Section index": expected an adjustable target of at least '
        'Size(44.0, 44.0), but found Size(15.0, 160.0)',
        because:
            "UIKit's index is 15 points wide beside a plain list, measured "
            'on the iOS 27.2 simulator (list API passport, "Section index"), '
            'and as tall as the list',
      ),
      'key-arrows': Exemption(
        'Arrow Up does not step it back',
        because: _indexHoldsNoValue,
      ),
      'key-arrows-rtl': Exemption(
        'Arrow Up does not step it back',
        because: _indexHoldsNoValue,
      ),
      'key-home-end': Exemption(
        'Home does not reach the start',
        because: _indexHoldsNoValue,
      ),
    },
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: -1,
      builder: (context, value, set) => RawGlassSectionIndex(
        titles: const ['A', 'B', 'C', 'D', 'E'],
        onSelected: set,
        titleBuilder: (context, details) => Text(details.title),
        backgroundBuilder: (context, details) {
          probe.states = details.states;
          return const SizedBox.expand();
        },
        child: const SizedBox(width: 200, height: 160),
      ),
    ),
  ),
  Entry(
    'GlassSegmentedControl',
    covers: const ['GlassSegmentedControl', 'GlassSegment'],
    kind: Kind.selection,
    width: 300,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 1,
      builder: (context, value, set) => GlassSegmentedControl<int>(
        groupValue: value,
        semanticLabel: 'View',
        onChanged: enabled ? set : null,
        segments: const [
          GlassSegment(value: 0, label: Text('Day')),
          GlassSegment(value: 1, label: Text('Week')),
          GlassSegment(value: 2, label: Text('Month')),
        ],
      ),
    ),
  ),
  Entry(
    'RawGlassSelector',
    covers: const ['RawGlassSelector'],
    look: Look.builder,
    kind: Kind.selection,
    width: 300,
    height: 36,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 1,
      builder: (context, value, set) => RawGlassSelector(
        itemCount: 3,
        selectedIndex: value,
        semanticLabel: 'View',
        itemLabels: const ['Day', 'Week', 'Month'],
        onChanged: enabled ? set : null,
        itemBuilder: (context, item) => Center(
          child: GlassDefaultTextStyle(
            role: GlassTextRole.body,
            child: Text(const ['Day', 'Week', 'Month'][item.index]),
          ),
        ),
        builder: (context, details) {
          probe.states = details.states;
          return details.items();
        },
      ),
    ),
  ),
  Entry(
    'GlassTabBar',
    covers: const ['GlassTabBar', 'GlassTabDestination'],
    exempt: const {
      'contrast-light': Exemption(
        '"Library": expected contrast ratio of at least 4.5 but found 3.18 '
        'for a font size of 10.0',
        because:
            'iOS 27 colours: the selected tab label is the tint as UIKit '
            'draws it, measured as #0082FC (tab bar passport), on the lens, '
            'which the flat renderer draws at its measured #ECECEC: 3.18:1 '
            'for the 10 pt semibold label, as on iOS',
      ),
      'contrast-light-increased': _tabsIncreased,
    },
    kind: Kind.selection,
    width: 402,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 1,
      builder: (context, value, set) => GlassTabBar(
        selectedIndex: value,
        onDestinationSelected: enabled ? set : null,
        destinations: _tabs,
      ),
    ),
  ),
  Entry(
    'GlassTabBarSearch',
    covers: const ['GlassTabBarSearch', 'GlassSearchController'],
    exempt: const {
      'contrast-light': Exemption(
        '"Library": expected contrast ratio of at least 4.5 but found 3.18 '
        'for a font size of 10.0',
        because:
            'iOS 27 colours: the selected tab label is the tint as UIKit '
            'draws it, measured as #0082FC (tab bar passport), on the lens, '
            'which the flat renderer draws at its measured #ECECEC: 3.18:1 '
            'for the 10 pt semibold label, as on iOS',
      ),
      'contrast-light-increased': _tabsIncreased,
    },
    kind: Kind.selection,
    noDisabledForm:
        'the search tab has no disabled state; an app that cannot '
        'search leaves it out of the bar',
    focusStops: 2,
    part: find.text('Library'),
    width: 402,
    bounded: _searchTabBounds,
    build: (probe, {required enabled}) => _Owned<GlassSearchController>(
      create: GlassSearchController.new,
      dispose: (controller) => controller.dispose(),
      builder: (context, controller) => Held<int>(
        probe: probe,
        initial: 1,
        builder: (context, value, set) => GlassTabBar(
          selectedIndex: value,
          onDestinationSelected: enabled ? set : null,
          destinations: _tabs,
          trailing: GlassTabBarSearch(controller: controller),
        ),
      ),
    ),
  ),
  Entry(
    'GlassTabBarAction',
    covers: const ['GlassTabBarAction'],
    exempt: const {
      'contrast-light': Exemption(
        '"Library": expected contrast ratio of at least 4.5 but found 3.18 '
        'for a font size of 10.0',
        because:
            'iOS 27 colours: the selected tab label is the tint as UIKit '
            'draws it, measured as #0082FC (tab bar passport), on the lens, '
            'which the flat renderer draws at its measured #ECECEC: 3.18:1 '
            'for the 10 pt semibold label, as on iOS',
      ),
      'contrast-light-increased': _tabsIncreased,
    },
    kind: Kind.selection,
    focusStops: 2,
    part: find.text('Library'),
    width: 402,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 1,
      builder: (context, value, set) => GlassTabBar(
        selectedIndex: value,
        onDestinationSelected: enabled ? set : null,
        destinations: _tabs,
        trailing: GlassTabBarAction(
          icon: const SizedBox.square(dimension: 22),
          semanticLabel: 'Compose',
          onPressed: enabled ? () => probe.add('compose') : null,
        ),
      ),
    ),
  ),
  Entry(
    'GlassTabBarCustomTrailing',
    covers: const [
      'GlassTabBarCustomTrailing',
      'GlassTabBarTrailingDetails',
    ],
    exempt: const {
      'contrast-light': Exemption(
        '"Library": expected contrast ratio of at least 4.5 but found 3.18 '
        'for a font size of 10.0',
        because:
            'iOS 27 colours: the selected tab label is the tint as UIKit '
            'draws it, measured as #0082FC (tab bar passport), on the lens, '
            'which the flat renderer draws at its measured #ECECEC: 3.18:1 '
            'for the 10 pt semibold label, as on iOS',
      ),
      'contrast-light-increased': _tabsIncreased,
    },
    kind: Kind.selection,
    focusStops: 2,
    part: find.text('Library'),
    width: 402,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 1,
      builder: (context, value, set) => GlassTabBar(
        selectedIndex: value,
        onDestinationSelected: enabled ? set : null,
        destinations: _tabs,
        trailing: GlassTabBarCustomTrailing(
          (context, details) => GlassButton(
            onPressed: enabled ? () => probe.add('profile') : null,
            child: const Text('Me'),
          ),
        ),
      ),
    ),
  ),
  Entry(
    'GlassTabSidebar',
    covers: const ['GlassTabSidebar', 'GlassTabSidebarRow'],
    exempt: _sidebarContrast,
    kind: Kind.selection,
    arrowAxis: Axis.vertical,
    part: find.text('Library'),
    width: 280,
    height: 400,
    bounded: _sidebarBounds,
    build: _sidebar,
  ),
  Entry(
    'GlassTabSidebar.action',
    covers: const [],
    exempt: _sidebarContrast,
    kind: Kind.selection,
    arrowAxis: Axis.vertical,
    focusStops: 2,
    part: find.text('Library'),
    width: 280,
    height: 400,
    bounded: _sidebarBounds,
    build: (probe, {required enabled}) => _sidebar(
      probe,
      enabled: enabled,
      action: GlassTabBarAction(
        icon: const SizedBox.square(dimension: 22),
        semanticLabel: 'Compose',
        onPressed: enabled ? () => probe.add('compose') : null,
      ),
    ),
  ),
  Entry(
    'GlassTabSidebar.rowBuilder',
    covers: const [],
    look: Look.builder,
    kind: Kind.selection,
    arrowAxis: Axis.vertical,
    part: find.text('Library'),
    width: 280,
    height: 400,
    bounded: _sidebarBounds,
    build: (probe, {required enabled}) => _sidebar(
      probe,
      enabled: enabled,
      rowBuilder: (context, details) =>
          ValueListenableBuilder<Set<WidgetState>>(
            valueListenable: details.states,
            builder: (context, states, child) {
              if (details.index == 1) probe.states = states;
              return child!;
            },
            child: SizedBox(
              height: 52,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ExcludeSemantics(child: details.destination.label),
              ),
            ),
          ),
    ),
  ),
  Entry(
    'GlassSearchField',
    covers: const ['GlassSearchField'],
    exempt: const {
      'motion-clock': Exemption(
        'after the finger lifts it asks the binding for frames its clock '
        'does not run',
        because:
            "Flutter's selection overlay fades the edit menu in on a "
            '150 ms ticker of its own (_SelectionToolbarWrapper) around '
            "what contextMenuBuilder builds, the system's own edit menu",
      ),
    },
    kind: Kind.textInput,
    width: 340,
    bounded: _fieldWidth,
    build: (probe, {required enabled}) => GlassSearchField(
      enabled: enabled,
      onChanged: (text) => probe.add('text $text'),
    ),
  ),
  Entry(
    'GlassSearchField.clear',
    covers: const ['GlassClearButton'],
    kind: Kind.pressable,
    focusStops: 2,
    part: find.byWidgetPredicate(
      (widget) =>
          widget is InputRegion && widget.semantics?.label == 'Clear text',
    ),
    width: 340,
    bounded: _fieldWidth,
    build: (probe, {required enabled}) => _Owned<TextEditingController>(
      create: () => TextEditingController(text: 'glass'),
      dispose: (controller) => controller.dispose(),
      builder: (context, controller) => GlassSearchField(
        controller: controller,
        enabled: enabled,
        onChanged: (text) => probe.add('text $text'),
      ),
    ),
  ),
  Entry(
    'RawGlassSearchField',
    covers: const ['RawGlassSearchField'],
    look: Look.builder,
    kind: Kind.textInput,
    width: 340,
    height: 44,
    bounded: _fieldWidth,
    build: (probe, {required enabled}) => RawGlassSearchField(
      enabled: enabled,
      semanticLabel: 'Search',
      onChanged: (text) => probe.add('text $text'),
      builder: (context, details) {
        probe.states = details.states;
        return details.text(
          style: const TextStyle(fontSize: 17, color: Color(0xFF000000)),
          cursorColor: const Color(0xFF0000FF),
          backgroundCursorColor: const Color(0xFF808080),
          scale: GlassTextScale.of(context),
        );
      },
    ),
  ),
  Entry(
    'GlassTextField',
    covers: const ['GlassTextField'],
    exempt: const {
      'mouse-hover': Exemption(
        'hover draws nothing',
        because:
            'UITextField draws no hover: the pointer over it turns to the '
            'text cursor, which the field declares',
      ),
      'motion-clock': Exemption(
        'after the finger lifts it asks the binding for frames its clock '
        'does not run',
        because:
            "Flutter's selection overlay fades the edit menu in on a "
            '150 ms ticker of its own (_SelectionToolbarWrapper) around '
            "what contextMenuBuilder builds, the system's own edit menu",
      ),
    },
    kind: Kind.textInput,
    width: 340,
    bounded: _fieldWidth,
    build: (probe, {required enabled}) => GlassTextField(
      enabled: enabled,
      semanticLabel: 'Name',
      onChanged: (text) => probe.add('text $text'),
    ),
  ),
  Entry(
    'GlassTextView',
    covers: const ['GlassTextView'],
    exempt: const {
      'mouse-hover': Exemption(
        'hover draws nothing',
        because:
            'UITextView draws no hover: the pointer over it turns to the '
            'text cursor, which the view declares',
      ),
      'motion-clock': Exemption(
        'after the finger lifts it asks the binding for frames its clock '
        'does not run',
        because:
            "Flutter's selection overlay fades the edit menu in on a "
            '150 ms ticker of its own (_SelectionToolbarWrapper) around '
            "what contextMenuBuilder builds, the system's own edit menu",
      ),
    },
    kind: Kind.textInput,
    width: 340,
    height: 120,
    bounded: _fieldWidth,
    build: (probe, {required enabled}) => GlassTextView(
      enabled: enabled,
      semanticLabel: 'Notes',
      onChanged: (text) => probe.add('text $text'),
    ),
  ),
  Entry(
    'RawGlassTextField',
    covers: const ['RawGlassTextField'],
    look: Look.builder,
    kind: Kind.textInput,
    width: 340,
    height: 44,
    bounded: _fieldWidth,
    build: (probe, {required enabled}) => RawGlassTextField(
      enabled: enabled,
      semanticLabel: 'Name',
      onChanged: (text) => probe.add('text $text'),
      builder: (context, details) {
        probe.states = details.states;
        return details.text(
          style: const TextStyle(fontSize: 17, color: Color(0xFF000000)),
          cursorColor: const Color(0xFF0000FF),
          selectionColor: const Color(0x400000FF),
          scale: GlassTextScale.of(context),
        );
      },
    ),
  ),
  Entry(
    'GlassListRow',
    covers: const ['GlassListRow'],
    kind: Kind.pressable,
    part: find.text('General'),
    header: 'Settings',
    width: 402,
    bounded: _rowWidth,
    build: (probe, {required enabled}) => GlassListSection(
      header: const Text('Settings'),
      children: [
        GlassListRow(
          title: const Text('General'),
          accessories: const [GlassListAccessory.disclosureIndicator()],
          enabled: enabled,
          onPressed: () => probe.add('pressed'),
        ),
      ],
    ),
  ),
  Entry(
    'GlassListRow.detail',
    covers: const ['GlassListAccessory'],
    kind: Kind.pressable,
    part: find.byWidgetPredicate(
      (widget) =>
          widget is InputRegion && widget.semantics?.label == 'More info',
    ),
    width: 402,
    bounded: _rowWidth,
    build: (probe, {required enabled}) => GlassListSection(
      children: [
        GlassListRow(
          title: const Text('Network'),
          accessories: [
            GlassListAccessory.detail(onPressed: () => probe.add('pressed')),
          ],
          enabled: enabled,
        ),
      ],
    ),
  ),
  Entry(
    'RawGlassListRow',
    covers: const ['RawGlassListRow'],
    look: Look.builder,
    kind: Kind.pressable,
    width: 402,
    build: (probe, {required enabled}) => RawGlassListRow(
      enabled: enabled,
      onPressed: () => probe.add('pressed'),
      builder: (context, details) {
        probe.states = details.states;
        return const SizedBox(
          height: 53,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: GlassDefaultTextStyle(
              role: GlassTextRole.body,
              child: Text('General'),
            ),
          ),
        );
      },
    ),
  ),
  Entry(
    'GlassSwipeActions',
    covers: const ['GlassSwipeActions', 'GlassSwipeAction'],
    kind: Kind.actions,
    noDisabledForm:
        'a swipe action has no disabled state, as UIContextualAction '
        'has none; a row that cannot be used offers no actions, as '
        'GlassSwipeActions.row does',
    width: 402,
    bounded: _rowWidth,
    build: (probe, {required enabled}) => GlassSwipeActions(
      trailing: [
        GlassSwipeAction(
          title: 'Flag',
          onPressed: () => probe.add('Flag'),
        ),
        GlassSwipeAction(
          title: 'Delete',
          destructive: true,
          onPressed: () => probe.add('Delete'),
        ),
      ],
      child: GlassListRow(
        title: const Text('Message'),
        onPressed: () => probe.add('Message'),
      ),
    ),
  ),
  Entry(
    'RawGlassSwipeActions',
    covers: const ['RawGlassSwipeActions'],
    look: Look.builder,
    kind: Kind.actions,
    noDisabledForm:
        'a swipe action has no disabled state, as UIContextualAction '
        'has none; a row that cannot be used offers no actions, as '
        'GlassSwipeActions.row does',
    width: 402,
    build: (probe, {required enabled}) => RawGlassSwipeActions(
      trailing: [
        GlassSwipeAction(title: 'Flag', onPressed: () => probe.add('Flag')),
        GlassSwipeAction(
          title: 'Delete',
          onPressed: () => probe.add('Delete'),
        ),
      ],
      actionBuilder: (context, details) => const SizedBox(
        width: 74,
        child: ColoredBox(color: Color(0xFF8E8E93)),
      ),
      child: RawGlassButton(
        onPressed: () => probe.add('Message'),
        builder: (context, details) {
          probe.states = details.states;
          return GlassSurface.live(frame: details.body, child: details.label);
        },
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text('Message'),
        ),
      ),
    ),
  ),
  Entry(
    'GlassSwipeActions.row',
    covers: const [],
    kind: Kind.pressable,
    part: find.text('Message'),
    width: 402,
    // A row that cannot be used offers no actions, as UIKit's table view has
    // a row return no swipe configuration.
    bounded: _rowWidth,
    build: (probe, {required enabled}) => GlassSwipeActions(
      trailing: [
        if (enabled)
          GlassSwipeAction(
            title: 'Delete',
            onPressed: () => probe.add('Delete'),
          ),
      ],
      child: GlassListRow(
        title: const Text('Message'),
        enabled: enabled,
        onPressed: () => probe.add('pressed'),
      ),
    ),
  ),
  Entry(
    'GlassListRow.switch',
    covers: const [],
    kind: Kind.toggle,
    focusStops: 2,
    part: find.byType(GlassSwitch),
    width: 402,
    bounded: _rowWidth,
    build: (probe, {required enabled}) => Held<bool>(
      probe: probe,
      initial: false,
      builder: (context, value, set) => GlassListRow(
        title: const Text('Wi-Fi'),
        enabled: enabled,
        onPressed: () {},
        accessories: [
          GlassListAccessory.custom(
            GlassSwitch(
              value: value,
              semanticLabel: 'Wi-Fi',
              onChanged: enabled ? set : null,
            ),
          ),
        ],
      ),
    ),
  ),
  Entry(
    'GlassListRow.datePicker',
    covers: const [],
    kind: Kind.opener,
    marker: find.text('October 2026'),
    inside: find.text('15'),
    part: find.byType(GlassCompactDatePicker),
    width: 402,
    bounded: _rowWidth,
    build: (probe, {required enabled}) => Held<DateTime>(
      probe: probe,
      initial: DateTime(2026, 10, 3, 9, 41),
      builder: (context, value, set) => GlassListSection(
        children: [
          GlassListRow(
            title: const Text('Dinner'),
            enabled: enabled,
            accessories: [
              GlassListAccessory.custom(
                GlassCompactDatePicker(
                  value: value,
                  today: DateTime(2026, 10, 3),
                  semanticLabel: 'Date',
                  onChanged: enabled ? set : null,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  ),
  Entry(
    'GlassCompactDatePicker',
    covers: const ['GlassCompactDatePicker', 'GlassDatePickerMode'],
    kind: Kind.opener,
    marker: find.text('October 2026'),
    inside: find.text('15'),
    build: (probe, {required enabled}) => Held<DateTime>(
      probe: probe,
      initial: DateTime(2026, 10, 3, 9, 41),
      builder: (context, value, set) => GlassCompactDatePicker(
        value: value,
        today: DateTime(2026, 10, 3),
        semanticLabel: 'Date',
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'GlassDatePicker',
    covers: const ['GlassDatePicker', 'GlassDatePickerStyle'],
    kind: Kind.grid,
    pages: true,
    focusStops: 4,
    build: (probe, {required enabled}) => Held<DateTime>(
      probe: probe,
      initial: DateTime(2026, 10, 3, 9, 41),
      builder: (context, value, set) => GlassDatePicker(
        value: value,
        today: DateTime(2026, 10, 3),
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'GlassTimePicker',
    covers: const ['GlassTimePicker'],
    kind: Kind.value,
    wheel: true,
    focusStops: 3,
    build: (probe, {required enabled}) => Held<DateTime>(
      probe: probe,
      initial: DateTime(2026, 10, 3, 9, 41),
      builder: (context, value, set) => GlassTimePicker(
        value: value,
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'GlassCountDownPicker',
    covers: const ['GlassCountDownPicker'],
    kind: Kind.value,
    wheel: true,
    focusStops: 2,
    build: (probe, {required enabled}) => Held<Duration>(
      probe: probe,
      initial: const Duration(hours: 1, minutes: 30),
      builder: (context, value, set) => GlassCountDownPicker(
        value: value,
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'GlassMonthYearPicker',
    covers: const ['GlassMonthYearPicker'],
    kind: Kind.value,
    wheel: true,
    focusStops: 2,
    build: (probe, {required enabled}) => Held<DateTime>(
      probe: probe,
      initial: DateTime(2026, 10),
      builder: (context, value, set) => GlassMonthYearPicker(
        value: value,
        onChanged: enabled ? set : null,
      ),
    ),
  ),
  Entry(
    'GlassPicker',
    covers: const ['GlassPicker', 'GlassPickerColumn', 'GlassPickerStyle'],
    kind: Kind.value,
    wheel: true,
    width: 320,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 4,
      builder: (context, value, set) => GlassPicker(
        columns: [
          GlassPickerColumn(
            titles: const [
              'Zero',
              'One',
              'Two',
              'Three',
              'Four',
              'Five',
              'Six',
              'Seven',
            ],
            value: value,
            semanticLabel: 'Size',
            onChanged: enabled ? set : null,
          ),
        ],
      ),
    ),
  ),
  Entry(
    'RawGlassWheel',
    covers: const ['RawGlassWheel'],
    look: Look.builder,
    kind: Kind.value,
    wheel: true,
    width: 100,
    height: 200,
    bounded: _wheelBounds,
    build: (probe, {required enabled}) => Held<int>(
      probe: probe,
      initial: 4,
      builder: (context, value, set) => RawGlassWheel(
        count: 12,
        value: value,
        semanticLabel: 'Hour',
        rowLabel: (row) => '$row',
        onChanged: enabled ? set : null,
        rowBuilder: (context, row) => Center(child: Text('$row')),
        selectionBuilder: (context, selection) => ListenableBuilder(
          listenable: selection.statesListenable,
          builder: (context, _) {
            probe.states = selection.statesListenable.value;
            return const SizedBox.expand();
          },
        ),
      ),
    ),
  ),
  Entry(
    'RawGlassDatePicker',
    covers: const [
      'RawGlassDatePicker',
      'GlassDatePickerDayDetails',
      'GlassDatePickerTitleDetails',
      'GlassDatePickerArrowDetails',
      'GlassDatePickerMonthYearDetails',
      'GlassDatePickerWeekdayDetails',
    ],
    look: Look.builder,
    kind: Kind.grid,
    pages: true,
    focusStops: 4,
    part: find.text('October 2026'),
    build: (probe, {required enabled}) => Held<DateTime>(
      probe: probe,
      initial: DateTime(2026, 10, 3, 9, 41),
      builder: (context, value, set) => RawGlassDatePicker(
        value: value,
        today: DateTime(2026, 10, 3),
        onChanged: enabled ? set : null,
        dayBuilder: (context, day) => SizedBox.fromSize(
          size: day.size,
          child: Center(child: Text('${day.date.day}')),
        ),
        titleBuilder: (context, title) => ListenableBuilder(
          listenable: title.statesListenable,
          builder: (context, _) {
            probe.states = title.statesListenable.value;
            return Text(title.text);
          },
        ),
        arrowBuilder: (context, arrow) =>
            Center(child: Text(arrow.next ? '>' : '<')),
        weekdayBuilder: (context, weekday) => Text(weekday.label),
        monthYearBuilder: (context, details) => const SizedBox.expand(),
      ),
    ),
  ),
  Entry(
    'GlassNavigationBar',
    covers: const ['GlassNavigationBar', 'GlassBarItem', 'GlassBarButton'],
    kind: Kind.pressable,
    focusStops: 2,
    header: 'Inbox',
    part: find.text('Edit'),
    width: 402,
    height: 200,
    bounded: _page,
    build: (probe, {required enabled}) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Inbox'),
        leading: [
          GlassBarItem(
            label: const Text('Edit'),
            onPressed: enabled ? () => probe.add('pressed') : null,
          ),
        ],
        trailing: [
          GlassBarItem(
            icon: const SizedBox.square(dimension: 22),
            semanticLabel: 'Compose',
            onPressed: enabled ? () => probe.add('compose') : null,
          ),
        ],
      ),
      child: const SizedBox.expand(),
    ),
  ),
  Entry(
    'GlassNavigationBar.titleItem',
    covers: const [],
    kind: Kind.pressable,
    part: find.text('Thread'),
    width: 402,
    height: 200,
    bounded: _page,
    build: (probe, {required enabled}) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Inbox'),
        titleItem: GlassBarItem(
          label: const Text('Thread'),
          onPressed: enabled ? () => probe.add('pressed') : null,
        ),
      ),
      child: const SizedBox.expand(),
    ),
  ),
  Entry(
    'GlassToolbar',
    covers: const [
      'GlassToolbar',
      'GlassBarSpacer',
    ],
    kind: Kind.pressable,
    focusStops: 2,
    part: find.text('Edit'),
    width: 402,
    height: 200,
    bounded: _page,
    build: (probe, {required enabled}) => GlassPageScaffold(
      toolbar: GlassToolbar(
        items: [
          GlassBarItem(
            label: const Text('Edit'),
            onPressed: enabled ? () => probe.add('pressed') : null,
          ),
          const GlassBarSpacer.flexible(),
          GlassBarItem.prominent(
            label: const Text('Done'),
            onPressed: enabled ? () => probe.add('done') : null,
          ),
        ],
      ),
      child: const SizedBox.expand(),
    ),
  ),
  Entry(
    'GlassBarItem.menu',
    covers: const [],
    exempt: const {
      'contrast-light': Exemption(
        '"Section": expected contrast ratio of at least 4.5 but found 3.44 '
        'for a font size of 13.0',
        because:
            'iOS 27 colours: a menu section header is secondaryLabel, '
            '#3C3C43 at 0.6 (menu API passport), on the menu glass, which '
            'is this ratio on iOS too',
      ),
    },
    kind: Kind.opener,
    part: find.text('Sort'),
    marker: find.text('First item'),
    inside: find.text('First item'),
    width: 402,
    height: 200,
    bounded: _page,
    build: (probe, {required enabled}) => GlassPageScaffold(
      toolbar: GlassToolbar(
        items: [
          GlassBarItem(
            label: const Text('Sort'),
            menuChildren: enabled ? _menu(probe) : null,
          ),
        ],
      ),
      child: const SizedBox.expand(),
    ),
  ),
  Entry(
    'GlassPageRoute',
    covers: const [
      'GlassPageRoute',
      'GlassBackButtonDisplayMode',
    ],
    kind: Kind.overlay,
    dismissible: false,
    glassRoutes: true,
    marker: find.text(overlayText),
    build: (probe, {required enabled}) => Opener(
      show: (context) => Navigator.of(context).push(
        GlassPageRoute<void>(
          title: overlayText,
          builder: (context) => const GlassPageScaffold(
            navigationBar: GlassNavigationBar(
              title: Text(overlayText),
              previousPageTitle: 'Home',
            ),
            child: SizedBox.expand(),
          ),
        ),
      ),
    ),
  ),
  Entry(
    'GlassPageRoute.zoom',
    covers: const ['GlassZoomSource'],
    kind: Kind.overlay,
    dismissible: false,
    glassRoutes: true,
    marker: find.text(overlayText),
    build: (probe, {required enabled}) => _Owned<MotionSource>(
      create: MotionSource.new,
      dispose: (_) {},
      builder: (context, source) => Align(
        alignment: const Alignment(0, -0.8),
        child: GlassZoomSource(
          source: source,
          borderRadius: BorderRadius.circular(12),
          child: ProbeButton(
            label: openerLabel,
            onPressed: () => Navigator.of(context).push(
              GlassPageRoute<void>(
                source: source,
                title: overlayText,
                builder: (context) => const GlassPageScaffold(
                  navigationBar: GlassNavigationBar(
                    title: Text(overlayText),
                    previousPageTitle: 'Home',
                  ),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
  Entry(
    'GlassSplitView',
    covers: const [
      'GlassColumnDivider',
      'GlassSplitView',
      'GlassSplitViewColumn',
      'GlassSplitViewController',
    ],
    exempt: _dividerExemptions,
    kind: Kind.value,
    noDisabledForm:
        'the column divider has no disabled state; an app fixes the '
        'columns (resizable: false)',
    part: _divider,
    height: 400,
    bounded: _page,
    build: (probe, {required enabled}) => _resizableSplit(probe),
  ),
  Entry(
    'GlassSplitView.style',
    covers: const [],
    exempt: _dividerExemptions,
    kind: Kind.value,
    noDisabledForm:
        'the column divider has no disabled state; an app fixes the '
        'columns (resizable: false)',
    part: _divider,
    height: 400,
    bounded: _page,
    build: (probe, {required enabled}) => _resizableSplit(
      probe,
      style: const GlassSplitViewStyle(
        primaryBackgroundColor: Color(0xFFDDE8F0),
        dividerStyle: GlassColumnDividerStyle(
          grabberColor: WidgetStatePropertyAll(Color(0xFF3060A0)),
          grabberSize: Size(6, 40),
        ),
      ),
    ),
  ),
  Entry(
    'GlassSplitView.sidebarButton',
    covers: const [],
    kind: Kind.pressable,
    noDisabledForm:
        "the split view's sidebar button has no disabled state, as "
        "UISplitViewController's display mode button has none; an app "
        'hides it (showsSidebarButton: false)',
    part: _sidebarButton,
    height: 400,
    bounded: _page,
    build: (probe, {required enabled}) =>
        _splitOf(probe, mode: GlassSplitViewMode.beside),
  ),
  Entry(
    'GlassSplitView.secondaryOnly',
    covers: const [],
    kind: Kind.pressable,
    noDisabledForm:
        "the split view's sidebar button has no disabled state, as "
        "UISplitViewController's display mode button has none; an app "
        'hides it (showsSidebarButton: false)',
    part: _sidebarButton,
    height: 400,
    bounded: _page,
    build: (probe, {required enabled}) =>
        _splitOf(probe, mode: GlassSplitViewMode.secondaryOnly),
  ),
  Entry(
    'GlassSplitView.sidebarButtonBuilder',
    covers: const [],
    kind: Kind.pressable,
    part: find.byKey(const Key('own sidebar button')),
    height: 400,
    bounded: _page,
    build: (probe, {required enabled}) => _splitOf(
      probe,
      mode: GlassSplitViewMode.beside,
      builder: (context, details) => GlassButton(
        key: const Key('own sidebar button'),
        onPressed: enabled ? details.toggle : null,
        child: Text(details.semanticLabel),
      ),
    ),
  ),
  Entry(
    'GlassSplitView.stacked',
    covers: const [],
    kind: Kind.pressable,
    noDisabledForm:
        "the stacked columns' back button has no disabled state, "
        "as a navigation bar's back button has none",
    part: find.backButton(),
    height: 400,
    bounded: _page,
    build: (probe, {required enabled}) =>
        _splitOf(probe, mode: GlassSplitViewMode.stacked),
  ),
  Entry(
    'showGlassAlert',
    covers: const [
      'showGlassAlert',
      'GlassAlertAction',
      'GlassAlert',
      'GlassAlertActions',
      'GlassAlertFields',
      'GlassAlertDetails',
    ],
    kind: Kind.overlay,
    dismissible: false,
    marker: find.text(overlayText),
    inside: find.text('OK'),
    build: (probe, {required enabled}) => Opener(
      show: (context) => showGlassAlert(
        context: context,
        title: const Text(overlayText),
        actions: [
          const GlassAlertAction.cancel(child: Text('Cancel')),
          GlassAlertAction(
            onPressed: () => probe.add('inside'),
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  ),
  Entry(
    'showGlassActionSheet',
    covers: const ['showGlassActionSheet'],
    kind: Kind.overlay,
    marker: find.text(overlayText),
    inside: find.text('Share'),
    build: (probe, {required enabled}) => Opener(
      show: (context) => showGlassActionSheet(
        context: context,
        title: const Text(overlayText),
        actions: [
          GlassAlertAction(
            onPressed: () => probe.add('inside'),
            child: const Text('Share'),
          ),
          const GlassAlertAction.cancel(child: Text('Cancel')),
        ],
      ),
    ),
  ),
  Entry(
    'showGlassSheet',
    covers: const ['showGlassSheet', 'GlassSheet', 'GlassSheetDetent'],
    kind: Kind.overlay,
    marker: find.text(overlayText),
    inside: find.text('Inside'),
    build: (probe, {required enabled}) => Opener(
      show: (context) => showGlassSheet<void>(
        context: context,
        semanticLabel: 'Sheet',
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => _content(probe),
      ),
    ),
  ),
  Entry(
    'showGlassSheet.sheet',
    covers: const ['RawGlassSheet'],
    kind: Kind.overlay,
    marker: find.text(overlayText),
    inside: find.text('Inside'),
    build: (probe, {required enabled}) => Opener(
      show: (context) => showGlassSheet<void>(
        context: context,
        semanticLabel: 'Sheet',
        showDragHandle: true,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        builder: (context) => _content(probe),
      ),
    ),
  ),
  Entry(
    'showGlassFullScreen',
    covers: const ['showGlassFullScreen'],
    kind: Kind.overlay,
    dismissible: false,
    marker: find.text(overlayText),
    inside: find.text('Inside'),
    build: (probe, {required enabled}) => Opener(
      show: (context) => showGlassFullScreen<void>(
        context: context,
        semanticLabel: 'Cover',
        builder: (context) => _content(probe),
      ),
    ),
  ),
  Entry(
    'showGlassPopover',
    covers: const ['showGlassPopover'],
    kind: Kind.overlay,
    marker: find.text(overlayText),
    inside: find.text('Inside'),
    build: (probe, {required enabled}) => Opener(
      show: (context) => showGlassPopover<void>(
        context: context,
        anchor: GlassAnchor.context(context),
        semanticLabel: 'Popover',
        builder: (context) => _content(probe),
      ),
    ),
  ),
  Entry(
    'showGlassPopover.popover',
    covers: const ['RawGlassPopover'],
    kind: Kind.overlay,
    marker: find.text(overlayText),
    inside: find.text('Inside'),
    build: (probe, {required enabled}) => Opener(
      show: (context) => showGlassPopover<void>(
        context: context,
        anchor: const GlassAnchor.rect(Rect.fromLTWH(181, 60, 40, 40)),
        adaptation: GlassPopoverAdaptation.none,
        semanticLabel: 'Popover',
        builder: (context) => _content(probe),
      ),
    ),
  ),
  Entry(
    'GlassActivityIndicator',
    covers: const ['GlassActivityIndicator'],
    kind: Kind.display,
    announces: 'Loading',
    build: (probe, {required enabled}) => const GlassActivityIndicator(),
  ),
  Entry(
    'GlassProgressView',
    covers: const ['GlassProgressView'],
    kind: Kind.display,
    announces: '50%',
    width: 300,
    bounded: const {
      Axis.horizontal:
          'a bar spans the width it is given, as UIProgressView does',
    },
    build: (probe, {required enabled}) => const GlassProgressView(value: 0.5),
  ),
  Entry(
    'GlassBadge',
    covers: const ['GlassBadge'],
    exempt: const {
      'contrast-light': Exemption(
        '"3": expected contrast ratio of at least 4.5 but found 3.57 '
        'for a font size of 12.0',
        because: _badgeContrast,
      ),
    },
    kind: Kind.display,
    announces: '3',
    build: (probe, {required enabled}) => const GlassBadge.count(3),
  ),
  Entry(
    'GlassBadge.text',
    covers: const [],
    exempt: const {
      'contrast-light': Exemption(
        '"New": expected contrast ratio of at least 4.5 but found 3.57 '
        'for a font size of 12.0',
        because: _badgeContrast,
      ),
    },
    kind: Kind.display,
    announces: 'New',
    build: (probe, {required enabled}) => const GlassBadge.text('New'),
  ),
  Entry(
    'GlassSearchIcon',
    covers: const ['GlassSearchIcon'],
    kind: Kind.display,
    build: (probe, {required enabled}) => const GlassSearchIcon(),
  ),
  Entry(
    'GlassCloseIcon',
    covers: const ['GlassCloseIcon'],
    kind: Kind.display,
    build: (probe, {required enabled}) => const GlassCloseIcon(),
  ),
  Entry(
    'GlassToast',
    covers: const ['GlassToast'],
    kind: Kind.display,
    announces: 'Saved',
    build: (probe, {required enabled}) =>
        const GlassToast(title: Text('Saved')),
  ),
  ...references,
];

/// Public widgets that take no input, each with the reason.
const Map<String, String> nonInteractive = {
  'GlassMenuRow':
      "a part of a menu's look, drawn from its details inside the row's "
      'semantics and zone; it takes no input',
  'GlassMenuSectionHeader':
      "a part of a menu's look, drawn from its details inside the row's "
      'semantics and zone; it takes no input',
  'GlassMenuHighlight':
      "a part of a menu's look, painted from its details; it takes no "
      "input",
  'GlassMenuCheckmark': "a row's selection mark; it draws and takes no input",
  'GlassSheetBackground':
      "a part of a sheet's look, drawn from its details under the "
      "content; it "
      'takes no input',
  'GlassSheetDragHandle':
      "a part of a sheet's look, drawn inside the drag handle band, whose "
      "target, "
      "semantics and steps stay the sheet's; it takes no input",
  'GlassMenuRowDetails':
      "what a menu's row builder takes; the menu entries' entries check "
      "the "
      'rows',
  'GlassSwipeActionButton':
      "an action's look inside a swiped row, whose zone takes its input; "
      'GlassSwipeActions covers it',
  'ContextHoldMotion':
      'the measured growth of a held context menu view; no widget',
  'GlassScrollIndicator':
      'a bar over a scroll view that a held finger scrubs, which keys and '
      "screen readers do not reach, as UIKit's indicator; "
      'scroll_indicator_test holds its grab and scroll_indicator_motion_test '
      'its geometry',
  'RenderGlassScrollIndicator':
      'render object backing GlassScrollIndicator; '
      'not a standalone interactive control',
  'GlassActivityIndicatorSpokes':
      "a part of an activity indicator's look, drawn from its details; it"
      " "
      'takes no input',
  'GlassAlertTextField':
      "describes a field of an alert; alert_test holds the fields' input "
      'and showGlassAlert runs its checks',
  'GlassArrangement':
      'lays out two children, which take their own input; arrangement_test '
      'holds that a hidden child takes no touch and is not read',
  'GlassBackChevron':
      "a bar item's icon; the GlassBarButton around it takes the input",
  'GlassBarCustomItem':
      'a bar entry holding custom content, which takes its own input',
  'GlassBarEntry': 'the sealed base of GlassBarItem and GlassBarSpacer',
  'GlassBarSearchItem':
      "a toolbar's search entry; its GlassSearchField and close "
      "GlassButton "
      'take the input',
  'GlassClip': 'clips its child to a glass shape',
  'GlassSearchScope':
      'gives the widgets below a search controller; draws nothing',
  'GlassPageView':
      'a PageView and a GlassPageControl, whose input the GlassPageControl '
      'entry checks; page_view_test holds the two together',
  'GlassContentScroll':
      'reports scroll edges to the bars; the scrollable '
      'inside it takes the input',
  'GlassDefaultTextStyle': 'provides a text style to its subtree',
  'GlassEditMenu':
      "the system's edit menu a text input shows for its selection, in "
      "the input's selection overlay; edit_menu_test holds what it asks "
      'the system for',
  'GlassEnvironmentOverride':
      'gives its subtree what the app knows about the window',
  'GlassGroup': 'merges the glass of its children',
  'GlassSelectorBody':
      "a part of a selector's look, drawn from the raw selector's "
      "details; "
      'the selector takes the input',
  'GlassSelectorLens':
      "a part of a selector's look, drawn from the raw selector's "
      "details; "
      'the selector takes the input',
  'GlassButtonFill':
      "a part of a button's look, the fill under its label; the button "
      'takes the input',
  'GlassButtonLabel':
      "a part of a button's look, the layout of its label; the button "
      "takes "
      'the input',
  'GlassDatePickerArrowChevron':
      "a part of a date picker's look, drawn from the raw date picker's "
      'details; the arrow around it takes the input',
  'GlassDatePickerDayCell':
      "a part of a date picker's look, drawn from the raw date picker's "
      "details; the day's zone around it takes the input",
  'GlassDatePickerTitleLabel':
      "a part of a date picker's look, drawn from the raw date picker's "
      'details; the title around it takes the input',
  'GlassListRowBody':
      "a part of a list row's look, drawn from the row's body details; "
      "the "
      'raw row around it takes the input',
  'GlassListRowMark':
      "a part of a list row's look, the glyph of its accessory; the row "
      "and "
      'its info button take the input',
  'GlassPageControlIndicators':
      "a part of a page control's look, drawn from the raw page control's"
      " "
      'details; the page control takes the input',
  'GlassSliderThumb':
      "a part of a slider's look, drawn from the raw slider's details; "
      "the "
      'slider takes the input',
  'GlassSliderTrack':
      "a part of a slider's look, drawn from the raw slider's details; "
      "the "
      'slider takes the input',
  'GlassTextFieldRow':
      'a list row holding a text field; the field takes the input',
  'GlassTextLoupe':
      'the loupe a text field raises over its caret; it draws and takes no '
      'input, text_loupe_test holds its parts and the fields that raise it',
  'GlassStepperPlatter':
      "a part of a stepper's look, drawn from the raw stepper's details; "
      "the "
      'stepper takes the input',
  'GlassStepperSign':
      "a part of a stepper's look, drawn from the raw stepper's details; "
      "the "
      'stepper takes the input',
  'GlassSwitchLabels':
      "a part of a switch's look, drawn from the raw switch's details; "
      "the "
      'switch takes the input',
  'GlassSwitchThumb':
      "a part of a switch's look, drawn from the raw switch's details; "
      "the "
      'switch takes the input',
  'GlassSwitchTrack':
      "a part of a switch's look, drawn from the raw switch's details; "
      "the "
      'switch takes the input',
  'GlassContainer':
      'groups glass islands and draws the glass of one that leaves; the '
      "islands' content takes the input; island_test holds its laws",
  'GlassIsland':
      'a glass body with an identity; its content takes the input, and an '
      'interactive one, or one whose controller a region feeds, lifts under '
      'touches it never takes; island_test holds how it comes, goes and '
      'morphs, interactive_glass_test and island_press_test its press',
  'GlassHighlightPaint':
      'paints the focus ring and hover on a part of a control',
  'FlatGlassSurface':
      "the flat body of a glass surface, for a renderer's own; the "
      "surface's "
      'content takes the input',
  'GlassLensShadows':
      "the shadows over a lifted lens's glass, for a renderer's own; the "
      'control that lifts the lens takes the input',
  'LiquidLensContent':
      "bends what a lifted lens selects, for a renderer's own; the "
      "control "
      'that lifts the lens takes the input; lens_content_test holds it',
  'GlassKeyboardDismissRegion':
      'tells the platform where touches on its child land, which go on to '
      'the child; keyboard_test holds it',
  'GlassKeyboardBar':
      "lays out an app's bar on the keyboard over the content; the bar "
      "and "
      'the content take the input; keyboard_bar_test holds its place',
  'GlassKeyboardInsets':
      "writes the keyboard's height and rest height for its subtree; what"
      " is "
      'below takes the input; keyboard_test holds it',
  'GlassListBackground': 'paints the grouped background behind sections',
  'GlassListContextMenu':
      'gives list rows their context menus; the rows and GlassContextMenu '
      'take the input',
  'GlassListEditing':
      'puts the rows below into editing; the rows take the input',
  'GlassListSection': 'lays out rows and a header; its rows are entries',
  'GlassPinnedSection':
      'pins a header over a section of slivers; the slivers take the input',
  'GlassMenuEntry': 'the sealed base of the menu entries',
  'GlassPageScaffold': 'lays out bars around content; its bars are entries',
  'GlassPane':
      'writes what its child reads of the window; draws nothing and takes no '
      'input',
  'GlassPopUpButtonDetails':
      "what a pop-up button's builder takes; the GlassPopUpButton entry "
      'checks the button',
  'GlassSafeAreaBar':
      "lays out an app's bar at an edge of the content; the bar and the "
      'content take the input; safe_area_bar_test holds its order',
  'GlassPlatformScope':
      'reads what the operating system decides about the window for its '
      'subtree',
  'GlassProgressBar':
      "a part of a progress view's look, drawn from its details; it takes"
      " "
      'no input',
  'GlassRendererScope': 'provides the renderer to its subtree',
  'GlassWheelFrame':
      "the band and fade around a picker's wheels; the wheels take the "
      'input, and picker_test and wheel_frame_test hold its drawing',
  'GlassScope': 'the root widget: theme and renderer',
  'GlassSliverListSection': 'the sliver form of GlassListSection',
  'GlassSearchFieldHost':
      'tells the search fields below the bar that hosts them',
  'GlassSliverRefreshControl':
      'a sliver its scroll view pulls; refresh_control_test holds the pull, '
      'the refresh and the end',
  'RawGlassSliverRefreshControl':
      "GlassSliverRefreshControl's core, a sliver its scroll view pulls; "
      'refresh_controller_test holds its controller and builder',
  'GlassMagnifier': 'draws what lies under it, magnified',
  'GlassBackdropFill':
      'draws what lies under it through a colour matrix; it takes no input',
  'GlassMaterialScope':
      'tells its subtree whether it sits on glass or an opaque fill, and '
      'glass in it what lies behind it',
  'GlassPresentationBoundary':
      'starts the scopes of a presented subtree afresh; it takes no input',
  'GlassVibrantFill':
      'draws the glass under it shifted, or its colour; it takes no input',
  'FlatMagnifier': 'draws what lies under it, magnified',
  'GlassSource': "describes a control's body to the presentation around it",
  'GlassSourceContent':
      'marks what a glass control draws on its glass, for the presentation '
      'around it to draw live; it takes no input',
  'GlassSourceScope':
      "hands a presentation's source to the GlassSource in it; the "
      'control keeps its input',
  'GlassSurface':
      'draws glass behind a child; an interactive one lifts under touches '
      'it never takes, as interactive_glass_test holds',
  'GlassTab':
      'a tab of a GlassTabScaffold, which its GlassTabBar shows as a '
      'GlassTabDestination',
  'GlassTabScaffold':
      'switches tabs and keeps the stack of each; its tab bar is an entry',
  'GlassTheme': 'provides the theme to its subtree',
  'GlassTintAdjustment': 'sets how the tint shows in its subtree',
  'GlassTintDimming':
      'dims the tint under a presentation while it comes in; its child takes '
      'the input',
  'GlassTraitsOverride': 'overrides accessibility traits for its subtree',
  'LensMotion': 'the lens law; a control runs it, it takes no input',
  'MenuRowSpec': 'describes a menu row to the layout law',
  'PageControlMotion': 'the page control law; a control runs it',
  'RawGlassList': 'animates the layout of keyed children',
  'RawGlassReorderHandle':
      'drags its row of a reordering RawGlassList, itself nothing outside '
      'one; list_reorder_test drives it',
  'RawTooltipScope': "gives a tooltip's message to the raw controls under it",
  'ScrollEdgeBand': 'draws the scroll edge band of a renderer',
  'ScrollEdgeMasked': 'masks content under the scroll edge bands',
  'SliderMotion': 'the slider law; a control runs it',
  'SwipeGroup':
      'keeps one swiped row of its subtree open; the rows are entries',
  'SwitchMotion': 'the switch law; a control runs it',
  'GlassFloatingTabBar':
      'places a GlassTabBar over its body; the tab bar is an entry',
  'GlassToastAction':
      "marks a toast's action, the app's own widget, so the toast stays "
      'while a screen reader navigates; toast_test holds it',
  'GlassToaster':
      'shows toasts over the app, which keeps its input; toast_test holds '
      'them',
  'GlassTooltip':
      "a mouse's hint around a child that keeps its input; it takes no "
      'focus and no click',
};

const _sidebarContrast = {
  'contrast-light': Exemption(
    '"Library": expected contrast ratio of at least 4.5 but found 3.52 '
    'for a font size of 17.0',
    because:
        'iOS 27 colours: the selected row of the tab sidebar is a pill of the '
        'tint, measured as (0, 136, 255), with white text and icon (tab '
        'sidebar passport): 3.52:1 for the 17 pt medium title, as on iOS',
  ),
  'contrast-dark': Exemption(
    '"Library": expected contrast ratio of at least 4.5 but found 3.23 '
    'for a font size of 17.0',
    because:
        "iOS 27 colours: the selected row's pill is the dark tint, "
        '(0, 145, 255), with white text and icon, as in the light '
        'appearance: 3.23:1 for the 17 pt medium title, as on iOS',
  ),
};

Widget _sidebar(
  Probe probe, {
  required bool enabled,
  GlassTabBarAction? action,
  GlassTabSidebarRowBuilder? rowBuilder,
}) => Held<int>(
  probe: probe,
  initial: 1,
  builder: (context, value, set) => GlassTabSidebar(
    selectedIndex: value,
    onDestinationSelected: enabled ? set : null,
    destinations: _tabs,
    action: action,
    rowBuilder: rowBuilder,
  ),
);

const _rowWidth = {
  Axis.horizontal:
      "a row spans its list, as Flutter's ListTile needs a bounded width",
};

const _fieldWidth = {
  Axis.horizontal:
      "a text field spans the width it is given, as Flutter's TextField "
      "needs a bounded width",
};

const _page = {
  Axis.horizontal:
      "a page fills its route, as Flutter's Scaffold needs bounded "
      "constraints",
  Axis.vertical:
      "a page fills its route, as Flutter's Scaffold needs bounded "
      "constraints",
};

const _sidebarBounds = {
  Axis.horizontal:
      "the sidebar is a scrolling column, as Flutter's ListView needs a "
      "bounded width",
  Axis.vertical:
      "the sidebar is a scrolling column, as Flutter's ListView needs a "
      "bounded height",
};

const _wheelBounds = {
  Axis.horizontal:
      "a wheel is a scrolling viewport, as Flutter's ListWheelScrollView "
      "needs bounded constraints",
  Axis.vertical:
      "a wheel is a scrolling viewport, as Flutter's ListWheelScrollView "
      "needs bounded constraints",
};

const _searchTabBounds = {
  Axis.horizontal:
      "the bar with a search tab lays its tabs, search and accessory "
      "across the room the scaffold gives it, as Flutter's NavigationBar "
      "needs a bounded width",
  Axis.vertical:
      "the bar with a search tab centres its group in the room the "
      "scaffold gives it above the bottom inset",
};

const _tabsIncreased = Exemption(
  '"Library": expected contrast ratio of at least 4.5 but found 3.87 for a '
  'font size of 10.0',
  because:
      'iOS 27 colours under Increase Contrast: the selected tab label is the '
      "tint's own variant, measured as #1E6EF4 on the 27.2 simulator, over "
      'the platter Increase Contrast leaves as it is (tab bar passport, IC): '
      '3.87:1, up from 3.18',
);

const _badgeContrast =
    'iOS 27 colours: a badge is white 12 pt medium text on systemRed, '
    '(255, 56, 60) in light (bars passport, badge), which is this ratio on '
    'iOS too';

const _tabs = [
  GlassTabDestination(
    icon: SizedBox.square(dimension: 24),
    label: Text('Home'),
  ),
  GlassTabDestination(
    icon: SizedBox.square(dimension: 24),
    label: Text('Library'),
  ),
  GlassTabDestination(
    icon: SizedBox.square(dimension: 24),
    label: Text('Settings'),
  ),
];

List<GlassMenuEntry> _menu(Probe probe) => [
  GlassMenuItem(title: 'First item', onPressed: () => probe.add('inside')),
  GlassMenuItem(title: 'Second item', onPressed: () => probe.add('second')),
  const GlassMenuDivider(),
  GlassMenuSection(
    title: 'Section',
    children: [
      GlassMenuItem(
        title: 'Checked',
        state: GlassMenuItemState.on,
        onPressed: () => probe.add('checked'),
      ),
    ],
  ),
  GlassSubmenu(
    title: 'More',
    children: [
      GlassMenuItem(title: 'Nested', onPressed: () => probe.add('nested')),
    ],
  ),
  GlassMenuWidget(
    height: 44,
    builder: (context) => const Center(child: Text('Widget row')),
  ),
  GlassMenuDeferred(
    () async => [GlassMenuItem(title: 'Loaded', onPressed: () {})],
  ),
];

Widget _content(Probe probe) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    const Padding(
      padding: EdgeInsets.all(16),
      child: Text(overlayText),
    ),
    ProbeButton(label: 'Inside', onPressed: () => probe.add('inside')),
  ],
);

const _dividerExemptions = {
  'tap-target': Exemption(
    '"Column divider": expected an adjustable target of at least '
    'Size(44.0, 44.0), but found Size(16.0, 400.0)',
    because:
        "the divider lies over both columns' edges: a zone 44 points "
        "wide would take touches from their rows' trailing accessories",
  ),
  'mouse-cursor': Exemption(
    'the cursor over it is SystemMouseCursor(resizeColumn), expected '
    'one of {SystemMouseCursor(click), SystemMou...',
    because:
        'the divider drags sideways, and a mouse over it shows the '
        'cursor that resizes a column, as a desktop split view does',
  ),
};

final _divider = find.byWidgetPredicate(
  (widget) =>
      widget is InputRegion &&
      widget.mouseCursor == SystemMouseCursors.resizeColumn,
);

final _sidebarButton = find.byType(GlassSidebarGlyph);

Widget _resizableSplit(Probe probe, {GlassSplitViewStyle? style}) =>
    _Owned<GlassSplitViewController>(
      create: () {
        final controller = GlassSplitViewController(primaryWidth: 160);
        probe.value = controller.primaryWidth;
        controller.addListener(() {
          probe.value = controller.primaryWidth;
          probe.add('value ${controller.primaryWidth}');
        });
        return controller;
      },
      dispose: (controller) => controller.dispose(),
      builder: (context, controller) => GlassSplitView(
        controller: controller,
        mode: GlassSplitViewMode.beside,
        primaryWidth: const GlassWidthRange(
          minimum: 0,
          preferred: 160,
          maximum: 400,
        ),
        minimumSecondaryWidth: 160,
        resizable: true,
        style: style,
        primary: const SizedBox.expand(),
        secondary: const SizedBox.expand(),
      ),
    );

// A split whose columns are pages with bars, its controller telling [probe]
// what the view's buttons show and hide.
Widget _splitOf(
  Probe probe, {
  required GlassSplitViewMode mode,
  GlassSidebarButtonBuilder? builder,
}) => _Owned<GlassSplitViewController>(
  create: () => _ToldSplit(probe),
  dispose: (controller) => controller.dispose(),
  builder: (context, controller) => GlassSplitView(
    controller: controller,
    mode: mode,
    sidebarButtonBuilder: builder,
    primary: const GlassPageScaffold(
      navigationBar: GlassNavigationBar(title: Text('List')),
      child: SizedBox.expand(),
    ),
    secondary: const GlassPageScaffold(
      navigationBar: GlassNavigationBar(title: Text('Detail')),
      child: SizedBox.expand(),
    ),
  ),
);

final class _ToldSplit(final Probe probe) extends GlassSplitViewController {
  @override
  void show(GlassSplitViewColumn column) {
    probe.add('show ${column.name}');
    super.show(column);
  }

  @override
  void hide(GlassSplitViewColumn column) {
    probe.add('hide ${column.name}');
    super.hide(column);
  }
}

class const _Owned<T extends Object>({
  required final T Function() create,
  required final void Function(T value) dispose,
  required final Widget Function(BuildContext context, T value) builder,
}) extends StatefulWidget {
  @override
  State<_Owned<T>> createState() => _OwnedState<T>();
}

class _OwnedState<T extends Object>() extends State<_Owned<T>> {
  late final T _value = widget.create();

  @override
  void dispose() {
    widget.dispose(_value);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
