import 'dart:math' as math;
import 'dart:typed_data';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/highlight.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _top = 20.0;
const _bottom = 20.0;
const _height = 600.0;

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  bool header = true,
  bool footer = true,
  Widget? footerWidget,
  bool actionFirst = true,
  GlassTabSidebarPanel? panel = GlassTabSidebarPanel.glass,
  VoidCallback? onToggle,
  ValueChanged<int>? onSelected,
  GlassTabSidebarRowBuilder? rowBuilder,
  GlassTabSidebarStyle? style,
  GlassThemeData theme = const GlassThemeData(),
  TextDirection direction = TextDirection.ltr,
  Widget? badge,
  TextScaler textScaler = TextScaler.noScaling,
  bool besideContent = false,
  GlassTabBarAction? action,
}) async {
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFFFFFFFF),
      builder: (context, _) => GlassTestScope(
        theme: theme,
        child: MediaQuery(
          data:
              MediaQuery.of(
                context,
              ).copyWith(
                padding: const EdgeInsets.only(top: _top, bottom: _bottom),
                textScaler: textScaler,
              ),
          child: Directionality(
            textDirection: direction,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: _height,
                child: GlassTabSidebar(
                  destinations: [
                    GlassTabDestination(
                      icon: const SizedBox.square(dimension: 24),
                      label: const Text('One'),
                      badge: badge,
                    ),
                    const GlassTabDestination(
                      icon: SizedBox.square(dimension: 24),
                      label: Text('Me'),
                      atSidebarEnd: true,
                    ),
                    const GlassTabDestination(
                      icon: SizedBox.square(dimension: 24),
                      label: Text('Two'),
                    ),
                  ],
                  selectedIndex: 1,
                  onDestinationSelected: onSelected ?? (index) {},
                  header: header
                      ? const SizedBox(
                          key: ValueKey('header'),
                          height: 40,
                          child: Text('App'),
                        )
                      : null,
                  footer:
                      footerWidget ??
                      (footer
                          ? const SizedBox(
                              key: ValueKey('footer'),
                              height: 30,
                              child: Text('Account'),
                            )
                          : null),
                  action:
                      action ??
                      GlassTabBarAction(
                        icon: const SizedBox.square(dimension: 24),
                        semanticLabel: 'Compose',
                        onPressed: () {},
                        atSidebarStart: actionFirst,
                      ),
                  onToggle: onToggle,
                  besideContent: besideContent,
                  rowBuilder: rowBuilder,
                  style: style,
                  panel: panel,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

final _row = find.byWidgetPredicate(
  (widget) => widget is SizedBox && widget.height == 44,
);

Rect _firstRow(WidgetTester tester) => tester.getRect(
  find.descendant(of: find.byType(GlassTabSidebar), matching: _row).first,
);

Rect _rowOf(WidgetTester tester, String title) =>
    tester.getRect(find.ancestor(of: find.text(title), matching: _row).first);

void main() {
  testWidgets('the header stands above the rows, the action first, and the '
      'end tab and the footer at the bottom', (tester) async {
    await _pump(tester, width: 280);
    const rowsTop = _top + 63;
    expect(tester.getRect(find.byKey(const ValueKey('header'))).top, rowsTop);
    final compose = _rowOf(tester, 'Compose');
    expect(compose.top, rowsTop + 40);
    expect(compose.height, 44);
    expect(_rowOf(tester, 'One').top, compose.bottom);
    expect(_rowOf(tester, 'Two').top, compose.bottom + 44);
    final footer = tester.getRect(find.byKey(const ValueKey('footer')));
    expect(footer.bottom, _height - _bottom - 20);
    expect(_rowOf(tester, 'Me').bottom, footer.top);
    expect(compose.left, 20);
  });

  testWidgets('the action follows the tabs unless it stands first', (
    tester,
  ) async {
    await _pump(tester, width: 280, actionFirst: false, header: false);
    expect(_rowOf(tester, 'One').top, _top + 63);
    expect(_rowOf(tester, 'Compose').top, _rowOf(tester, 'Two').bottom);
  });

  testWidgets('a row selects its tab, the one at the end too', (tester) async {
    final selected = <int>[];
    await _pump(tester, width: 280, onSelected: selected.add);
    await tester.tap(find.text('Two'));
    await tester.tap(find.text('Me'));
    expect(selected, [2, 1]);
  });

  testWidgets('on the rail the header and the footer are gone, and halfway '
      'to the sidebar they show half their height', (tester) async {
    await _pump(tester, width: GlassTabLayout.defaultRailWidth);
    expect(_firstRow(tester).top, _top + 63);
    Opacity header() => tester.widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('header')),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(header().opacity, 0);
    const rail = GlassTabLayout.defaultRailWidth;
    final minimum = GlassTabLayout.defaultSidebarWidth.minimum;
    await _pump(tester, width: (rail + minimum) / 2);
    expect(_firstRow(tester).top, _top + 63 + 20);
    expect(header().opacity, 0.5);
  });

  testWidgets('the button reads Show Sidebar on the rail and Hide Sidebar '
      'on the sidebar', (tester) async {
    final handle = tester.ensureSemantics();
    var toggled = 0;
    await _pump(
      tester,
      width: GlassTabLayout.defaultRailWidth,
      onToggle: () => toggled++,
    );
    expect(find.bySemanticsLabel('Show Sidebar'), findsOneWidget);
    await _pump(tester, width: 280, onToggle: () => toggled++);
    expect(find.bySemanticsLabel('Hide Sidebar'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Hide Sidebar'));
    expect(toggled, 1);
    handle.dispose();
  });

  testWidgets('the sidebar stands on glass, a flush fill with a hairline, '
      'a floating rounded glass, or nothing', (tester) async {
    Finder glass() => find.descendant(
      of: find.byType(GlassTabSidebar),
      matching: find.byType(GlassSurface),
    );
    Future<int Function(int x, int y)> pixels() async {
      final element = tester.element(find.byType(GlassTabSidebar));
      final (bytes, width) = (await tester.runAsync<(ByteData, int)>(() async {
        final image = await captureImage(element);
        final bytes = (await image.toByteData())!;
        final width = image.width;
        image.dispose();
        return (bytes, width);
      }))!;
      return (int x, int y) => bytes.getUint32((y * width + x) * 4);
    }

    await _pump(tester, width: 280);
    expect(glass(), findsOneWidget);
    expect((await pixels())(1, 1) & 0xFF, isNonZero);

    await _pump(
      tester,
      width: 280,
      panel: GlassTabSidebarPanel.floating,
      style: const GlassTabSidebarStyle(backgroundColor: Color(0x33FF0000)),
    );
    expect((await pixels())(1, 1) & 0xFF, 0);
    expect(
      tester.widget<GlassSurface>(glass()).glass,
      const Glass.regular(tint: Color(0x33FF0000)),
    );

    await _pump(
      tester,
      width: 280,
      panel: GlassTabSidebarPanel.flush,
      style: const GlassTabSidebarStyle(
        backgroundColor: Color(0xFF101010),
        separatorColor: Color(0xFF00FF00),
      ),
    );
    expect(glass(), findsNothing);
    final pixel = await pixels();
    final ratio = tester.view.devicePixelRatio;
    final right = (280 * ratio).round() - 1;
    final middle = (_height / 2 * ratio).round();
    expect(pixel(right, middle), 0x00FF00FF);
    expect(pixel(right - 2, middle), 0x101010FF);

    await _pump(tester, width: 280, panel: null);
    expect(glass(), findsNothing);
  });

  testWidgets("a row builder draws every row, the action's too, as tall as "
      'it makes it; the sidebar keeps the layout, the input and the fold', (
    tester,
  ) async {
    final seen = <int?, GlassTabSidebarRowDetails>{};
    Widget row(BuildContext context, GlassTabSidebarRowDetails details) {
      seen[details.index] = details;
      return SizedBox(
        key: ValueKey('row ${details.index}'),
        height: 60,
        child: ExcludeSemantics(child: details.destination.label),
      );
    }

    final selected = <int>[];
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      width: 280,
      footer: false,
      onSelected: selected.add,
      rowBuilder: row,
    );
    expect(seen.keys, unorderedEquals([null, 0, 1, 2]));
    expect(find.byType(GlassTabSidebarRow), findsNothing);
    expect(
      [
        for (final i in [0, 1, 2]) seen[i]!.selected,
      ],
      [
        false,
        true,
        false,
      ],
    );
    expect(seen[null]!.destination.label, isA<Text>());
    final open = seen[0]!;
    expect(open.open, 1);
    const sidebar = GlassTabLayout.defaultSidebarWidth;
    expect(open.openWidth, sidebar.minimum - sidebar.preferredIn(280) + 244);

    Rect rect(int? index) => tester.getRect(find.byKey(ValueKey('row $index')));
    const rowsTop = _top + 63 + 40;
    expect(rect(null), const Rect.fromLTWH(20, rowsTop, 244, 60));
    expect(rect(0).top, rowsTop + 60);
    expect(rect(2).top, rowsTop + 120);
    expect(rect(1).bottom, _height - _bottom - 20);

    await tester.tap(find.text('Two'));
    await tester.tap(find.text('Me'));
    expect(selected, [2, 1]);
    expect(find.bySemanticsLabel('Two'), findsOneWidget);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: rect(2).center);
    await tester.pump();
    expect(seen[2]!.states.value, contains(WidgetState.hovered));
    semantics.dispose();

    await _pump(
      tester,
      width: GlassTabLayout.defaultRailWidth,
      footer: false,
      rowBuilder: row,
    );
    expect(seen[0]!.open, 0);
    expect(rect(0).width, 44);
  });

  testWidgets('a control inside a row takes its own tap and stays readable, '
      'and leaves the tab unselected', (tester) async {
    final taps = <String>[];
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      width: 280,
      onSelected: (index) => taps.add('tab $index'),
      rowBuilder: (context, details) => SizedBox(
        height: 44,
        child: Row(
          children: [
            Expanded(child: ExcludeSemantics(child: details.destination.label)),
            if (details.index == 2)
              GlassButton(
                onPressed: () => taps.add('add'),
                semanticLabel: 'Add',
                child: const Text('+'),
              ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('+'));
    await tester.tap(find.text('Two'));
    expect(taps, ['add', 'tab 2']);
    expect(find.bySemanticsLabel('Add'), findsOneWidget);
    expect(find.bySemanticsLabel('Two'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the default row centers its glyph 30 from its start, 22 on '
      'the rail, and starts its title 54 from it, either way round', (
    tester,
  ) async {
    final glyph = find.byWidgetPredicate(
      (widget) => widget is SizedBox && widget.width == 24,
    );
    Rect glyphOf(String title) => tester.getRect(
      find.descendant(
        of: find.ancestor(
          of: find.text(title),
          matching: find.byType(GlassTabSidebarRow),
        ),
        matching: glyph,
      ),
    );

    await _pump(tester, width: 280);
    final row = _rowOf(tester, 'One');
    expect(glyphOf('One').center, Offset(row.left + 30, row.center.dy));
    expect(tester.getRect(find.text('One')).left, row.left + 54);

    await _pump(tester, width: 280, direction: TextDirection.rtl);
    final rtl = _rowOf(tester, 'One');
    expect(glyphOf('One').center, Offset(rtl.right - 30, rtl.center.dy));
    expect(tester.getRect(find.text('One')).right, rtl.right - 54);

    await _pump(tester, width: GlassTabLayout.defaultRailWidth);
    final rail = tester.getRect(
      find
          .descendant(
            of: find.byType(GlassTabSidebar),
            matching: find.byType(GlassTabSidebarRow),
          )
          .at(1),
    );
    expect(rail.width, 44);
    expect(
      tester
          .getRect(
            find.descendant(
              of: find
                  .descendant(
                    of: find.byType(GlassTabSidebar),
                    matching: find.byType(GlassTabSidebarRow),
                  )
                  .at(1),
              matching: glyph,
            ),
          )
          .center,
      rail.center,
    );
  });

  testWidgets('on the rail a badge is a dot 10 across on the row '
      "circle's rim, up and toward the end, and beside the title in full", (
    tester,
  ) async {
    Rect badge() => tester.getRect(find.byType(GlassBadge));
    Rect rail() => tester.getRect(
      find
          .ancestor(
            of: find.byType(GlassBadge),
            matching: find.byType(GlassTabSidebarRow),
          )
          .first,
    );
    const reach = 22 * math.sqrt1_2;

    await _pump(
      tester,
      width: GlassTabLayout.defaultRailWidth,
      badge: const GlassBadge.count(12),
    );
    expect(badge().size, const Size.square(10));
    expect(
      badge().center,
      offsetMoreOrLessEquals(rail().center + const Offset(reach, -reach)),
    );

    await _pump(
      tester,
      width: GlassTabLayout.defaultRailWidth,
      badge: const GlassBadge.count(12),
      direction: TextDirection.rtl,
    );
    expect(
      badge().center,
      offsetMoreOrLessEquals(rail().center + const Offset(-reach, -reach)),
    );

    await _pump(tester, width: 280, badge: const GlassBadge.count(12));
    expect(badge().width, greaterThan(10), reason: 'the count in full');
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets("a row reads its badge's count as its value, on the rail "
      'and open', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final width in [GlassTabLayout.defaultRailWidth, 280.0]) {
      await _pump(tester, width: width, badge: const GlassBadge.count(12));
      expect(
        tester.getSemantics(find.bySemanticsLabel('One')).value,
        '12',
        reason: 'width $width',
      );
    }
    semantics.dispose();
  });

  testWidgets('rows and a footer laid out by their width stand at the end '
      'too, and scroll with the rest where the sidebar is short', (
    tester,
  ) async {
    Widget sized(Key key, double height) => LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        key: key,
        width: constraints.maxWidth,
        height: height,
      ),
    );
    await _pump(
      tester,
      width: 280,
      footer: false,
      footerWidget: sized(const ValueKey('footer'), 30),
      rowBuilder: (context, details) =>
          sized(ValueKey('row ${details.index}'), 50),
    );
    expect(tester.takeException(), isNull);
    Rect rect(String key) => tester.getRect(find.byKey(ValueKey(key)));
    final footer = rect('footer');
    expect(footer.bottom, _height - _bottom - 20);
    expect(rect('row 1').bottom, footer.top);
    expect(rect('row 1').width, 244);

    await _pump(
      tester,
      width: 280,
      footer: false,
      footerWidget: sized(const ValueKey('footer'), 30),
      rowBuilder: (context, details) =>
          sized(ValueKey('row ${details.index}'), 200),
    );
    expect(tester.takeException(), isNull);
    expect(rect('row 1').top, rect('row 2').bottom);
  });

  testWidgets("a style lays the rows out by its height and padding, the "
      "theme's under the sidebar's, and the rail keeps them circles", (
    tester,
  ) async {
    const theme = GlassThemeData(
      styles: [
        GlassTabSidebarStyle(
          rowHeight: 36,
          padding: EdgeInsetsDirectional.fromSTEB(12, 50, 10, 8),
          iconSize: 30,
        ),
      ],
    );
    final style = GlassTabSidebar.styleFrom(iconSize: 20);
    final rows = find.descendant(
      of: find.byType(GlassTabSidebar),
      matching: find.byType(GlassTabSidebarRow),
    );
    Rect rowOf(String title) => tester.getRect(
      find.ancestor(of: find.text(title), matching: rows).first,
    );
    await _pump(
      tester,
      width: 280,
      header: false,
      footer: false,
      theme: theme,
      style: style,
    );
    final compose = rowOf('Compose');
    expect(compose, const Rect.fromLTWH(12, _top + 50, 258, 36));
    expect(rowOf('One').top, compose.bottom);
    expect(rowOf('Me').bottom, _height - _bottom - 8);
    expect(
      tester
          .widget<IconTheme>(
            find
                .descendant(
                  of: find.ancestor(of: find.text('One'), matching: rows),
                  matching: find.byType(IconTheme),
                )
                .first,
          )
          .data
          .size,
      20,
    );
    expect(tester.getRect(find.text('One')).left, 12 + 18 + 8 + 10 + 12);

    await _pump(
      tester,
      width: GlassTabLayout.defaultRailWidth,
      header: false,
      footer: false,
      theme: theme,
      style: style,
    );
    final rail = tester.getRect(rows.at(1));
    expect(rail, Rect.fromLTWH(18, rail.top, 36, 36));
  });

  testWidgets('content on an opaque pill reads on it, on a wash keeps its '
      "own colors, and the style's colors win over both", (tester) async {
    Color? title(String text) => tester
        .widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        )
        .style
        .color;
    Color? glyph(String text) => tester
        .widget<IconTheme>(
          find
              .descendant(
                of: find.ancestor(
                  of: find.text(text),
                  matching: find.byType(GlassTabSidebarRow),
                ),
                matching: find.byType(IconTheme),
              )
              .first,
        )
        .data
        .color;

    await _pump(
      tester,
      width: 280,
      style: const GlassTabSidebarStyle(indicatorColor: Color(0xFF202020)),
    );
    expect(title('Me'), const Color(0xFFFFFFFF));
    expect(glyph('Me'), const Color(0xFFFFFFFF));

    await _pump(
      tester,
      width: 280,
      style: const GlassTabSidebarStyle(indicatorColor: Color(0x33202020)),
    );
    expect(title('Me'), title('One'));
    expect(glyph('Me'), glyph('One'));
    expect(glyph('Me'), isNot(const Color(0xFFFFFFFF)));

    await _pump(
      tester,
      width: 280,
      style: GlassTabSidebar.styleFrom(
        indicatorColor: const Color(0xFF202020),
        selectedForegroundColor: const Color(0xFF00FF00),
        iconColor: const Color(0xFF0000FF),
      ),
    );
    expect(title('Me'), const Color(0xFF00FF00));
    expect(glyph('Me'), const Color(0xFFFFFFFF));
    expect(glyph('One'), const Color(0xFF0000FF));
  });

  testWidgets("a row's overlay color washes it under a finger, and a "
      'pointer at a share of it', (tester) async {
    await _pump(
      tester,
      width: 280,
      rowBuilder: (context, details) => GlassTabSidebarRow(
        details: details,
        style: details.index == 2
            ? GlassTabSidebar.styleFrom(overlayColor: const Color(0x66FFFFFF))
            : null,
      ),
    );
    RenderGlassHighlightPaint paint(String text) =>
        tester.renderObject<RenderGlassHighlightPaint>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(GlassHighlightPaint),
              )
              .first,
        );
    expect(paint('Two').pressColor, const Color(0x66FFFFFF));
    expect(
      paint('Two').highlight.look.hoverColor,
      const Color(0x66FFFFFF)
          .withValues(alpha: 0.4 * GlassHighlights.hoverGain),
    );
    expect(paint('One').pressColor, isNot(const Color(0x66FFFFFF)));
  });

  testWidgets('a row builder gives one row a look of its own', (tester) async {
    await _pump(
      tester,
      width: 280,
      rowBuilder: (context, details) => GlassTabSidebarRow(
        details: details,
        style: details.index == 2
            ? GlassTabSidebar.styleFrom(
                textStyle: const TextStyle(fontSize: 13),
              )
            : null,
      ),
    );
    double? size(String text) => tester
        .widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        )
        .style
        .fontSize;
    expect(size('Two'), 13);
    expect(size('One'), 17);
  });

  testWidgets('a row builder can stack its own parts over the default row', (
    tester,
  ) async {
    await _pump(
      tester,
      width: 280,
      rowBuilder: (context, details) => Stack(
        children: [
          GlassTabSidebarRow(details: details),
          if (details.index == 2)
            const PositionedDirectional(end: 12, top: 12, child: Text('9')),
        ],
      ),
    );
    expect(find.byType(GlassTabSidebarRow), findsNWidgets(4));
    expect(_rowOf(tester, 'Two').height, 44);
    expect(
      tester.getRect(find.text('9')).right,
      _rowOf(tester, 'Two').right - 12,
    );
  });

  testWidgets('a tab scaffold puts its sidebar header, footer and rows in '
      'its sidebar', (tester) async {
    tester.view.physicalSize = const Size(1210, 834) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) => GlassTestScope(
          child: GlassTabScaffold(
            sidebarHeader: const Text('App'),
            sidebarFooter: const Text('Account'),
            sidebarRowBuilder: (context, details) =>
                Text('Row ${details.index}'),
            tabs: [
              for (final name in ['One', 'Two'])
                GlassTab(
                  id: name,
                  icon: const SizedBox.square(dimension: 24),
                  label: Text(name),
                  builder: (context) => Text('$name page'),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    for (final text in ['App', 'Account', 'Row 0', 'Row 1']) {
      expect(
        find.descendant(
          of: find.byType(GlassTabSidebar),
          matching: find.text(text),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('at the largest accessibility text size a row draws its title '
      "at the body text's size there, uncapped, and grows with its line, "
      'its title inside it; on the rail it keeps its circle', (tester) async {
    await _pump(
      tester,
      width: 280,
      textScaler: const TextScaler.linear(53 / 17),
    );
    final paragraph = tester.renderObject<RenderParagraph>(find.text('Two'));
    expect(paragraph.textScaler.scale(paragraph.text.style!.fontSize!), 53);
    final two = find.ancestor(
      of: find.text('Two'),
      matching: find.byType(GlassTabSidebarRow),
    );
    final height = tester.getSize(two).height;
    expect(height, moreOrLessEquals(44 + 63.33 - 20.33));
    expect(
      paragraph.getMaxIntrinsicHeight(double.infinity),
      lessThanOrEqualTo(height),
      reason: 'the title line fits in the row',
    );
    final pill = tester
        .widget<GlassHighlightPaint>(
          find.descendant(of: two, matching: find.byType(GlassHighlightPaint)),
        )
        .shape;
    expect(pill, LiquidRoundedSuperellipse(radius: height / 2));

    await _pump(
      tester,
      width: 72,
      textScaler: const TextScaler.linear(53 / 17),
    );
    expect(
      tester.getSize(find.byType(GlassTabSidebarRow).first),
      const Size(44, 44),
    );
  });

  testWidgets("an app's sidebar beside its content puts its button 10 from "
      'its trailing side, as the scaffold does, and 16 over it', (
    tester,
  ) async {
    for (final (beside, end) in [(true, 10.0), (false, 16.0)]) {
      await _pump(
        tester,
        width: 280,
        onToggle: () {},
        besideContent: beside,
      );
      expect(
        280 - tester.getRect(find.bySemanticsLabel('Hide Sidebar')).right,
        end,
        reason: 'beside: $beside',
      );
    }
  });

  testWidgets("the action's row takes the action's focus node and writes "
      'its states controller', (tester) async {
    final focus = FocusNode(debugLabel: 'Compose');
    addTearDown(focus.dispose);
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await _pump(
      tester,
      width: 280,
      action: GlassTabBarAction(
        icon: const SizedBox.square(dimension: 24),
        semanticLabel: 'Compose',
        onPressed: () {},
        statesController: states,
        focusNode: focus,
      ),
    );
    expect(states.value, isEmpty);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(400, 400));
    await mouse.moveTo(tester.getCenter(find.text('Compose')));
    await tester.pump();
    expect(states.value, {WidgetState.hovered});
    await mouse.moveTo(const Offset(400, 400));
    await tester.pump();
    expect(states.value, isEmpty);

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
    expect(states.value, {WidgetState.focused});
  });

  testWidgets('a sidebar scrolls to the row a screen reader comes to', (
    tester,
  ) async {
    const names = 24;
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) => GlassTestScope(
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 100),
              child: SizedBox(
                width: 280,
                height: 400,
                child: GlassTabSidebar(
                  destinations: [
                    for (var i = 0; i < names; i++)
                      GlassTabDestination(
                        icon: const SizedBox.square(dimension: 24),
                        label: Text('Tab $i'),
                      ),
                  ],
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final last = find.semantics.byLabel('Tab ${names - 1}');
    expect(last, findsOne);
    tester.semantics.performAction(
      last,
      SemanticsAction.showOnScreen,
      checkForAction: false,
    );
    await tester.pump();
    expect(
      tester.getRect(find.text('Tab ${names - 1}')).bottom,
      lessThanOrEqualTo(500),
    );
    semantics.dispose();
  });
}
