/// Widget previews of apple_liquid_glass's top tier, one function each, for
/// Flutter's widget previewer (`flutter widget-preview start`).
///
/// Each function is annotated with [GlassPreview], which shows it in light and
/// in dark on an iPhone's window, inside [glassPreviewWrapper]: the
/// `GlassScope` the widgets draw their glass under, a backdrop for the glass to
/// read and a navigator for the menus, sheets and pages they open.
///
/// The previewer runs on the web, where the scope's adaptive renderer draws
/// fake glass.
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';

/// Every preview of this library, in the order the file declares them.
///
/// A function annotated with [GlassPreview] belongs here too: the example's
/// tests build each one in its wrapper, and check that this list names every
/// annotated function.
const glassPreviews = <Widget Function()>[
  buttonsPreview,
  listPreview,
  textFieldsPreview,
  navigationBarPreview,
  tabScaffoldPreview,
  sheetContentPreview,
  menuButtonsPreview,
  alertPreview,
  controlsPreview,
  toolbarPreview,
];

/// The window a preview draws in: an iPhone 16 Pro's in portrait, in points.
const glassPreviewSize = Size(402, 874);

/// A preview in light and in dark, on an iPhone's window, inside
/// [glassPreviewWrapper].
///
/// The previewer gives the brightness as the platform's, which a `GlassScope`
/// whose traits name none follows.
final class const GlassPreview(
  /// What the preview shows, followed in the previewer by its brightness.
  final String name,
) extends MultiPreview {
  @override
  List<Preview> get previews => [
    for (final brightness in const [Brightness.light, Brightness.dark])
      Preview(
        group: 'apple_liquid_glass',
        name: '$name, ${brightness.name}',
        size: glassPreviewSize,
        brightness: brightness,
        wrapper: glassPreviewWrapper,
      ),
  ];
}

/// Puts [child] where a preview draws it: under a `GlassScope` with its
/// default renderer, on a backdrop for the glass to read, as the one page of
/// a navigator, so what it opens opens inside the preview.
Widget glassPreviewWrapper(Widget child) => GlassScope(
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: _Backdrop(
      child: Navigator(
        pages: [GlassPage<void>(key: const ValueKey('preview'), child: child)],
        onDidRemovePage: (page) {},
      ),
    ),
  ),
);

class const _Backdrop({required final Widget child}) extends StatelessWidget {
  static const _stops = [
    GlassDynamicColor.withBrightness(
      color: Color(0xFFFFC9A8),
      darkColor: Color(0xFF3B1F5C),
    ),
    GlassDynamicColor.withBrightness(
      color: Color(0xFF9FD3FF),
      darkColor: Color(0xFF123F66),
    ),
    GlassDynamicColor.withBrightness(
      color: Color(0xFFB9F2C8),
      darkColor: Color(0xFF0E4A3A),
    ),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          for (final stop in _stops) GlassDynamicColor.resolve(stop, context),
        ],
      ),
    ),
    child: DefaultTextStyle(
      style: TextStyle(
        color: GlassDynamicColor.resolve(GlassColors.label, context),
        fontSize: 17,
      ),
      child: child,
    ),
  );
}

class const _Centered({required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: children,
      ),
    ),
  );
}

/// Buttons in their looks: glass, prominent, tinted, plain and disabled.
@GlassPreview('Buttons')
Widget buttonsPreview() => _Centered(
  children: [
    GlassButton(onPressed: () {}, child: const Text('Glass')),
    GlassButton.prominent(onPressed: () {}, child: const Text('Prominent')),
    GlassButton.tinted(onPressed: () {}, child: const Text('Tinted')),
    GlassButton.plain(onPressed: () {}, child: const Text('Plain')),
    const GlassButton(onPressed: null, child: Text('Disabled')),
  ],
);

/// A list section: a header, rows with a glyph, a detail, a switch and a
/// chevron, and a footer.
@GlassPreview('List section')
Widget listPreview() => const _ListPage();

class const _ListPage() extends StatefulWidget {
  @override
  State<_ListPage> createState() => _ListPageState();
}

