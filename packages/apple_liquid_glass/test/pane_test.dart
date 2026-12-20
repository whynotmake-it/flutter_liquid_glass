import 'dart:async';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/pane.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _within = Size(1000, 700);

const _window = MediaQueryData(
  size: _within,
  padding: EdgeInsets.fromLTRB(30, 24, 40, 20),
  viewPadding: EdgeInsets.fromLTRB(30, 24, 40, 20),
  viewInsets: EdgeInsets.only(right: 10),
);

const _buttons = GlassWindowControls(left: 70, right: 50, lineCenter: 46);

const _column = GlassBarColumn(
  side: GlassBarColumnSide.right,
  reservedWidth: 84,
);

Widget _probe(String name) => SizedBox.expand(key: ValueKey(name));

BuildContext _at(WidgetTester tester, String name) =>
    tester.element(find.byKey(ValueKey(name)));

Widget _box(
  Widget child, {
  MediaQueryData media = _window,
  TextDirection direction = TextDirection.ltr,
  GlassBarColumn column = _column,
}) => MediaQuery(
  data: media,
  child: Directionality(
    textDirection: direction,
    child: GlassEnvironmentOverride(
      formFactor: GlassFormFactor.tablet,
      horizontalSizeClass: GlassSizeClass.regular,
      windowControls: _buttons,
      barColumn: column,
      occlusions: const [Rect.fromLTWH(900, 0, 100, 40)],
      child: Stack(children: [child]),
    ),
  ),
);

