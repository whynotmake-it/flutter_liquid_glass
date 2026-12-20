// Records the README's pictures, each cell of one played by a script of
// touches. render.dart runs it through recorder.dart and encodes the frames;
// run that instead of this file.

import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/greenhouse/greenhouse_page.dart';
import 'package:apple_liquid_glass_example/greenhouse/pour_button.dart';
import 'package:apple_liquid_glass_example/home.dart';
import 'package:apple_liquid_glass_example/looks/drop_stepper.dart';
import 'package:apple_liquid_glass_example/looks/hold_button.dart';
import 'package:apple_liquid_glass_example/looks/lamp_switch.dart';
import 'package:apple_liquid_glass_example/looks/mode_selector.dart';
import 'package:apple_liquid_glass_example/looks/pulled_drop.dart';
import 'package:apple_liquid_glass_example/looks/sky_wheel.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';

import 'boards.dart';
import 'levels.dart';
import 'recorder.dart';
import 'screens.dart';

const _font = 'ReadmeSans';
const _phone = Size(390, 800);
const _pad = 20.0;
const _gap = 20.0;

Target _icon(IconData icon) =>
    (cell) => firstIn(cell, find.byIcon(icon));

Finder _label(Finder cell, String label) => firstIn(
  cell,
  find.byWidgetPredicate(
    (widget) => widget is GlassButton && widget.semanticLabel == label,
  ),
);

Finder _grabber(Finder cell) => firstIn(
  cell,
  find.byWidgetPredicate(
    (widget) =>
        widget is InputRegion && widget.semantics?.label == 'Sheet grabber',
  ),
);

