@Tags(['golden'])
library;

import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

const _phone = Size(320, 568);
const _phoneSafeArea = EdgeInsets.only(top: 47, bottom: 34);
const _tablet = Size(680, 700);
const _tabletSafeArea = EdgeInsets.only(top: 24, bottom: 20);
const _tabletDisplay = Size(768, 1024);

const _pageKey = Key('page');
const _contentKey = Key('sheet content');

const _medium = GlassSheetDetent.medium;
const _large = GlassSheetDetent.large;

enum _Content({
  required final bool showsGrabber,
  required final bool showsBar,
}) {
  grabber(showsGrabber: true, showsBar: false),
  navigationBar(showsGrabber: false, showsBar: true),
  grabberAndNavigationBar(showsGrabber: true, showsBar: true),
}

/// A sheet over a page in a phone's window: shown at [detent] with
/// [content], and, when [pressed], a finger held on it for the capture.
GoldenCell _cell(
  WidgetTester tester,
  _Content content,
  GlassSheetDetent detent, {
  bool pressed = false,
  Brightness brightness = Brightness.light,
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) => GoldenCell(
  brightness: brightness,
  renderer: renderer,
  traits: traits,
  textDirection: textDirection,
  textScaler: textScaler,
  child: const _Window(safeArea: _phoneSafeArea),
  act: (tester) async {
    _show(
      tester,
      content,
      detents: const [_medium, _large],
      initialDetent: detent,
    );
    await tester.settleMotion();
    return pressed ? holdDown(tester, find.byKey(_contentKey)) : null;
  },
  verify: () {
    final sheet = find.byKey(_contentKey);
    expect(GlassSheet.of(tester.element(sheet)).detent, detent);
    expect(
      find.byType(GlassNavigationBar),
      content.showsBar ? findsOneWidget : findsNothing,
    );
    final rest = detent == _large ? _phone.width : _phone.width - 16;
    expect(
      tester.getRect(sheet).width,
      pressed ? greaterThan(rest + 1) : moreOrLessEquals(rest, epsilon: 0.5),
    );
  },
);

/// A form sheet over a page in a tablet's window regular in width.
GoldenCell _formCell(WidgetTester tester, Brightness brightness) => GoldenCell(
  brightness: brightness,
  child: const _Window(safeArea: _tabletSafeArea),
  act: (tester) async {
    _show(
      tester,
      _Content.navigationBar,
      detents: const [_large],
      sizing: GlassSheetSizing.form,
    );
    return null;
  },
  verify: () {
    final sheet = find.byKey(_contentKey);
    expect(GlassSheet.of(tester.element(sheet)).detent, _large);
    expect(find.byType(GlassNavigationBar), findsOneWidget);
    expect(tester.getRect(sheet).size, const Size(540, 620));
  },
);

void _show(
  WidgetTester tester,
  _Content content, {
  required List<GlassSheetDetent> detents,
  GlassSheetDetent? initialDetent,
  GlassSheetSizing sizing = GlassSheetSizing.page,
}) => unawaited(
  showGlassSheet<void>(
    context: tester.element(find.byKey(_pageKey)),
    detents: detents,
    initialDetent: initialDetent,
    sizing: sizing,
    showDragHandle: content.showsGrabber,
    builder: (context) => switch (content.showsBar) {
      false => const _Rows(key: _contentKey),
      true => GlassPageScaffold(
        key: _contentKey,
        navigationBar: GlassNavigationBar(
          title: const Text('Filters'),
          leading: [
            GlassBarItem(label: const Text('Cancel'), onPressed: () {}),
          ],
          trailing: [
            GlassBarItem.prominent(label: const Text('Done'), onPressed: () {}),
          ],
        ),
        child: const _Rows(),
      ),
    },
  ),
);

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    'the medium and large detents with a grabber and with a navigation '
    'bar, and a finger on the floating sheet, in light and dark, on liquid '
    'glass',
    (tester) async {
      const rows = [
        ('medium, grabber', _Content.grabber, _medium, false),
        ('medium, grabber, finger on it', _Content.grabber, _medium, true),
        ('medium, navigation bar', _Content.navigationBar, _medium, false),
        (
          'large, navigation bar and grabber',
          _Content.grabberAndNavigationBar,
          _large,
          false,
        ),
      ];
      const columns = [Brightness.light, Brightness.dark];
      await expectGoldenGrid(
        tester,
        'goldens/glass_sheet_states.png',
        cellSize: _phone,
        columns: [for (final brightness in columns) brightness.name],
        rows: {
          for (final (label, content, detent, pressed) in rows)
            label: [
              for (final brightness in columns)
                _cell(
                  tester,
                  content,
                  detent,
                  pressed: pressed,
                  brightness: brightness,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the floating sheet with a navigation bar under Increase Contrast, '
    'Reduce Transparency, right to left and AX3 text',
    (tester) async {
      const columns = [
        (
          'contrast light',
          Brightness.light,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'contrast dark',
          Brightness.dark,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency light',
          Brightness.light,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency dark',
          Brightness.dark,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'right to left',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.rtl,
          TextScaler.noScaling,
        ),
        (
          'AX3',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.ltr,
          goldenAX3,
        ),
      ];
      await expectGoldenGrid(
        tester,
        'goldens/glass_sheet_traits.png',
        cellSize: _phone,
        columns: [for (final (label, _, _, _, _) in columns) label],
        rows: {
          'medium, navigation bar': [
            for (final (_, brightness, traits, direction, scaler) in columns)
              _cell(
                tester,
                _Content.navigationBar,
                _medium,
                brightness: brightness,
                traits: traits,
                textDirection: direction,
                textScaler: scaler,
              ),
          ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the floating sheet at rest and under a finger on fake and flat glass',
    (tester) async {
      const columns = [
        (Brightness.light, false),
        (Brightness.light, true),
        (Brightness.dark, false),
        (Brightness.dark, true),
      ];
      const renderers = [
        ('fake', FakeGlassRenderer()),
        ('flat', FlatGlassRenderer()),
      ];
      await expectGoldenGrid(
        tester,
        'goldens/glass_sheet_renderers.png',
        cellSize: _phone,
        columns: [
          for (final (brightness, pressed) in columns)
            '${brightness.name} ${pressed ? 'finger on it' : 'rest'}',
        ],
        rows: {
          for (final (name, renderer) in renderers)
            '$name, medium, grabber': [
              for (final (brightness, pressed) in columns)
                _cell(
                  tester,
                  _Content.grabber,
                  _medium,
                  pressed: pressed,
                  brightness: brightness,
                  renderer: renderer,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "a form sheet in a tablet's window, in light and dark, on liquid glass",
    (tester) async {
      tester.view.display
        ..devicePixelRatio = 2
        ..size = _tabletDisplay * 2;
      addTearDown(tester.view.display.reset);
      await expectGoldenGrid(
        tester,
        'goldens/glass_sheet_form.png',
        cellSize: _tablet,
        columns: const ['light', 'dark'],
        rows: {
          'form sheet, navigation bar': [
            _formCell(tester, Brightness.light),
            _formCell(tester, Brightness.dark),
          ],
        },
      );
    },
    skip: skipGlassGoldens,
  );
}

/// A window of the cell's size with [safeArea], whose navigator holds the
/// page a sheet is shown over.
class const _Window({required final EdgeInsets safeArea})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(padding: safeArea, viewPadding: safeArea),
      child: Navigator(
        onGenerateRoute: (settings) => PageRouteBuilder<void>(
          settings: settings,
          pageBuilder: (_, _, _) => const _Page(key: _pageKey),
        ),
      ),
    ),
  );
}

/// The page behind the sheet: a large title.
class const _Page({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: MediaQuery.paddingOf(context) + const EdgeInsets.all(20),
    child: const Text(
      'Library',
      style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
    ),
  );
}

/// The sheet's rows.
class const _Rows({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    children: [
      for (final name in _names)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Text(name),
        ),
    ],
  );
}

const _names = [
  'Recents',
  'Favorites',
  'Shared',
  'Downloads',
  'Trash',
];