void main() {
  testWidgets('a frame pane reaching the left, top and bottom keeps their '
      'padding and the left window buttons, and nothing of the right side', (
    tester,
  ) async {
    await tester.pumpWidget(
      _box(
        Row(
          children: [
            SizedBox(
              width: 400,
              child: GlassPane.frame(
                const Rect.fromLTWH(0, 0, 400, 700),
                within: _within,
                child: _probe('primary'),
              ),
            ),
            Expanded(
              child: GlassPane.frame(
                const Rect.fromLTWH(400, 0, 600, 700),
                within: _within,
                child: _probe('secondary'),
              ),
            ),
          ],
        ),
      ),
    );

    final primary = _at(tester, 'primary');
    final media = MediaQuery.of(primary);
    expect(media.size, const Size(400, 700));
    expect(media.padding, const EdgeInsets.fromLTRB(30, 24, 0, 20));
    expect(media.viewPadding, const EdgeInsets.fromLTRB(30, 24, 0, 20));
    expect(media.viewInsets, EdgeInsets.zero);
    final environment = GlassEnvironment.of(primary);
    expect(
      environment.windowControls,
      const GlassWindowControls(left: 70, lineCenter: 46),
    );
    expect(environment.barColumn, GlassBarColumn.none);
    expect(environment.occlusions, const [Rect.fromLTWH(900, 0, 100, 40)]);
    final pane = tester.widget<GlassPane>(find.byType(GlassPane).first);
    expect(
      (pane.left, pane.top, pane.right, pane.bottom),
      (true, true, false, true),
    );

    final secondary = _at(tester, 'secondary');
    final beside = MediaQuery.of(secondary);
    expect(beside.size, const Size(600, 700));
    expect(beside.padding, const EdgeInsets.fromLTRB(0, 24, 40, 20));
    expect(beside.viewInsets, const EdgeInsets.only(right: 10));
    final rest = GlassEnvironment.of(secondary);
    expect(
      rest.windowControls,
      const GlassWindowControls(right: 50, lineCenter: 46),
    );
    expect(
      rest.barColumn,
      const GlassBarColumn(side: GlassBarColumnSide.right, reservedWidth: 84),
    );
    expect(rest.occlusions, const [Rect.fromLTWH(500, 0, 100, 40)]);
  });

  testWidgets('a pane given its sides takes covered alone where it does not '
      'reach, and no window buttons below the top', (tester) async {
    await tester.pumpWidget(
      _box(
        GlassPane(
          top: false,
          right: false,
          bottom: false,
          covered: const EdgeInsets.only(top: 8, left: 12),
          child: _probe('pane'),
        ),
      ),
    );

    final pane = _at(tester, 'pane');
    final media = MediaQuery.of(pane);
    expect(media.size, _within);
    expect(media.padding, const EdgeInsets.fromLTRB(30, 8, 0, 0));
    expect(media.viewInsets, EdgeInsets.zero);
    expect(GlassEnvironment.of(pane).windowControls, GlassWindowControls.none);
    expect(GlassEnvironment.of(pane).barColumn, GlassBarColumn.none);
  });

  testWidgets('a pane that does not reach the bottom gives its child no '
      'keyboard, one that does keeps it', (tester) async {
    addTearDown(tester.view.reset);
    final keyboard = GlassTestKeyboard();
    await tester.pumpWidget(
      MediaQuery.fromView(
        view: tester.view,
        child: GlassTestScope(
          keyboardReader: keyboard,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                Expanded(
                  child: GlassPane(bottom: false, child: _probe('top')),
                ),
                Expanded(
                  child: GlassPane(top: false, child: _probe('bottom')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.raiseGlassKeyboard(keyboard, height: 336);

    final above = _at(tester, 'top');
    expect(GlassKeyboard.heightOf(above), 0);
    expect(GlassKeyboard.of(above).restHeight, 0);
    final over = _at(tester, 'bottom');
    expect(GlassKeyboard.heightOf(over), 336);
    expect(GlassKeyboard.of(over).restHeight, 336);
  });

  group('covered sides start the bar rows past them', () {
    for (final direction in TextDirection.values) {
      testWidgets(direction.name, (tester) async {
        const media = MediaQueryData(size: _within);
        await tester.pumpWidget(
          _box(
            media: media,
            column: GlassBarColumn.none,
            direction: direction,
            GlassPane(
              covered: const EdgeInsetsDirectional.only(start: 100),
              child: _probe('pane'),
            ),
          ),
        );

        final pane = _at(tester, 'pane');
        final ltr = direction == TextDirection.ltr;
        expect(
          BarRoom.sidesOf(pane, inset: 10),
          ltr ? (left: 110.0, right: 10.0) : (left: 10.0, right: 110.0),
        );
        expect(
          MediaQuery.paddingOf(pane),
          ltr
              ? const EdgeInsets.only(left: 100)
              : const EdgeInsets.only(right: 100),
        );
      });
    }

    testWidgets('a pane keeps what covers a side it reaches, and drops it '
        'where it does not', (tester) async {
      const media = MediaQueryData(
        size: _within,
        padding: EdgeInsets.only(left: 280),
      );
      await tester.pumpWidget(
        _box(
          media: media,
          column: GlassBarColumn.none,
          GlassBarInset(
            leading: 280,
            child: Row(
              children: [
                SizedBox(width: 500, child: GlassPane(child: _probe('whole'))),
                Expanded(
                  child: GlassPane.frame(
                    const Rect.fromLTWH(500, 0, 500, 700),
                    within: _within,
                    child: _probe('beside'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        BarRoom.sidesOf(_at(tester, 'whole'), inset: 10),
        (left: 290.0, right: 10.0),
      );
      expect(
        BarRoom.sidesOf(_at(tester, 'beside'), inset: 10),
        (left: 10.0, right: 10.0),
      );
    });
  });

  testWidgets("a compact pane's bars in a regular window keep the tablet's "
      'navigation bar', (tester) async {
    await tester.pumpWidget(
      _box(
        GlassPane.frame(
          const Rect.fromLTWH(0, 0, 320, 700),
          within: _within,
          child: GlassEnvironmentOverride(
            horizontalSizeClass: GlassSizeClass.compact,
            child: _probe('pane'),
          ),
        ),
      ),
    );

    final pane = _at(tester, 'pane');
    expect(GlassEnvironment.of(pane).isRegularWidth, isFalse);
    expect(BarRoom.navigationSizeOf(pane), NavigationBarSize.tablet);
  });

  testWidgets("a pane below the top padding keeps its row where its own "
      'window puts it', (tester) async {
    GlassTestWindows.iPadWindowShortRegular.apply(tester);
    await tester.pumpWidget(
      MediaQuery.fromView(
        view: tester.view,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              _probe('window'),
              GlassPane.frame(
                const Rect.fromLTWH(0, 200, 915, 286),
                within: const Size(915, 486),
                child: _probe('pane'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(BarRoom.rowTopOf(_at(tester, 'window')), 24);
    expect(BarRoom.rowTopOf(_at(tester, 'pane')), 0);
  });

  testWidgets("a pane inside a sheet keeps the sheet's row top", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: Builder(
          builder: (context) => GestureDetector(
            onTap: () => unawaited(
              showGlassSheet<void>(
                context: context,
                builder: (context) => GlassPane(child: _probe('pane')),
              ),
            ),
            child: const Text('present'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('present'));
    await tester.settleMotion();

    final pane = _at(tester, 'pane');
    expect(MediaQuery.paddingOf(pane).top, lessThan(16));
    expect(BarRoom.rowTopOf(pane), NavigationBarWindow.sheetRowTop);
  });

  testWidgets(
    'a pane at one side of an iPhone in landscape reads no bar column',
    (tester) async {
      GlassTestWindows.iPhoneLandscape.apply(tester);
      await tester.pumpWidget(
        MediaQuery.fromView(
          view: tester.view,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                _probe('window'),
                GlassPane(right: false, child: _probe('pane')),
              ],
            ),
          ),
        ),
      );

      expect(
        GlassEnvironment.of(_at(tester, 'window')).barColumn,
        GlassBarColumn.none,
      );
      final pane = _at(tester, 'pane');
      expect(
        MediaQuery.viewPaddingOf(pane),
        const EdgeInsets.only(left: 62, bottom: 21),
      );
      expect(GlassEnvironment.of(pane).barColumn, GlassBarColumn.none);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('a frame pane reads the display features it overlaps in its '
      'own coordinates, and the band form leaves out the band', (
    tester,
  ) async {
    const hinge = Rect.fromLTWH(495, 0, 10, 700);
    const media = MediaQueryData(
      size: _within,
      displayFeatures: [
        DisplayFeature(
          bounds: hinge,
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.postureFlat,
        ),
        DisplayFeature(
          bounds: Rect.fromLTWH(800, 0, 50, 30),
          type: DisplayFeatureType.cutout,
          state: DisplayFeatureState.unknown,
        ),
      ],
    );
    await tester.pumpWidget(
      _box(
        media: media,
        Row(
          children: [
            Expanded(
              child: GlassPane.frame(
                const Rect.fromLTWH(400, 0, 600, 700),
                within: _within,
                child: _probe('pane'),
              ),
            ),
            Expanded(
              child: GlassBandPane(
                frame: const Rect.fromLTWH(400, 0, 600, 700),
                within: _within,
                band: hinge,
                child: _probe('band'),
              ),
            ),
            Expanded(
              child: GlassPane.frame(
                const Rect.fromLTWH(505, 0, 495, 700),
                within: _within,
                child: _probe('past'),
              ),
            ),
          ],
        ),
      ),
    );

    List<Rect> features(String name) => [
      for (final feature in MediaQuery.displayFeaturesOf(_at(tester, name)))
        feature.bounds,
    ];
    expect(features('pane'), const [
      Rect.fromLTWH(95, 0, 10, 700),
      Rect.fromLTWH(400, 0, 50, 30),
    ]);
    expect(features('band'), const [Rect.fromLTWH(400, 0, 50, 30)]);
    expect(features('past'), const [Rect.fromLTWH(295, 0, 50, 30)]);
  });
}