void main() {
  setUpAll(() async {
    debugLiquidGlassReadsCopies = true;
    await loadReadmeFont(_font, 'Inter.ttf');
    final icons = await rootBundle.load(
      'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    );
    await ui.loadFontFromList(
      Uint8List.sublistView(icons),
      fontFamily: 'packages/cupertino_icons/CupertinoIcons',
    );
  });

  recordScene(
    name: 'greenhouse',
    canvas: const _Canvas(child: _Phones()),
    width: _phone.width * 2 + _gap,
    seconds: 9.4,
    ratio: 1.25,
    before: _turnOneToNight,
    scripts: [
      [
        const Drag(0.4, 1.5, type<PourButton>),
        Tap(2.5, _icon(CupertinoIcons.sun_max_fill)),
        Drag(
          3.3,
          4.2,
          type<GlassSlider>,
          at: (rect) => rect.centerLeft + Offset(rect.width * 0.66, 0),
          by: const Offset(-80, 0),
        ),
        const Tap(4.8, type<GlassSwitch>),
        Tap(5.9, _icon(CupertinoIcons.thermometer)),
        for (final start in [6.7, 7.0, 7.3, 7.6])
          Tap(
            start,
            type<GlassStepper>,
            at: (rect) => rect.centerRight - Offset(rect.width / 4, 0),
          ),
        Tap(8.5, text('Heat')),
      ],
      [
        Tap(0.6, _icon(CupertinoIcons.wind)),
        const Drag(
          1.3,
          2.2,
          type<ModeSelector>,
          by: Offset(84, 0),
        ),
        Tap(2.9, (cell) => _label(cell, 'More')),
        Tap(3.9, text('Move to')),
        Tap(4.9, text('Balcony')),
        Tap(6.1, (cell) => _label(cell, 'Care log')),
        const Drag(
          8,
          8.35,
          _grabber,
          by: Offset(0, 420),
          lift: 0.05,
          curve: Curves.easeIn,
        ),
      ],
    ],
  );

  recordScene(
    name: 'levels',
    canvas: const _Canvas(child: _Levels()),
    width: LevelColumn.size.width * Level.values.length + _pad * 2,
    seconds: 7.2,
    ratio: 1.25,
    before: _loadPhotos,
    scripts: List.filled(Level.values.length, [
      Drag(
        0.4,
        1.7,
        _control(Control.slider),
        at: (rect) => rect.centerLeft + Offset(rect.width * 0.36, 0),
        by: const Offset(84, 0),
      ),
      Tap(2.3, _control(Control.switcher)),
      Drag(
        3.4,
        4.5,
        _control(Control.segmented),
        at: (rect) => rect.centerLeft + Offset(rect.width / 4, 0),
        by: const Offset(88, 0),
      ),
      Drag(
        5.1,
        6.3,
        _control(Control.button),
        by: const Offset(10, 4),
      ),
    ]),
  );

  recordScene(
    name: 'controls',
    canvas: const _Canvas(child: ControlsBoard()),
    width: boardWidth,
    seconds: 6,
    ratio: 1.25,
    before: _loadPhotos,
    scripts: [
      [
        Tap(0.5, text('20')),
        Tap(
          1.6,
          (cell) => find
              .descendant(
                of: cell,
                matching: find.byType(GlassDatePickerArrowChevron),
              )
              .last,
        ),
        Tap(
          3.4,
          (cell) => firstIn(cell, find.byType(GlassDatePickerArrowChevron)),
        ),
        Tap(4.8, text('13')),
      ],
      [
        Drag(0.8, 1.8, text('Water'), by: const Offset(16, 6)),
        Drag(3.6, 4.6, text('Later'), by: const Offset(-16, 5)),
      ],
      [
        Drag(
          0.3,
          1.5,
          type<GlassSwitch>,
          at: (rect) => rect.centerLeft + Offset(rect.height / 2, 0),
          by: const Offset(34, 0),
          lift: 0.3,
        ),
        const Tap(4.2, type<GlassSwitch>),
      ],
      [
        Drag(
          1,
          2.4,
          type<GlassSlider>,
          at: (rect) => rect.centerLeft + Offset(rect.width * 0.3, 0),
          by: const Offset(100, 0),
        ),
        Drag(
          3.8,
          5,
          type<GlassSlider>,
          at: (rect) => rect.centerLeft + Offset(rect.width * 0.74, 0),
          by: const Offset(-100, 0),
        ),
      ],
      [
        Drag(
          1.9,
          3.3,
          type<GlassSegmentedControl<int>>,
          at: (rect) => rect.centerLeft + Offset(rect.width / 6, 0),
          to: text('Sun'),
          lift: 0.3,
        ),
        Tap(4.9, text('Shade')),
      ],
      [
        for (final (index, start) in [1.2, 1.4, 1.55, 1.75].indexed)
          Do(start, (_, _) => query.text = 'Fern'.substring(0, index + 1)),
        Do(4.4, (_, _) => query.text = ''),
      ],
      [
        for (final start in [0.6, 1.0, 1.4, 1.8])
          Tap(
            start,
            type<GlassStepper>,
            at: (rect) => rect.centerRight - Offset(rect.width / 4, 0),
          ),
        for (final start in [3.6, 4.0, 4.4, 4.8])
          Tap(
            start,
            type<GlassStepper>,
            at: (rect) => rect.centerLeft + Offset(rect.width / 4, 0),
          ),
      ],
      [
        for (final (start, value) in [(0.8, 0.5), (2.2, 0.8), (3.4, 1.0)])
          Do(start, (tester, cue) => _set(tester, cue, value)),
        Do(4.8, (tester, cue) => _set(tester, cue, 0.2)),
      ],
    ],
  );

  recordScene(
    name: 'looks',
    canvas: const _Canvas(child: LooksBoard()),
    width: boardWidth,
    seconds: 6.6,
    ratio: 1.25,
    before: _loadPhotos,
    scripts: [
      const [
        Drag(0.4, 1.4, type<SkyWheel>, by: Offset(0, -150)),
        Drag(3.4, 4.4, type<SkyWheel>, by: Offset(0, 150)),
      ],
      const [Drag(2, 3.4, type<HoldButton>)],
      [
        Tap(0.6, text('Water the fern')),
        Tap(1.8, _icon(CupertinoIcons.plus)),
        Tap(2.2, _icon(CupertinoIcons.plus)),
        Tap(3.2, _icon(CupertinoIcons.drop_fill)),
        Tap(5.2, text('Watering, 7 min')),
      ],
      const [
        Tap(0.9, type<LampSwitch>),
        Tap(4.4, type<LampSwitch>),
      ],
      [
        const Drag(1.2, 2.4, type<DropStepper>, at: _plus),
        Drag(
          4.2,
          5.4,
          type<DropStepper>,
          at: (rect) => rect.centerLeft + Offset(rect.width / 6, 0),
        ),
      ],
      [
        for (final (start, value) in [(0.4, 0.45), (1.8, 0.75), (3.0, 0.95)])
          Do(start, (tester, cue) => _set(tester, cue, value)),
        Do(4.8, (tester, cue) => _set(tester, cue, 0.15)),
      ],
      [
        Drag(0.8, 2.2, text('Day'), to: text('Night'), lift: 0.3),
        Tap(4.8, text('Day')),
      ],
      [
        Drag(
          1.6,
          3.8,
          (cell) => _tab(cell, 'Spring'),
          to: (cell) => _tab(cell, 'Winter'),
          lift: 0.3,
        ),
        Tap(5.1, (cell) => _tab(cell, 'Spring')),
      ],
      [
        Drag(
          0.6,
          2.4,
          type<PulledDrop>,
          at: (rect) => rect.topLeft + const Offset(178, 106),
          by: const Offset(62, 22),
        ),
        Drag(
          3.6,
          4.8,
          type<PulledDrop>,
          at: (rect) => rect.topLeft + const Offset(178, 106),
          by: const Offset(70, -50),
        ),
      ],
    ],
  );

  recordScene(
    name: 'screens',
    canvas: const _Canvas(child: _Screens()),
    width: _screen.width * 3 + _gap * 2,
    seconds: 7,
    ratio: 1,
    before: _loadPhotos,
    scripts: [
      [
        Drag(
          0.4,
          1.2,
          text('Bloom'),
          by: const Offset(0, -240),
          lift: 0.05,
        ),
        Drag(
          2,
          2.8,
          text('Dunes'),
          by: const Offset(0, 280),
          lift: 0.05,
        ),
        Drag(
          3.4,
          4.8,
          (cell) => _tab(cell, 'Places'),
          to: (cell) => _tab(cell, 'Saved'),
          lift: 0.3,
        ),
        Tap(5.8, (cell) => _tab(cell, 'Places')),
      ],
      [
        Tap(0.5, _icon(CupertinoIcons.ellipsis)),
        Tap(1.6, text('Sort by')),
        Tap(2.8, text('Name')),
        Tap(3.7, _icon(CupertinoIcons.ellipsis)),
        Tap(4.6, text('Delete')),
        Tap(6, text('Keep')),
      ],
      [
        Tap(0.9, text('Plan a trip')),
        const Drag(2.2, 2.9, _grabber, by: Offset(0, -260), lift: 0.05),
        const Drag(
          4.5,
          4.9,
          _grabber,
          by: Offset(0, 520),
          lift: 0.05,
          curve: Curves.easeIn,
        ),
      ],
    ],
  );

  recordScene(
    name: 'window',
    canvas: const _Canvas(child: ResizedWindow(child: _Gallery())),
    width: ResizedWindow.desk.width,
    seconds: 7.4,
    ratio: 1.05,
    before: _loadPhotos,
    scripts: [
      [
        Do(0.6, (tester, _) => _resize(tester, 720)),
        Do(2.6, (tester, _) => _resize(tester, 940)),
        Do(5.6, (tester, _) => _resize(tester, ResizedWindow.phone)),
      ],
    ],
  );

  recordScene(
    name: 'renderers',
    canvas: const _Canvas(child: RenderersBoard()),
    width: boardWidth,
    seconds: 4.6,
    ratio: 1.25,
    before: _loadPhotos,
    scripts: List.filled(RenderersBoard.renderers.length, [
      Drag(
        0.4,
        1.7,
        type<GlassSlider>,
        at: (rect) => rect.centerLeft + Offset(rect.width * 0.36, 0),
        by: const Offset(84, 0),
      ),
      const Tap(2.1, type<GlassSwitch>),
      Drag(2.7, 3.5, text('Water now'), by: const Offset(12, 5)),
      const Tap(3.7, type<GlassSwitch>),
    ]),
  );
}

Target _control(Control control) =>
    (cell) => firstIn(cell, find.byKey(ValueKey(control)));

Future<void> _loadPhotos(WidgetTester tester) async {
  final context = tester.element(find.byKey(canvasKey));
  await tester.runAsync(
    () => Future.wait([
      for (final wallpaper in Wallpaper.values)
        precacheImage(wallpaper.image, context),
    ]),
  );
  await settle(tester, 2);
}

Offset _plus(Rect rect) => rect.centerRight - Offset(rect.width / 6, 0);

Finder _tab(Finder cell, String name) => firstIn(
  cell,
  find.descendant(of: find.byType(GlassTabBar), matching: find.text(name)),
);

void _set<T>(WidgetTester tester, Cue cue, T value) =>
    tester.state<HeldState<T>>(cue.within(find.byType(Held<T>))).set(value);

void _resize(WidgetTester tester, double width) =>
    tester.state<ResizedWindowState>(find.byType(ResizedWindow)).resize(width);

Future<void> _turnOneToNight(WidgetTester tester) async {
  await _loadPhotos(tester);
  final night = find.byKey(cellKey(1));
  for (final target in [
    _icon(CupertinoIcons.sun_max_fill)(night),
    type<GlassSwitch>(night),
    text('Light')(night),
  ]) {
    await tester.tap(target);
    await settle(tester, 90);
  }
}

class const _Canvas({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFFFFFFFF),
    debugShowCheckedModeBanner: false,
    builder: (context, _) => GlassScope(
      renderer: const LiquidGlassRenderer(),
      theme: const GlassThemeData(fontFamily: _font),
      traits: const GlassTraitsOverrideData(brightness: Brightness.light),
      child: Align(
        alignment: Alignment.topLeft,
        child: KeyedSubtree(key: canvasKey, child: child),
      ),
    ),
  );
}