class _ListPageState() extends State<_ListPage> {
  bool _water = true;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(vertical: 80),
    children: [
      GlassListSection(
        header: const Text('Plants'),
        footer: const Text('Reminders come at nine in the morning.'),
        children: [
          GlassListRow(
            leading: const Icon(CupertinoIcons.drop),
            title: const Text('Water reminders'),
            accessories: [
              GlassListAccessory.custom(
                GlassSwitch(
                  value: _water,
                  onChanged: (on) => setState(() => _water = on),
                ),
              ),
            ],
          ),
          GlassListRow(
            leading: const Icon(CupertinoIcons.sun_max),
            title: const Text('Light'),
            detail: const Text('Bright, indirect'),
            accessories: const [GlassListAccessory.disclosureIndicator()],
            onPressed: () {},
          ),
          GlassListRow(
            leading: const Icon(CupertinoIcons.tree),
            title: const Text('Fern'),
            subtitle: const Text('Kitchen window'),
            accessories: const [GlassListAccessory.disclosureIndicator()],
            onPressed: () {},
          ),
        ],
      ),
    ],
  );
}

/// Text fields: one with a label, a placeholder and a helper, one with an
/// error, and a search field.
@GlassPreview('Text fields')
Widget textFieldsPreview() => const _Centered(
  children: [
    GlassTextField(
      labelText: 'Name',
      placeholder: 'Fern',
      helperText: 'What the plant is called at home.',
    ),
    GlassTextField(
      labelText: 'Room',
      placeholder: 'Kitchen',
      errorText: 'Choose a room with a window.',
    ),
    GlassSearchField(placeholder: 'Search the plants'),
  ],
);

/// A page under a navigation bar with a large title and a button, over a
/// list that scrolls under the bar.
@GlassPreview('Navigation bar')
Widget navigationBarPreview() => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: GlassNavigationBar(
    largeTitle: const Text('Plants'),
    trailing: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.plus),
        semanticLabel: 'Add a plant',
        onPressed: () {},
      ),
    ],
  ),
  child: GlassContentScroll(
    child: ListView(
      children: [
        GlassListSection(
          children: [
            for (final plant in const ['Fern', 'Monstera', 'Pothos', 'Cactus'])
              GlassListRow(
                title: Text(plant),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () {},
              ),
          ],
        ),
      ],
    ),
  ),
);

/// A tab scaffold of three tabs, each a page under a navigation bar.
@GlassPreview('Tab scaffold')
Widget tabScaffoldPreview() => GlassTabScaffold(
  tabs: [
    for (final (id, icon, label) in const [
      ('plants', CupertinoIcons.tree, 'Plants'),
      ('rooms', CupertinoIcons.house, 'Rooms'),
      ('settings', CupertinoIcons.gear, 'Settings'),
    ])
      GlassTab(
        id: id,
        icon: Icon(icon),
        label: Text(label),
        builder: (context) => GlassPageScaffold(
          navigationBar: GlassNavigationBar(largeTitle: Text(label)),
          child: const SizedBox.expand(),
        ),
      ),
  ],
);

/// What an app gives a sheet to show: a page with Cancel and Done over a
/// form.
///
/// In a sheet the list takes `GlassSheet.scrollControllerOf`, which binds its
/// scroll to the sheet's drag; outside one there is none to take.
@GlassPreview('Sheet content')
Widget sheetContentPreview() => const _SheetContent();

class const _SheetContent() extends StatefulWidget {
  @override
  State<_SheetContent> createState() => _SheetContentState();
}

