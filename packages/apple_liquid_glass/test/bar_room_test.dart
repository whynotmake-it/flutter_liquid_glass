import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/sidebar_glyph.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bar_items.dart';

// The Duo's status cluster as UIKit reports it: in its column, and in the
// top row without the column.
const _coverColumnCluster = Rect.fromLTWH(382, 0, 84, 174);
const _innerColumnCluster = Rect.fromLTWH(867, 0, 84, 124);
const _coverClassicCluster = Rect.fromLTWH(266, 0, 200, 82);
const _innerClassicCluster = Rect.fromLTWH(807, 0, 144, 82);
const _rightColumn = GlassBarColumn(
  side: GlassBarColumnSide.right,
  reservedWidth: 84,
);

// An iPad window's buttons: 41 x 22 at x 21, on the first row's line.
GlassWindowControls _iPadButtons(GlassTestWindow pose) => GlassWindowControls(
  left: 62,
  lineCenter: pose.padding.top + GlassWindowControls.rowCenter,
);

typedef _Room = ({double top, BarSides row, BarSides toolbar});

Future<_Room> _roomOf(
  WidgetTester tester,
  GlassTestWindow pose, {
  GlassBarColumn? column,
  List<Rect>? occlusions,
  GlassWindowControls? controls,
  double covered = 0,
  TextDirection direction = TextDirection.ltr,
}) async {
  pose.apply(tester);
  late _Room room;
  await tester.pumpWidget(
    MediaQuery.fromView(
      view: tester.view,
      child: Directionality(
        textDirection: direction,
        child: GlassEnvironmentOverride(
          barColumn: column,
          occlusions: occlusions,
          windowControls: controls,
          child: GlassBarInset(
            leading: covered,
            child: Builder(
              builder: (context) {
                final top = BarRoom.rowTopOf(context);
                room = (
                  top: top,
                  row: BarRoom.sidesOf(
                    context,
                    inset: BarRoom.navigationInsetOf(context),
                    top: top,
                    height: GlassNavigationBar.heightOf(context),
                  ),
                  toolbar: BarRoom.sidesOf(
                    context,
                    inset: GlassToolbar.sideInsetOf(context),
                  ),
                );
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    ),
  );
  return room;
}

Widget _app(
  Widget home, {
  bool glassRoutes = false,
  GlassBarColumn? column,
  List<Rect>? occlusions,
  GlassWindowControls? controls,
}) => WidgetsApp(
  color: const Color(0xFFFFFFFF),
  pageRouteBuilder: <T>(settings, builder) => glassRoutes
      ? GlassPageRoute<T>(builder: builder, settings: settings)
      : PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
  builder: (context, child) => GlassTestScope(
    child: GlassEnvironmentOverride(
      barColumn: column,
      occlusions: occlusions,
      windowControls: controls,
      child: child!,
    ),
  ),
  home: home,
);

final _presses = <String>[];

GlassBarItem _icon(String name) =>
    barIcon(name, onPressed: () => _presses.add(name));

Widget _page({String? title = 'Page', Widget? body, String name = ''}) =>
    GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: title == null ? null : Text(title),
        leading: [_icon('${name}lead')],
        trailing: [_icon('${name}trail')],
      ),
      child: body ?? const SizedBox.expand(),
    );

// How far an icon's center stands from its capsule's outer edge: the
// capsule of one icon item, measured where the row starts at the side
// inset.
Future<double> _iconOffset(WidgetTester tester) async {
  GlassTestWindows.iPhone.apply(tester);
  await tester.pumpWidget(_app(_page()));
  await tester.settleMotion();
  return tester.getCenter(find.byKey(const Key('lead'))).dx -
      BarRoom.navigationInsetOf(tester.element(find.byKey(const Key('lead'))));
}

void main() {
  setUp(_presses.clear);

  testWidgets('a navigation bar on a phone stands 20 points in from a box '
      'wider than 402 without a safe area at both sides, 16 otherwise; '
      "an iPad's 10 in a window regular across, 16 in a compact one", (
    tester,
  ) async {
    Future<double> insetIn(
      Size size,
      EdgeInsets padding, {
      GlassFormFactor formFactor = GlassFormFactor.phone,
    }) async {
      late double inset;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: size, padding: padding),
          child: GlassEnvironmentOverride(
            formFactor: formFactor,
            child: Builder(
              builder: (context) {
                inset = BarRoom.navigationInsetOf(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      return inset;
    }

    const portrait = EdgeInsets.only(top: 62, bottom: 34);
    expect(await insetIn(const Size(402, 874), portrait), 16);
    expect(await insetIn(const Size(420, 912), portrait), 20);
    expect(await insetIn(const Size(440, 956), portrait), 20);
    expect(
      await insetIn(
        const Size(956, 440),
        const EdgeInsets.only(left: 62, right: 62),
      ),
      16,
    );
    expect(
      await insetIn(
        const Size(834, 1210),
        const EdgeInsets.only(top: 32, bottom: 20),
        formFactor: GlassFormFactor.tablet,
      ),
      10,
      reason:
          'iOS 27.2 simulator, iPad Pro 11 inch: the back button at 10, '
          'the trailing capsule ending at 824',
    );
    expect(
      await insetIn(
        const Size(1194, 834),
        EdgeInsets.zero,
        formFactor: GlassFormFactor.desktop,
      ),
      10,
    );
    expect(
      await insetIn(
        const Size(500, 700),
        const EdgeInsets.only(top: 24, bottom: 20),
        formFactor: GlassFormFactor.tablet,
      ),
      16,
    );
  });

  group('the room of a row of bars', () {
    testWidgets('a phone in portrait and the bare test window: the row under '
        'the top padding, the side insets, 20 in the window wider than a '
        'phone', (tester) async {
      final portrait = await _roomOf(tester, GlassTestWindows.iPhone);
      expect(portrait.top, 62);
      expect(portrait.row, (left: 16.0, right: 16.0));
      expect(portrait.toolbar, (left: 28.0, right: 28.0));
      final bare = await _roomOf(
        tester,
        const GlassTestWindow('test window', size: Size(800, 600)),
      );
      expect(bare.top, 0);
      expect(bare.row, (left: 20.0, right: 20.0));
    });

    testWidgets('an iPhone in landscape: the row at 24 and the items 38 in, '
        '24 into the 62 point safe area, toolbar too', (tester) async {
      final room = await _roomOf(tester, GlassTestWindows.iPhoneLandscape);
      expect(room.top, 24);
      expect(room.row, (left: 38.0, right: 38.0));
      expect(room.toolbar, (left: 38.0, right: 38.0));
    });

    testWidgets("the Duo's column: the row at 24, ending 4 before the column, "
        'on either display', (tester) async {
      final cover = await _roomOf(
        tester,
        GlassTestWindows.duoCover,
        column: _rightColumn,
        occlusions: const [_coverColumnCluster],
      );
      expect(cover.top, 24);
      expect(466 - cover.row.right, 378);
      expect(cover.row.left, 20, reason: 'the title leads at x 20');
      expect(466 - cover.toolbar.right, 378);
      final inner = await _roomOf(
        tester,
        GlassTestWindows.duoInner,
        column: _rightColumn,
        occlusions: const [_innerColumnCluster],
      );
      expect(951 - inner.row.right, 863);
      final unreported = await _roomOf(
        tester,
        GlassTestWindows.duoCover,
        column: _rightColumn,
      );
      expect(unreported.top, 24);
      expect(466 - unreported.row.right, 378);
    });

    testWidgets("the Duo without its column: the row shares the status row "
        'and ends 4 before the status cluster; the toolbar does not meet '
        'it', (tester) async {
      final cover = await _roomOf(
        tester,
        GlassTestWindows.duoCoverClassic,
        occlusions: const [_coverClassicCluster],
      );
      expect(cover.top, 24);
      expect(466 - cover.row.right, 262);
      expect(cover.toolbar, (left: 28.0, right: 28.0));
      final inner = await _roomOf(
        tester,
        GlassTestWindows.duoInnerClassic,
        occlusions: const [_innerClassicCluster],
      );
      expect(inner.top, 24);
      expect(951 - inner.row.right, 803);
      final unreported = await _roomOf(
        tester,
        GlassTestWindows.duoCoverClassic,
      );
      expect(unreported.top, 82);
    });

    testWidgets("an iPhone's camera island under a full status band is no "
        "Duo's cluster: iOS 27.3 reports both", (tester) async {
      final room = await _roomOf(
        tester,
        GlassTestWindows.iPhone,
        occlusions: const [
          Rect.fromLTWH(0, 0, 402, 62),
          Rect.fromLTWH(127, 0, 148, 62),
        ],
      );
      expect(room.top, 62);
      expect(room.row, (left: 16.0, right: 16.0));
    });

    testWidgets("an iPad window's buttons push the first row's leading items "
        "16 past them, and no row below their line", (tester) async {
      const pose = GlassTestWindows.iPadWindowCompactWidest;
      final room = await _roomOf(tester, pose, controls: _iPadButtons(pose));
      expect(room.top, 24);
      expect(room.row, (left: 78.0, right: 16.0));
      expect(room.toolbar, (left: 28.0, right: 28.0));
      final below = await _roomOf(
        tester,
        pose,
        controls: GlassWindowControls(
          left: 62,
          lineCenter: pose.padding.top - 30,
        ),
      );
      expect(below.row, (left: 16.0, right: 16.0));
      final trailing = await _roomOf(
        tester,
        pose,
        controls: const GlassWindowControls(right: 138),
      );
      expect(trailing.row, (left: 16.0, right: 154.0));
    });

    testWidgets('a sidebar over the box moves the leading side, whichever '
        'it is, its items 10 past it on an iPad', (tester) async {
      final ltr = await _roomOf(
        tester,
        GlassTestWindows.iPadFull,
        covered: 280,
      );
      expect(
        ltr.row,
        (left: 290.0, right: 10.0),
        reason:
            "iOS 27.2 simulator, iPad Pro 11 inch: a split's sidebar button "
            'at 290 beside a 280 point tab sidebar',
      );
      final rtl = await _roomOf(
        tester,
        GlassTestWindows.iPadFull,
        covered: 280,
        direction: TextDirection.rtl,
      );
      expect(rtl.row, (left: 10.0, right: 290.0));
    });
  });

  group('bars in the room', () {
    for (final glassRoutes in [false, true]) {
      final routes = glassRoutes ? 'shared bars' : 'bars of their own';
      testWidgets("$routes: an iPad's bar keeps an iPhone's 54 point row and "
          '44 point capsules, 10 in from the window sides', (tester) async {
        GlassTestWindows.iPadPro11.apply(tester);
        double? contentTop;
        await tester.pumpWidget(
          _app(
            _page(
              body: Builder(
                builder: (context) {
                  contentTop = MediaQuery.paddingOf(context).top;
                  return const SizedBox.expand();
                },
              ),
            ),
            glassRoutes: glassRoutes,
          ),
        );
        await tester.settleMotion();
        final lead = tester.getCenter(find.byKey(const Key('lead')));
        final trail = tester.getCenter(find.byKey(const Key('trail')));
        // iOS 27.2 simulator, iPad Pro 11 inch: a lone icon's capsule
        // [780, 32, 44, 44], the back button's glass at 10, the title's
        // center at 54, the bar's background 86 tall.
        expect(trail.dx, moreOrLessEquals(780 + 22));
        expect(lead.dx, moreOrLessEquals(10 + 22));
        expect(lead.dy, moreOrLessEquals(32 + 22));
        expect(tester.getCenter(find.text('Page')), const Offset(417, 54));
        expect(contentTop, 86);
      });

      for (final (pose, cluster) in [
        (GlassTestWindows.duoCover, _coverColumnCluster),
        (GlassTestWindows.duoInner, _innerColumnCluster),
      ]) {
        testWidgets("$routes: iPhone Duo's bar is 58 tall, its capsules 48 "
            'and 20 in from the sides, on the $pose', (tester) async {
          pose.apply(tester);
          double? contentTop;
          await tester.pumpWidget(
            _app(
              _page(
                body: Builder(
                  builder: (context) {
                    contentTop = MediaQuery.paddingOf(context).top;
                    return const SizedBox.expand();
                  },
                ),
              ),
              glassRoutes: glassRoutes,
              column: _rightColumn,
              occlusions: [cluster],
            ),
          );
          await tester.settleMotion();
          final lead = tester.getCenter(find.byKey(const Key('lead')));
          final trail = tester.getCenter(find.byKey(const Key('trail')));
          // Fold passport: the row [0, 24, w, 58], a lone item's glass
          // [20, 24, 48, 48] with its 40 point button at 24, 28, the
          // content 82 below the window's top.
          expect(lead, const Offset(20 + 24, 24 + 24));
          expect(
            trail.dx,
            moreOrLessEquals(
              pose.size.width - 84 - BarRoom.coverGap - 24,
            ),
          );
          expect(trail.dy, moreOrLessEquals(24 + 24));
          expect(contentTop, 82);
          expect(tester.getCenter(find.text('Page')).dy, 24 + 24);
        });
      }

      testWidgets('$routes: an iPhone in landscape puts the row at 24 and '
          'its items 38 in, the title on the center', (tester) async {
        final offset = await _iconOffset(tester);
        GlassTestWindows.iPhoneLandscape.apply(tester);
        await tester.pumpWidget(_app(_page(), glassRoutes: glassRoutes));
        await tester.settleMotion();
        final lead = tester.getCenter(find.byKey(const Key('lead')));
        final trail = tester.getCenter(find.byKey(const Key('trail')));
        expect(lead.dx, moreOrLessEquals(38 + offset));
        expect(trail.dx, moreOrLessEquals(874 - 38 - offset));
        expect(lead.dy, moreOrLessEquals(24 + 22));
        expect(tester.getCenter(find.text('Page')).dx, moreOrLessEquals(437));
      });

      testWidgets("$routes: on the Duo without its column the row shares the "
          'status row, ends before the cluster, and takes its taps, the '
          "Duo's taller bar still", (tester) async {
        final offset = GlassBarMetrics.tallNavigation.capsuleHeight / 2;
        GlassTestWindows.duoCoverClassic.apply(tester);
        double? contentTop;
        await tester.pumpWidget(
          _app(
            _page(
              body: Builder(
                builder: (context) {
                  contentTop = MediaQuery.paddingOf(context).top;
                  return const SizedBox.expand();
                },
              ),
            ),
            glassRoutes: glassRoutes,
            occlusions: const [_coverClassicCluster],
          ),
        );
        await tester.settleMotion();
        final trail = tester.getCenter(find.byKey(const Key('trail')));
        // Fold passport: the classic layout's bar [0, 24, w, 58], its
        // trailing item ending at 262, the safe area's top 82.
        expect(trail.dx, moreOrLessEquals(262 - offset));
        expect(trail.dy, moreOrLessEquals(24 + offset));
        expect(contentTop, 82);
        await tester.tap(find.byKey(const Key('trail')));
        await tester.tap(find.byKey(const Key('lead')));
        await tester.settleMotion();
        expect(_presses, ['trail', 'lead']);
      });
    }

    testWidgets("an iPad window's buttons move the compact window's first "
        'item past them, the title staying on the window center', (
      tester,
    ) async {
      final offset = await _iconOffset(tester);
      const pose = GlassTestWindows.iPadWindowCompactWidest;
      pose.apply(tester);
      await tester.pumpWidget(
        _app(_page(), glassRoutes: true, controls: _iPadButtons(pose)),
      );
      await tester.settleMotion();
      expect(
        tester.getCenter(find.byKey(const Key('lead'))).dx,
        moreOrLessEquals(62 + 16 + offset),
      );
      expect(
        tester.getCenter(find.text('Page')).dx,
        moreOrLessEquals(667 / 2),
      );
    });

    testWidgets("a sheet's bars stand clear of the window buttons and the "
        "Duo's status cluster, and keep the Duo's taller bar", (tester) async {
      final offset = GlassBarMetrics.tallNavigation.capsuleHeight / 2;
      GlassTestWindows.duoCoverClassic.apply(tester);
      late BuildContext context;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (inner) {
              context = inner;
              return const SizedBox.expand();
            },
          ),
          occlusions: const [_coverClassicCluster],
          controls: const GlassWindowControls(left: 62),
        ),
      );
      showGlassSheet<void>(context: context, builder: (_) => _page()).ignore();
      await tester.settleMotion();
      final lead = tester.getCenter(find.byKey(const Key('lead')));
      final trail = tester.getCenter(find.byKey(const Key('trail')));
      // Fold passport: a page or form sheet's bar on the Duo is 58 tall.
      expect(lead.dx, moreOrLessEquals(20 + offset));
      expect(trail.dx, moreOrLessEquals(466 - 20 - offset));
    });

    testWidgets("a sheet's page on a navigator inside another page keeps "
        'its bar to itself, and the page its own', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      late BuildContext inner;
      await tester.pumpWidget(
        _app(
          _page(
            title: 'Outer',
            name: 'outer',
            body: PresentationContext(
              child: Navigator(
                onGenerateInitialRoutes: (navigator, name) => [
                  PageRouteBuilder<void>(
                    opaque: false,
                    pageBuilder: (context, animation, secondary) {
                      inner = context;
                      return const SizedBox.expand();
                    },
                  ),
                ],
              ),
            ),
          ),
          glassRoutes: true,
        ),
      );
      await tester.settleMotion();
      showGlassSheet<void>(
        context: inner,
        detents: const [GlassSheetDetent.medium],
        largestUndimmedDetent: GlassSheetDetent.medium,
        builder: (_) => _page(title: 'Inner', name: 'inner'),
      ).ignore();
      await tester.settleMotion();
      expect(find.text('Outer'), findsOneWidget);
      expect(find.text('Inner'), findsOneWidget);
      final outer = tester.getRect(find.byKey(const Key('outerlead')));
      final sheet = tester.getRect(
        find
            .ancestor(
              of: find.text('Inner'),
              matching: find.byType(GlassPageScaffold),
            )
            .first,
      );
      expect(
        tester.getRect(find.byKey(const Key('innerlead'))).top,
        greaterThan(outer.bottom),
      );
      expect(
        sheet.contains(tester.getCenter(find.byKey(const Key('innertrail')))),
        isTrue,
      );
    });

    testWidgets("an iPad's sheet keeps the compact bar, its sides 16 in", (
      tester,
    ) async {
      final offset = await _iconOffset(tester);
      GlassTestWindows.iPadPro11.apply(tester);
      late BuildContext context;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (inner) {
              context = inner;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      showGlassSheet<void>(context: context, builder: (_) => _page()).ignore();
      await tester.settleMotion();
      final lead = tester.getRect(find.byKey(const Key('lead')));
      final sheet = tester.getRect(find.byType(GlassPageScaffold));
      expect(lead.center.dx - sheet.left, moreOrLessEquals(16 + offset));
    });

    testWidgets("the first row's empty parts let a touch through to what "
        'lies under them, as a window drag region', (tester) async {
      const pose = GlassTestWindows.iPadWindowCompactWidest;
      pose.apply(tester);
      var under = 0;
      await tester.pumpWidget(
        _app(
          _page(
            title: null,
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => under++,
              child: const SizedBox.expand(),
            ),
          ),
          glassRoutes: true,
          controls: _iPadButtons(pose),
        ),
      );
      await tester.settleMotion();
      await tester.tapAt(Offset(300, pose.padding.top + 22));
      await tester.settleMotion();
      expect(under, 1);
      expect(_presses, isEmpty);
    });

    testWidgets("each column of a split view meets the window's buttons and "
        "the status cluster at its own edges, in its own coordinates, in the "
        "Duo's taller bar 20 in from either column's sides", (
      tester,
    ) async {
      final offset = GlassBarMetrics.tallNavigation.capsuleHeight / 2;
      const pose = GlassTestWindows.duoInnerClassic;
      pose.apply(tester);
      await tester.pumpWidget(
        _app(
          GlassSplitView(
            showsSidebarButton: false,
            primary: _page(name: 'p-'),
            secondary: _page(name: 's-'),
          ),
          glassRoutes: true,
          occlusions: const [_innerClassicCluster],
          controls: const GlassWindowControls(
            left: 62,
            lineCenter: BarRoom.statusRowTop + GlassWindowControls.rowCenter,
          ),
        ),
      );
      await tester.settleMotion();
      final columns = [
        for (final element in find.byType(GlassPageScaffold).evaluate())
          tester.getRect(find.byWidget(element.widget)),
      ]..sort((a, b) => a.left.compareTo(b.left));
      final primary = columns.first;
      final secondaryLeft = columns.last.left;
      expect(
        tester.getCenter(find.byKey(const Key('p-lead'))).dx,
        moreOrLessEquals(62 + BarRoom.controlsGap + offset),
      );
      expect(
        tester.getCenter(find.byKey(const Key('p-trail'))).dx,
        moreOrLessEquals(primary.right - 20 - offset),
        reason:
            "fold passport: the Duo's 320 point primary column's sidebar "
            'button at 252',
      );
      expect(
        tester.getCenter(find.byKey(const Key('s-lead'))).dx,
        moreOrLessEquals(secondaryLeft + 20 + offset),
      );
      expect(
        tester.getCenter(find.byKey(const Key('s-trail'))).dx,
        moreOrLessEquals(807 - BarRoom.coverGap - offset),
      );
    });
  });

  group('a tab scaffold', () {
    Future<void> pump(
      WidgetTester tester,
      GlassTestWindow pose, {
      GlassTabLayoutPolicy layout = const GlassTabLayoutPolicy.automatic(),
      GlassTabController? controller,
    }) async {
      pose.apply(tester);
      await tester.pumpWidget(
        _app(
          GlassTabScaffold(
            layout: layout,
            controller: controller,
            tabs: [
              for (final name in ['One', 'Two'])
                GlassTab(
                  id: name,
                  icon: const SizedBox.square(dimension: 24),
                  label: Text(name),
                  builder: (context) => _page(name: '$name-'),
                ),
            ],
          ),
          controls: _iPadButtons(pose),
        ),
      );
      await tester.settleMotion();
    }

    testWidgets('keeps its bar at the bottom of an iPad window too narrow for '
        "a sidebar beside the content, and the page's first row starts past "
        "the window's buttons", (tester) async {
      final offset = await _iconOffset(tester);
      await pump(tester, GlassTestWindows.iPadWindowShortRegular);
      expect(find.byType(GlassFloatingTabBar), findsOneWidget);
      expect(
        tester.getCenter(find.byKey(const Key('One-lead'))).dx,
        moreOrLessEquals(62 + 16 + offset),
      );
    });

    testWidgets('drops the rail below the window buttons, and the pages '
        'beside it start past both', (tester) async {
      final offset = await _iconOffset(tester);
      final controller = GlassTabController()..sidebarRail = true;
      addTearDown(controller.dispose);
      const pose = GlassTestWindows.iPadWindowShortRegular;
      await pump(
        tester,
        pose,
        layout: const GlassTabLayoutPolicy.desktop(),
        controller: controller,
      );
      final glyph = find.byType(GlassSidebarGlyph);
      expect(
        tester.getRect(glyph.first).top,
        greaterThan(pose.padding.top + 2 * GlassWindowControls.rowCenter),
      );
      expect(
        tester.getCenter(find.byKey(const Key('One-lead'))).dx,
        moreOrLessEquals(72 + 10 + offset),
        reason:
            "an iPad's items stand 10 past what covers the side, as past a "
            'tab sidebar beside the content',
      );
    });
  });
}