class const _Phones() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: _gap,
    children: [
      for (final i in const [0, 1])
        _Phone(key: cellKey(i), size: _phone, home: const GreenhousePage()),
    ],
  );
}

const _screen = Size(360, 640);

class const _Screens() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: _gap,
    children: [
      for (final (index, (brightness, page)) in const [
        (Brightness.light, TabScreen()),
        (Brightness.dark, MenuScreen()),
        (Brightness.light, SheetScreen()),
      ].indexed)
        GlassTraitsOverride(
          data: GlassTraitsOverrideData(brightness: brightness),
          child: _Phone(key: cellKey(index), size: _screen, home: page),
        ),
    ],
  );
}

class const _Gallery() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: cellKey(0),
    child: const _Pages(
      settings: GallerySettings(tabLayout: GalleryTabLayout.desktop),
      home: GalleryHome(),
    ),
  );
}

class const _Levels() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: LevelGround(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _pad, vertical: 24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, level) in Level.values.indexed)
              LevelColumn(level, key: cellKey(index)),
          ],
        ),
      ),
    ),
  );
}

class const _Phone({
  required final Size size,
  required final Widget home,
  super.key,
}) extends StatelessWidget {
  static const _corners = BorderRadius.all(Radius.circular(44));
  static const _insets = EdgeInsets.only(top: 18, bottom: 14);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const ShapeDecoration(
        shape: RoundedSuperellipseBorder(
          borderRadius: _corners,
          side: BorderSide(color: Color(0x40808080)),
        ),
      ),
      child: ClipRSuperellipse(
        borderRadius: _corners,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: size,
            padding: _insets,
            viewPadding: _insets,
          ),
          child: GlassEnvironmentOverride(
            formFactor: GlassFormFactor.phone,
            horizontalSizeClass: GlassSizeClass.compact,
            verticalSizeClass: GlassSizeClass.regular,
            child: _Pages(home: home),
          ),
        ),
      ),
    ),
  );
}

class const _Pages({
  required final Widget home,
  final GallerySettings settings = const GallerySettings(),
}) extends StatefulWidget {
  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState() extends State<_Pages> {
  late final _settings = ValueNotifier(widget.settings);

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GallerySettingsScope(
    notifier: _settings,
    child: GlassToaster(
      child: PresentationContext(
        child: Navigator(
          onGenerateRoute: (settings) => PageRouteBuilder<void>(
            settings: settings,
            pageBuilder: (context, _, _) => widget.home,
          ),
        ),
      ),
    ),
  );
}