class _SheetContentState() extends State<_SheetContent> {
  int _light = 1;
  bool _remind = true;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: const Text('New plant'),
      leading: [GlassBarItem(label: const Text('Cancel'), onPressed: () {})],
      trailing: [
        GlassBarItem.prominent(label: const Text('Done'), onPressed: () {}),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          const GlassListSection(
            header: Text('Name'),
            children: [
              Padding(
                padding: EdgeInsets.all(12),
                child: GlassTextField(placeholder: 'Fern'),
              ),
            ],
          ),
          GlassListSection(
            header: const Text('Light'),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: GlassSegmentedControl<int>(
                  segments: const [
                    GlassSegment(value: 0, label: Text('Shade')),
                    GlassSegment(value: 1, label: Text('Indirect')),
                    GlassSegment(value: 2, label: Text('Sun')),
                  ],
                  groupValue: _light,
                  onChanged: (light) => setState(() => _light = light),
                ),
              ),
              GlassListRow(
                title: const Text('Remind me to water'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _remind,
                      onChanged: (on) => setState(() => _remind = on),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// A button that opens a menu, and a pop-up button that shows the value
/// chosen.
@GlassPreview('Menu buttons')
Widget menuButtonsPreview() => const _MenuButtons();

class const _MenuButtons() extends StatefulWidget {
  @override
  State<_MenuButtons> createState() => _MenuButtonsState();
}

class _MenuButtonsState() extends State<_MenuButtons> {
  String _room = 'Kitchen';

  @override
  Widget build(BuildContext context) => _Centered(
    children: [
      GlassMenuAnchor(
        menuChildren: [
          GlassMenuItem(
            title: 'New plant',
            icon: const Icon(CupertinoIcons.plus),
            onPressed: () {},
          ),
          GlassMenuItem(
            title: 'New room',
            icon: const Icon(CupertinoIcons.house),
            onPressed: () {},
          ),
        ],
        builder: (context, controller, child) => GlassButton(
          onPressed: controller.open,
          child: const Text('Add'),
        ),
      ),
      GlassPopUpButton<String>(
        value: _room,
        menuChildren: const [
          GlassPopUpItem(value: 'Kitchen', title: 'Kitchen'),
          GlassPopUpItem(value: 'Bedroom', title: 'Bedroom'),
          GlassPopUpItem(value: 'Balcony', title: 'Balcony'),
        ],
        onChanged: (room) => setState(() => _room = room),
      ),
    ],
  );
}

/// The body of an alert: a title, a message, and a cancel and a destructive
/// action.
@GlassPreview('Alert')
Widget alertPreview() => Center(
  child: GlassAlert(
    title: const Text('Delete the fern?'),
    message: const Text('Its watering history goes with it.'),
    actions: const [
      GlassAlertAction.cancel(child: Text('Cancel')),
      GlassAlertAction.destructive(child: Text('Delete')),
    ],
    onChosen: (action) {},
  ),
);

/// A switch, a slider and a segmented control.
@GlassPreview('Switch, slider and segmented control')
Widget controlsPreview() => const _Controls();

class const _Controls() extends StatefulWidget {
  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState() extends State<_Controls> {
  bool _on = true;
  double _level = 0.4;
  int _view = 0;

  @override
  Widget build(BuildContext context) => _Centered(
    children: [
      GlassSwitch(value: _on, onChanged: (on) => setState(() => _on = on)),
      GlassSlider(
        value: _level,
        onChanged: (level) => setState(() => _level = level),
      ),
      GlassSegmentedControl<int>(
        segments: const [
          GlassSegment(value: 0, label: Text('Day')),
          GlassSegment(value: 1, label: Text('Week')),
          GlassSegment(value: 2, label: Text('Month')),
        ],
        groupValue: _view,
        onChanged: (view) => setState(() => _view = view),
      ),
    ],
  );
}

/// A page with a toolbar at its foot: a button, a status between spacers and
/// a button.
@GlassPreview('Toolbar')
Widget toolbarPreview() => GlassPageScaffold(
  navigationBar: const GlassNavigationBar(title: Text('Journal')),
  toolbar: GlassToolbar(
    items: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.camera),
        semanticLabel: 'Add a photo',
        onPressed: () {},
      ),
      const GlassBarSpacer.flexible(),
      GlassBarItem(
        icon: const Icon(CupertinoIcons.square_pencil),
        semanticLabel: 'Write',
        onPressed: () {},
      ),
    ],
  ),
  child: const SizedBox.expand(),
);
