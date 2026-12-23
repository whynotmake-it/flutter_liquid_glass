import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/scroll_edge.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  double keyboard = 0,
  double systemNavigation = 0,
  GlassTestKeyboard? keyboardReader,
}) => MediaQuery(
  data: MediaQueryData(
    size: const Size(402, 874),
    devicePixelRatio: 3,
    padding: EdgeInsets.only(
      top: 62,
      bottom: systemNavigation > 0 ? systemNavigation : 34,
    ),
    viewPadding: EdgeInsets.only(
      top: 62,
      bottom: systemNavigation > 0 ? systemNavigation : 34,
    ),
    viewInsets: EdgeInsets.only(bottom: keyboard),
    systemGestureInsets: EdgeInsets.only(bottom: systemNavigation),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      keyboardReader: keyboardReader,
      child: child,
    ),
  ),
);

Widget _page({
  ScrollController? controller,
  GlassScrollEdgeEffects edgeEffects = const GlassScrollEdgeEffects(),
  bool toolbar = true,
  bool resize = true,
}) => GlassPageScaffold(
  resizeToAvoidBottomInset: resize,
  toolbar: !toolbar
      ? null
      : GlassToolbar(
          items: [
            GlassBarItem(
              label: const Text('Edit', key: Key('first')),
              onPressed: () {},
            ),
            const GlassBarSpacer.flexible(),
            GlassBarItem(
              label: const Text('Done', key: Key('last')),
              onPressed: () {},
            ),
          ],
        ),
  child: GlassContentScroll(
    edgeEffects: edgeEffects,
    child: ListView(
      controller: controller,
      children: [
        for (var i = 0; i < 40; i++)
          SizedBox(height: 50, child: Text('Row $i')),
      ],
    ),
  ),
);

List<Rect> _capsules(WidgetTester tester) => [
  for (final surface in tester.widgetList<GlassSurface>(
    find.byType(GlassSurface),
  ))
    if (surface.frame?.value case final frame?
        when frame.rect != null && frame.rect != Rect.zero && frame.opacity > 0)
      frame.rect!,
];

List<int?> _tints(WidgetTester tester) => [
  for (final surface in tester.widgetList<GlassSurface>(
    find.byType(GlassSurface),
  ))
    surface.frame?.value.tint?.toARGB32(),
];

Color? _labelColor(WidgetTester tester, String text) =>
    DefaultTextStyle.of(tester.element(find.text(text))).style.color;

void main() {
  testWidgets('a toolbar with more items than fit folds the rest into a '
      'More button at its end, nothing overlapping', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          toolbar: GlassToolbar(
            items: [
              for (var i = 0; i < 9; i++)
                GlassBarItem(
                  label: Text('Item $i', key: Key('item $i')),
                  onPressed: () {},
                ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(find.bySemanticsLabel('More'), findsOneWidget);
    final more = tester.getRect(find.bySemanticsLabel('More'));
    expect(more.right, lessThanOrEqualTo(402 - 28 + 0.5));
    // The items in the menu are built to be measured but stand nowhere.
    final shown = [
      for (var i = 0; i < 9; i++)
        if (tester.getRect(find.byKey(Key('item $i'))) case final rect
            when rect.left >= 28 - 0.5)
          rect,
    ];
    expect(shown.length, inExclusiveRange(1, 9));
    for (final rect in shown) {
      expect(rect.right, lessThan(more.left));
    }
    for (var i = 1; i < shown.length; i++) {
      expect(shown[i].left, greaterThan(shown[i - 1].right));
    }
  });

  testWidgets('a fixed spacer leaves its width between two capsules on top '
      'of the gap', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<double> gapWith(GlassBarEntry between) async {
      await tester.pumpWidget(
        _app(
          GlassPageScaffold(
            toolbar: GlassToolbar(
              items: [
                GlassBarItem(
                  label: const Text('A', key: Key('a')),
                  onPressed: () {},
                ),
                between,
                GlassBarItem(
                  label: const Text('B', key: Key('b')),
                  onPressed: () {},
                ),
              ],
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      return tester.getRect(find.byKey(const Key('b'))).left -
          tester.getRect(find.byKey(const Key('a'))).right;
    }

    final plain = await gapWith(const GlassBarSpacer());
    final fixed = await gapWith(const GlassBarSpacer.fixed(20));
    expect(fixed, moreOrLessEquals(plain + 20, epsilon: 0.01));
  });

  testWidgets('the items float 28 points from the sides and the bottom of '
      'the screen', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page()));
    await tester.pump();
    final first = tester.getRect(find.byKey(const Key('first')));
    final last = tester.getRect(find.byKey(const Key('last')));
    expect(first.left, 28 + 5 + 11);
    expect(last.right, 402 - 28 - 5 - 11);
    expect(first.center.dy, 874 - 28 - 24);
  });

  testWidgets("the items stand clear of Android's navigation buttons, "
      'where the system takes the touches first', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page(), systemNavigation: 48));
    await tester.pump();
    final first = tester.getRect(find.byKey(const Key('first')));
    expect(first.center.dy, 874 - 48 - 24);
  });

  testWidgets('in a box that ends above the system band, the items keep '
      'their 28 points', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).removeViewPadding(removeBottom: true),
            child: _page(),
          ),
        ),
        systemNavigation: 48,
      ),
    );
    await tester.pump();
    final first = tester.getRect(find.byKey(const Key('first')));
    expect(first.center.dy, 874 - 28 - 24);
  });

  testWidgets('with a keyboard up the items stay at the bottom under it, '
      "as UIKit's navigation controller toolbar does (toolbar passport, "
      'which height when)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page(), keyboard: 336));
    await tester.pump();
    final first = tester.getRect(find.byKey(const Key('first')));
    expect(first.center.dy, 874 - 28 - 24);
  });

  testWidgets('as the platform announces the keyboard and while it moves, '
      'the items stay where they stand', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    await tester.pumpWidget(_app(_page(), keyboardReader: reader));
    await tester.pump();
    double item() => tester.getRect(find.byKey(const Key('first'))).center.dy;
    expect(item(), 874 - 28 - 24);
    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
        duration: Duration(milliseconds: 250),
      ),
    );
    await tester.pumpWidget(
      _app(_page(), keyboard: 40, keyboardReader: reader),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
      expect(item(), 874 - 28 - 24);
    }
    reader.announce(
      const GlassKeyboard(phase: GlassKeyboardPhase.shown, restHeight: 336),
    );
    await tester.pumpWidget(
      _app(_page(), keyboard: 336, keyboardReader: reader),
    );
    await tester.pump();
    expect(item(), 874 - 28 - 24);
  });

  testWidgets('with a keyboard the content ends at its top, the toolbar '
      'under the keyboard; a page that does not resize keeps the keyboard '
      'in its insets', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Future<EdgeInsets> lastRow({
      bool toolbar = true,
      bool resize = true,
    }) async {
      await tester.pumpWidget(
        _app(
          _page(controller: controller, toolbar: toolbar, resize: resize),
          keyboard: 336,
        ),
      );
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
      expect(
        tester.getBottomLeft(find.text('Row 39')).dy,
        switch ((toolbar, resize)) {
          (_, true) => 874 - 336,
          (_, false) => 874 - (toolbar ? 76 : 34),
        },
      );
      return MediaQuery.viewInsetsOf(tester.element(find.text('Row 39')));
    }

    expect((await lastRow()).bottom, 0);
    expect((await lastRow(toolbar: false)).bottom, 0);
    expect((await lastRow(resize: false)).bottom, 336);
  });

  testWidgets('a toolbar reads its sizes at its window: in one compact in '
      'height its items are 44 tall, 24 above the bottom and 28 from the '
      'sides', (tester) async {
    late BuildContext at;
    Future<void> window(Size size) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, devicePixelRatio: 3),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: Builder(
              builder: (context) {
                at = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    await window(const Size(874, 402));
    expect(GlassToolbar.heightOf(at), 44);
    expect(GlassToolbar.bottomInsetOf(at), 24);
    expect(GlassToolbar.sideInsetOf(at), 28);
    await window(const Size(402, 874));
    expect(GlassToolbar.heightOf(at), 48);
    expect(GlassToolbar.bottomInsetOf(at), 28);
    expect(GlassToolbar.sideInsetOf(at), 28);
  });

  testWidgets('a window compact in height, a phone in landscape, has 44 '
      'point capsules 24 points above the bottom; the largest text changes '
      'neither height (toolbar passport, which height when)', (tester) async {
    Future<(double, double)> capsule({
      required bool landscape,
      double text = 1,
    }) async {
      final size = landscape ? const Size(874, 402) : const Size(402, 874);
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final padding = landscape
          ? const EdgeInsets.only(left: 62, right: 62, bottom: 21)
          : const EdgeInsets.only(top: 62, bottom: 34);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            devicePixelRatio: 3,
            padding: padding,
            viewPadding: padding,
            textScaler: TextScaler.linear(text),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: _page(),
            ),
          ),
        ),
      );
      await tester.pump();
      final glass = _capsules(tester);
      final first = tester.getRect(find.byKey(const Key('first')));
      return (glass.first.height, size.height - first.center.dy);
    }

    expect(await capsule(landscape: false), (48.0, 28.0 + 24));
    expect(await capsule(landscape: true), (44.0, 24.0 + 22));
    expect(await capsule(landscape: false, text: 53 / 17), (48.0, 28.0 + 24));
    expect(await capsule(landscape: true, text: 53 / 17), (44.0, 24.0 + 22));
  });

  testWidgets('the content scrolls clear of the toolbar, and no automatic '
      'edge effect lies under it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(_page(controller: controller)));
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(tester.getBottomLeft(find.text('Row 39')).dy, 874 - 76);
    final edges = tester
        .widgetList<ScrollEdgeBand>(find.byType(ScrollEdgeBand))
        .map((edge) => edge.details.edge);
    expect(edges, isNot(contains(AxisDirection.down)));
  });

  testWidgets('an item that does not share the background stands alone with '
      'no glass and splits the capsule around it (UIKit '
      'hidesSharedBackground)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget page({required bool shares}) => _app(
      GlassPageScaffold(
        toolbar: GlassToolbar(
          items: [
            GlassBarItem(label: const Text('One'), onPressed: () {}),
            GlassBarItem(
              label: const Text('Two'),
              onPressed: () {},
              sharesBackground: shares,
            ),
            GlassBarItem(label: const Text('Three'), onPressed: () {}),
          ],
        ),
        child: const SizedBox.expand(),
      ),
    );
    // The capsules lie in the bar's box, which starts at the screen's left.
    int under(List<Rect> capsules, String label) {
      final x = tester.getCenter(find.text(label)).dx;
      return capsules.where((rect) => rect.left < x && x < rect.right).length;
    }

    await tester.pumpWidget(page(shares: true));
    await tester.pump();
    final shared = _capsules(tester);
    expect(shared, hasLength(1));
    await tester.pumpWidget(page(shares: false));
    await tester.settleMotion();
    final split = _capsules(tester);
    expect(split, hasLength(2));
    expect(under(split, 'One'), 1);
    expect(under(split, 'Two'), 0);
    expect(under(split, 'Three'), 1);
  });

  testWidgets('a prominent capsule takes its tint back once its button '
      'gets an action', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget page({VoidCallback? onDone}) => _app(
      GlassPageScaffold(
        toolbar: GlassToolbar(
          items: [
            const GlassBarSpacer.flexible(),
            GlassBarItem.prominent(
              label: const Text('Done'),
              onPressed: onDone,
            ),
          ],
        ),
        child: const SizedBox.expand(),
      ),
    );
    await tester.pumpWidget(page());
    await tester.pump();
    expect(_tints(tester), contains(0xFFD1D1D6));
    await tester.pumpWidget(page(onDone: () {}));
    await tester.pump();
    expect(_tints(tester), contains(0xFF0088FF));
    expect(_tints(tester), isNot(contains(0xFFD1D1D6)));
  });

  testWidgets("a prominent button's own tint dims on its capsule as the "
      "theme's does", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const red = Color(0xFFFF2D55);
    await tester.pumpWidget(
      _app(
        GlassTintAdjustment(
          mode: GlassTintAdjustmentMode.dimmed,
          child: GlassPageScaffold(
            toolbar: GlassToolbar(
              items: [
                const GlassBarSpacer.flexible(),
                GlassBarItem.prominent(
                  label: const Text('Done'),
                  tint: red,
                  onPressed: () {},
                ),
              ],
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pump();
    final tints = _tints(tester);
    expect(tints, contains(GlassTintAdjustment.dim(red).toARGB32()));
    expect(tints, isNot(contains(red.toARGB32())));
  });

  testWidgets('a hard edge effect over the toolbar reaches 10 points past '
      'its glass and blurs as its height says', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        _page(
          edgeEffects: const GlassScrollEdgeEffects(
            bottom: GlassScrollEdgeEffect.hard,
          ),
        ),
      ),
    );
    await tester.pump();
    final band = find.byWidgetPredicate(
      (widget) =>
          widget is ScrollEdgeBand && widget.details.edge == AxisDirection.down,
    );
    expect(band, findsOneWidget);
    final box = tester.getRect(
      find.descendant(of: band, matching: find.byType(SizedBox)).first,
    );
    expect(box.top, 874 - 86);
    expect(box.bottom, 874);
    expect(
      ScrollEdgeTuning.hardBlurOf(box.height),
      closeTo(2.3636, 1e-4),
    );
    expect(
      ScrollEdgeTuning.hardBlurOf(93),
      closeTo(2.4432, 1e-4),
    );
    expect(ScrollEdgeTuning.hardBlurOf(140), 2.5);
    expect(ScrollEdgeTuning.hardBlurOf(40), 2);
    expect(ScrollEdgeTuning.hardBlurOf(116 - 62), 2);
    expect(
      ScrollEdgeTuning.hardBlurOf(150 - 62),
      moreOrLessEquals(2.386, epsilon: 0.001),
    );
  });

  testWidgets('a hard edge effect over a custom bottom bar is as tall as '
      'the bar', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          toolbar: const PreferredSize(
            preferredSize: Size.fromHeight(60),
            child: SizedBox(height: 60),
          ),
          child: GlassContentScroll(
            edgeEffects: const GlassScrollEdgeEffects(
              bottom: GlassScrollEdgeEffect.hard,
            ),
            child: ListView(
              children: [
                for (var i = 0; i < 40; i++)
                  SizedBox(height: 50, child: Text('Row $i')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final band = find.byWidgetPredicate(
      (widget) =>
          widget is ScrollEdgeBand && widget.details.edge == AxisDirection.down,
    );
    final box = tester.getRect(
      find.descendant(of: band, matching: find.byType(SizedBox)).first,
    );
    expect(box.top, 874 - 34 - 60);
  });

  testWidgets("a toolbar style's glass tints every capsule, a prominent "
      'capsule keeps its own tint on it, and a new glass restyles them', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget page(Color tint) => _app(
      GlassPageScaffold(
        toolbar: GlassToolbar(
          style: GlassToolbar.styleFrom(glass: Glass.regular(tint: tint)),
          items: [
            GlassBarItem(label: const Text('Edit'), onPressed: () {}),
            const GlassBarSpacer.flexible(),
            GlassBarItem(
              icon: const SizedBox.square(dimension: 22),
              semanticLabel: 'Share',
              onPressed: () {},
            ),
            GlassBarItem.prominent(label: const Text('Done'), onPressed: () {}),
          ],
        ),
        child: const SizedBox.expand(),
      ),
    );
    await tester.pumpWidget(page(const Color(0x3300FF00)));
    await tester.pump();
    expect(_tints(tester), hasLength(3));
    expect(_tints(tester).where((tint) => tint == 0x3300FF00), hasLength(2));
    expect(_tints(tester).where((tint) => tint == 0xFF0088FF), hasLength(1));
    await tester.pumpWidget(page(const Color(0x33FF0000)));
    await tester.pump();
    expect(_tints(tester).where((tint) => tint == 0x33FF0000), hasLength(2));
  });

  testWidgets("a selected item's indicator and a badge stand where the "
      "toolbar's metrics put them", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassPageScaffold(
          toolbar: GlassToolbar(
            style: GlassToolbarStyle(
              metrics: GlassBarMetrics.toolbar.copyWith(
                selectedIndicatorOutset: 4,
                selectedIndicatorHeight: 30,
                badgeOffset: const Offset(5, 4),
              ),
            ),
            items: [
              GlassBarItem(
                icon: const SizedBox.square(dimension: 22),
                semanticLabel: 'Filter',
                selected: true,
                badge: const GlassBadge.count(3),
                onPressed: () {},
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    final indicator = find
        .byWidgetPredicate(
          (widget) => switch (widget) {
            DecoratedBox(
              decoration: ShapeDecoration(shape: StadiumBorder()),
            ) =>
              true,
            _ => false,
          },
        )
        .first;
    final glyph = tester.getRect(
      find.ancestor(of: indicator, matching: find.byType(Stack)).first,
    );
    final drawn = tester.getRect(indicator);
    expect(drawn.height, 30);
    expect(drawn.left, glyph.left - 4);
    expect(drawn.right, glyph.right + 4);
    final badge = tester.getCenter(find.byType(GlassBadge));
    expect(badge.dx, moreOrLessEquals(glyph.right + 5));
    expect(badge.dy, moreOrLessEquals(glyph.top - 4));
  });

  test("a bar style from plain values gives the items' disabled color "
      'to the disabled state, and a navigation bar its titles the '
      "items' color", () {
    const enabled = Color(0xFF112233);
    const disabled = Color(0xFF445566);
    final toolbar = GlassToolbar.styleFrom(
      foregroundColor: enabled,
      disabledForegroundColor: disabled,
    );
    final items = toolbar.itemStyle!.foregroundColor!;
    expect(items.resolve({}), enabled);
    expect(items.resolve({WidgetState.disabled}), disabled);
    final navigation = GlassNavigationBar.styleFrom(
      foregroundColor: enabled,
      disabledForegroundColor: disabled,
    );
    expect(navigation.foregroundColor, enabled);
    expect(navigation.itemStyle!.foregroundColor!.resolve({}), enabled);
    expect(
      navigation.itemStyle!.foregroundColor!.resolve({WidgetState.disabled}),
      disabled,
    );
  });

  test("a bar style's glass lerps its tint", () {
    const a = GlassToolbarStyle(glass: Glass.regular(tint: Color(0xFF000000)));
    const b = GlassToolbarStyle(glass: Glass.regular(tint: Color(0xFFFFFFFF)));
    final tint = a.lerp(b, 0.5).glass!.tint!;
    expect(tint.r, moreOrLessEquals(0.5, epsilon: 0.01));
    expect(a.lerp(b, 0.5).glass!.isClear, isFalse);
  });

  testWidgets('a toolbar style on the theme colors the items by state and '
      'tints a prominent capsule', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const style = GlassToolbarStyle(
      itemStyle: GlassBarItemStyle(
        foregroundColor: WidgetStateMapper({
          WidgetState.disabled: Color(0xFFAA0000),
          WidgetState.any: Color(0xFF00AA00),
        }),
        prominentColor: Color(0xFF0000AA),
      ),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: GlassTestWindows.iPhone.size,
          devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
          padding: GlassTestWindows.iPhone.padding,
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            theme: const GlassThemeData(
              styles: [style],
            ),
            child: GlassPageScaffold(
              toolbar: GlassToolbar(
                items: [
                  GlassBarItem(label: const Text('Edit'), onPressed: () {}),
                  const GlassBarSpacer.flexible(),
                  const GlassBarItem(label: Text('Off')),
                  const GlassBarSpacer.flexible(),
                  GlassBarItem.prominent(
                    label: const Text('Go'),
                    onPressed: () {},
                  ),
                ],
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(_labelColor(tester, 'Edit'), const Color(0xFF00AA00));
    expect(_labelColor(tester, 'Off'), const Color(0xFFAA0000));
    final tints = [
      for (final surface in tester.widgetList<GlassSurface>(
        find.byType(GlassSurface),
      ))
        surface.frame?.value.tint,
    ];
    expect(tints, contains(const Color(0xFF0000AA)));
  });

  testWidgets('a disabled item dims its label far more than its icon, and a '
      'disabled prominent capsule turns systemGray4 with the glyph of a '
      'disabled icon; Increase Contrast dims them less', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    for (final (dark, contrast) in [
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      final iconColor = switch ((dark, contrast)) {
        (false, false) => const Color(0x55000000),
        (true, false) => const Color(0x3CFFFFFF),
        (false, true) => const Color(0x8A000000),
        (true, true) => const Color(0x7FFFFFFF),
      };
      final labelColor = switch ((dark, contrast)) {
        (false, false) => const Color(0x19000000),
        (true, false) => const Color(0x12FFFFFF),
        (false, true) => const Color(0x4D000000),
        (true, true) => const Color(0x31FFFFFF),
      };
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: GlassTestWindows.iPhone.size,
            devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
            padding: GlassTestWindows.iPhone.padding,
            platformBrightness: dark ? Brightness.dark : Brightness.light,
            highContrast: contrast,
          ),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: GlassPageScaffold(
                toolbar: GlassToolbar(
                  items: [
                    GlassBarItem(icon: SizedBox(key: Key('icon'))),
                    GlassBarSpacer.flexible(),
                    GlassBarItem(label: Text('Off')),
                    GlassBarSpacer.flexible(),
                    GlassBarItem.prominent(label: Text('Go')),
                  ],
                ),
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        IconTheme.of(tester.element(find.byKey(const Key('icon')))).color,
        isSameColorAs(iconColor),
      );
      expect(_labelColor(tester, 'Off'), isSameColorAs(labelColor));
      expect(_labelColor(tester, 'Go'), isSameColorAs(iconColor));
      final tints = _tints(tester);
      expect(
        tints,
        contains(switch ((dark, contrast)) {
          (false, false) => 0xFFD1D1D6,
          (true, false) => 0xFF3A3A3C,
          (false, true) => 0xFFBCBCC0,
          (true, true) => 0xFF444446,
        }),
      );
      expect(tints, isNot(contains(0xFF0088FF)));
    }
  });

  group('a search field in the toolbar', () {
    Widget page(
      GlassSearchController controller, {
      FocusNode? focus,
      bool bar = false,
      bool item = true,
      String? largeTitle = 'Mail',
    }) => GlassPageScaffold(
      navigationBar: bar
          ? GlassNavigationBar(
              largeTitle: largeTitle == null ? null : Text(largeTitle),
            )
          : null,
      toolbar: GlassToolbar(
        items: [
          GlassBarItem(
            icon: const SizedBox.square(key: Key('first'), dimension: 22),
            onPressed: () {},
          ),
          if (item)
            GlassBarItem.search(
              controller: controller,
              field: GlassSearchField(
                key: const Key('field'),
                controller: controller,
                focusNode: focus,
              ),
            ),
          GlassBarItem(
            icon: const SizedBox.square(key: Key('last'), dimension: 22),
            onPressed: () {},
          ),
        ],
      ),
      child: const SafeArea(child: SizedBox.expand(key: Key('content'))),
    );

    Widget search(
      GlassSearchController controller, {
      double keyboard = 0,
      FocusNode? focus,
      bool bar = false,
      bool item = true,
      String? largeTitle = 'Mail',
      GlassTestKeyboard? keyboardReader,
    }) => _app(
      page(
        controller,
        focus: focus,
        bar: bar,
        item: item,
        largeTitle: largeTitle,
      ),
      keyboard: keyboard,
      keyboardReader: keyboardReader,
    );

    Rect field(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('field')));

    testWidgets('pressed on full glass, it lifts with its glass in every '
        'frame', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(402, 874),
            devicePixelRatio: 3,
            padding: EdgeInsets.only(top: 62, bottom: 34),
            viewPadding: EdgeInsets.only(top: 62, bottom: 34),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassScope(
              renderer: const LiquidGlassRenderer(),
              child: page(controller),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      final press = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('field'))),
      );
      await tester.pumpMotionFrames(20);
      await press.up();
      await tester.pumpMotionFrames(20);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fills the room between the items at rest', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(search(controller));
      // The capsules of the icons around the field, 48 points round.
      final first = tester.getRect(find.byKey(const Key('first'))).inflate(13);
      final last = tester.getRect(find.byKey(const Key('last'))).inflate(13);
      expect(first.left, 28);
      expect(first.height, 48);
      expect(last.right, 402 - 28);
      expect(
        field(tester),
        Rect.fromLTRB(
          first.right + 12,
          874 - 28 - 48,
          last.left - 12,
          874 - 28,
        ),
      );
    });

    testWidgets('focused, it widens and rises above the keyboard; the close '
        'button ends the search', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController(text: 'glass');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      focus.requestFocus();
      await tester.pump();
      final rest = field(tester).left;
      await tester.pump(const Duration(milliseconds: 100));
      expect(field(tester).left, rest);
      await tester.pumpWidget(search(controller, focus: focus, keyboard: 336));
      await tester.settleMotion();
      expect(
        field(tester),
        const Rect.fromLTRB(
          8,
          874 - 336 - 10 - 48,
          402 - 8 - 48 - 12,
          874 - 336 - 10,
        ),
      );
      final close = find.bySemanticsLabel('Close');
      expect(tester.getCenter(close).dx, closeTo(402 - 8 - 24, 0.5));
      await tester.tap(close);
      await tester.pumpWidget(search(controller, focus: focus));
      await tester.pump(const Duration(milliseconds: 100));
      expect(field(tester).bottom, lessThan(874 - 200));
      await tester.settleMotion();
      expect(focus.hasFocus, isFalse);
      expect(controller.text, isEmpty);
      expect(field(tester).left, rest);
    });

    testWidgets('focused as the platform announces the keyboard, it rises '
        'on its own spring straight to 10 points above where the keyboard '
        'comes to rest, ahead of the view inset, and returns straight from '
        'there as the keyboard leaves', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final reader = GlassTestKeyboard();
      final controller = GlassSearchController(text: 'glass');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        search(controller, focus: focus, keyboardReader: reader),
      );
      final rest = field(tester);
      const focused = Rect.fromLTRB(
        8,
        874 - 336 - 10 - 48,
        402 - 8 - 48 - 12,
        874 - 336 - 10,
      );
      // One progress moves the whole frame: the field has come as far up
      // as across in every frame.
      void straight() {
        final now = field(tester);
        expect(
          (rest.bottom - now.bottom) / (rest.bottom - focused.bottom),
          moreOrLessEquals(
            (rest.left - now.left) / (rest.left - focused.left),
            epsilon: 1e-6,
          ),
        );
      }

      focus.requestFocus();
      await tester.pump();
      reader.announce(
        const GlassKeyboard(
          phase: GlassKeyboardPhase.showing,
          restHeight: 336,
          duration: Duration(milliseconds: 250),
        ),
      );
      await tester.pumpWidget(
        search(controller, focus: focus, keyboard: 40, keyboardReader: reader),
      );
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        straight();
      }
      await tester.settleMotion();
      expect(field(tester), focused);

      await tester.tap(find.bySemanticsLabel('Close'));
      reader.announce(
        const GlassKeyboard(
          phase: GlassKeyboardPhase.hiding,
          duration: Duration(milliseconds: 250),
        ),
      );
      await tester.pumpWidget(
        search(controller, focus: focus, keyboardReader: reader),
      );
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        straight();
      }
      await tester.settleMotion();
      expect(field(tester), rest);
    });

    testWidgets('focused, it has the navigation bar rise out of the way with '
        'the page; a cancel stands the bar back at once', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus, bar: true));
      await tester.pump();
      double title() => tester.getRect(find.text('Mail').last).top;
      final rest = title();
      focus.requestFocus();
      await tester.pump();
      await tester.pumpWidget(
        search(controller, focus: focus, keyboard: 336, bar: true),
      );
      await tester.settleMotion();
      expect(title(), lessThan(rest - 90));
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpWidget(search(controller, focus: focus, bar: true));
      expect(title(), rest);
    });

    testWidgets('focused, a large title that leaves the navigation bar '
        'leaves the page where it rose to', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus, bar: true));
      await tester.pump();
      double content() =>
          tester.getTopLeft(find.byKey(const Key('content'))).dy;
      final rest = content();
      focus.requestFocus();
      await tester.pump();
      Future<void> show(String? largeTitle) => tester.pumpWidget(
        search(
          controller,
          focus: focus,
          keyboard: 336,
          bar: true,
          largeTitle: largeTitle,
        ),
      );
      await show('Mail');
      await tester.settleMotion();
      final risen = content();
      expect(risen, lessThan(rest - 90));
      for (final title in [null, 'Mail']) {
        await show(title);
        expect(content(), risen);
      }
    });

    testWidgets('focused, its item taken out of the toolbar lets the '
        'navigation bar back down', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus, bar: true));
      await tester.pump();
      double title() => tester.getRect(find.text('Mail').last).top;
      final rest = title();
      focus.requestFocus();
      await tester.pump();
      await tester.pumpWidget(
        search(controller, focus: focus, keyboard: 336, bar: true),
      );
      await tester.settleMotion();
      expect(title(), lessThan(rest - 90));
      await tester.pumpWidget(
        search(controller, focus: focus, bar: true, item: false),
      );
      await tester.settleMotion();
      expect(find.byKey(const Key('field')), findsNothing);
      expect(title(), rest);
      expect(find.bySemanticsLabel('Close'), findsNothing);
      expect(
        tester.getRect(find.byKey(const Key('first'))).bottom,
        874 - 28 - 13,
      );
    });

    testWidgets('without a keyboard the search starts after 0.3 s anyway', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      focus.requestFocus();
      await tester.pump();
      await tester.settleMotion();
      expect(field(tester).left, 8);
      expect(field(tester).bottom, 874 - 10);
    });

    // [home] in an app whose pages are glass page routes, its bars in the
    // routes' overlay.
    Widget routed(Widget home, {GlobalKey<NavigatorState>? navigator}) =>
        WidgetsApp(
          navigatorKey: navigator,
          color: const Color(0xFF000000),
          pageRouteBuilder: <T>(settings, builder) =>
              GlassPageRoute<T>(builder: builder, settings: settings),
          builder: (context, child) => GlassTestScope(
            child: child!,
          ),
          home: home,
        );

    // The glass of the bar's capsules on the screen.
    List<Rect> capsules(WidgetTester tester) => [
      for (final element in find.byType(GlassSurface).evaluate())
        if ((element.widget as GlassSurface).frame?.value case final frame?
            when frame.rect != null &&
                frame.rect != Rect.zero &&
                frame.opacity > 0)
          frame.rect!.shift(
            (element.renderObject! as RenderBox).localToGlobal(Offset.zero),
          ),
    ];

    // The capsule the field stands on, drawn by the bar: the widest.
    Rect fieldGlass(WidgetTester tester) =>
        capsules(tester).reduce((a, b) => a.width >= b.width ? a : b);

    void onItsGlass(WidgetTester tester) {
      final glass = fieldGlass(tester);
      final now = field(tester);
      expect(glass.left, moreOrLessEquals(now.left, epsilon: 0.01));
      expect(glass.top, moreOrLessEquals(now.top, epsilon: 0.01));
      expect(glass.width, moreOrLessEquals(now.width, epsilon: 0.01));
      expect(glass.height, moreOrLessEquals(now.height, epsilon: 0.01));
    }

    testWidgets('its glass moves with the field in every frame; the close '
        'button comes from the end of the row at rest, and the items come '
        'back from where they would stand over no keyboard', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      onItsGlass(tester);
      focus.requestFocus();
      await tester.pump();
      await tester.pumpWidget(search(controller, focus: focus, keyboard: 336));
      // How far the field has come, 0 at rest and 1 focused: the close
      // button travels with it from the end of the row at rest.
      final close = find.bySemanticsLabel('Close');
      var seen = 0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        onItsGlass(tester);
        // The other items swell and fade where they stand.
        final p = (88 - field(tester).left) / 80;
        final glass = fieldGlass(tester);
        for (final capsule in capsules(tester)) {
          if (capsule == glass) continue;
          final c = capsule.center;
          final stays =
              (c - const Offset(52, 822)).distance < 0.5 ||
              (c - const Offset(350, 822)).distance < 0.5 ||
              (c - Offset(350 + 20 * p, 822 - 318 * p)).distance < 0.5;
          expect(stays, isTrue, reason: '$capsule at $p');
        }
        if (close.evaluate().isEmpty) continue;
        seen++;
        final center = tester.getCenter(close);
        expect(center.dx, moreOrLessEquals(350 + 20 * p, epsilon: 0.5));
        expect(center.dy, moreOrLessEquals(822 - 318 * p, epsilon: 0.5));
      }
      expect(seen, greaterThan(20));
      expect(tester.getCenter(close), const Offset(370, 504));

      // Back, the items travel from where they would stand focused over no
      // keyboard, 8 points from the side and 10 above the bottom.
      await tester.tap(close);
      await tester.pumpWidget(search(controller, focus: focus));
      final first = find.byKey(const Key('first'));
      seen = 0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        onItsGlass(tester);
        // The close button fades where it stood; the items come with
        // their glass.
        final p = (field(tester).left - 8) / 80;
        final glass = fieldGlass(tester);
        for (final capsule in capsules(tester)) {
          if (capsule == glass) continue;
          final c = capsule.center;
          final stays =
              (c - const Offset(370, 504)).distance < 0.5 ||
              (c - Offset(32 + 20 * p, 840 - 18 * p)).distance < 0.5 ||
              (c - Offset(370 - 20 * p, 840 - 18 * p)).distance < 0.5;
          expect(stays, isTrue, reason: '$capsule at $p');
        }
        if (first.evaluate().isEmpty) continue;
        seen++;
        final center = tester.getCenter(first);
        expect(center.dx, moreOrLessEquals(32 + 20 * p, epsilon: 0.5));
        expect(center.dy, moreOrLessEquals(840 - 18 * p, epsilon: 0.5));
      }
      expect(seen, greaterThan(20));
      expect(tester.getCenter(first), const Offset(52, 822));
    });

    testWidgets('under Reduce Motion the close button and the items come '
        'with their glass in every frame', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      Widget reduced({double keyboard = 0}) => MotionTraitsOverride(
        reduceMotion: true,
        child: search(controller, focus: focus, keyboard: keyboard),
      );
      // Every capsule but the field's carries an item's content, centre on
      // centre, and [item] stands on one.
      final close = find.bySemanticsLabel('Close');
      final first = find.byKey(const Key('first'));
      final last = find.byKey(const Key('last'));
      var seen = 0;
      void onGlass(Finder item) {
        final items = [
          for (final finder in [find.byType(GlassCloseIcon), first, last])
            for (final element in finder.evaluate())
              tester.getCenter(find.byElementPredicate((e) => e == element)),
        ];
        final glass = fieldGlass(tester);
        for (final capsule in capsules(tester)) {
          if (capsule == glass) continue;
          expect(
            items.any((c) => (c - capsule.center).distance < 0.5),
            isTrue,
            reason: '$capsule over $items',
          );
        }
        if (item.evaluate().isEmpty) return;
        final center = tester.getCenter(item);
        if (capsules(tester).any((c) => (c.center - center).distance < 0.5)) {
          seen++;
        }
      }

      await tester.pumpWidget(reduced());
      focus.requestFocus();
      await tester.pump();
      await tester.pumpWidget(reduced(keyboard: 336));
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        onItsGlass(tester);
        onGlass(close);
      }
      expect(seen, greaterThan(20));
      expect(tester.getCenter(close), const Offset(370, 504));

      await tester.tap(close);
      await tester.pumpWidget(reduced());
      seen = 0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        onItsGlass(tester);
        onGlass(first);
      }
      expect(seen, greaterThan(20));
      expect(tester.getCenter(first), const Offset(52, 822));
    });

    testWidgets('where the keyboard is not announced, the focused field '
        'follows its height frame by frame, up and back down', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      focus.requestFocus();
      await tester.pump();
      Future<void> ramp(double from, double to) async {
        for (var i = 1; i <= 15; i++) {
          final k = from + (to - from) * i / 15;
          await tester.pumpWidget(
            search(controller, focus: focus, keyboard: k),
          );
          onItsGlass(tester);
          await tester.pump(glassPumpStep);
          onItsGlass(tester);
        }
        await tester.settleMotion();
        onItsGlass(tester);
      }

      await ramp(0, 336);
      expect(field(tester).left, 8);
      expect(field(tester).bottom, 874 - 336 - 10);
      await ramp(336, 120);
      expect(field(tester).bottom, 874 - 120 - 10);
      await ramp(120, 0);
      expect(field(tester).left, 8);
      expect(field(tester).bottom, 874 - 10);
    });

    testWidgets('in a glass page route the field follows a keyboard that is '
        'not announced on its glass, frame by frame', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(routed(page(controller, focus: focus)));
      focus.requestFocus();
      await tester.pump();
      Future<void> ramp(double from, double to) async {
        for (var i = 1; i <= 15; i++) {
          final k = from + (to - from) * i / 15;
          tester.view.viewInsets = FakeViewPadding(bottom: k * 3);
          await tester.pump(glassPumpStep);
          onItsGlass(tester);
        }
        await tester.settleMotion();
        onItsGlass(tester);
      }

      await ramp(0, 336);
      expect(field(tester).bottom, 874 - 336 - 10);
      await ramp(336, 0);
      expect(field(tester).bottom, 874 - 10);
    });

    testWidgets('with flexible space around it, focused it still stands 8 '
        'points from the sides beside its close button', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _app(
          GlassPageScaffold(
            toolbar: GlassToolbar(
              items: [
                GlassBarItem(
                  icon: const SizedBox.square(dimension: 22),
                  onPressed: () {},
                ),
                const GlassBarSpacer.flexible(),
                GlassBarItem.search(
                  controller: controller,
                  field: GlassSearchField(
                    key: const Key('field'),
                    controller: controller,
                    focusNode: focus,
                  ),
                ),
                const GlassBarSpacer.flexible(),
                GlassBarItem(
                  icon: const SizedBox.square(dimension: 22),
                  onPressed: () {},
                ),
              ],
            ),
            child: const SizedBox.expand(),
          ),
          keyboard: 336,
        ),
      );
      focus.requestFocus();
      await tester.pump();
      await tester.settleMotion();
      expect(
        field(tester),
        const Rect.fromLTRB(
          8,
          874 - 336 - 10 - 48,
          402 - 8 - 48 - 12,
          874 - 336 - 10,
        ),
      );
    });

    testWidgets('a push between pages carries the field in the one bar '
        'like any item, and a pop brings it back on its glass', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      final controller = GlassSearchController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(routed(page(controller), navigator: navigator));
      await tester.settleMotion();
      final rest = field(tester);
      final toolbars = find.byWidgetPredicate(
        (widget) =>
            widget is GlassBarView && widget.kind == GlassBarKind.toolbar,
      );
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => GlassPageScaffold(
              toolbar: GlassToolbar(
                items: [
                  GlassBarItem(
                    icon: const SizedBox.square(
                      key: Key('next'),
                      dimension: 22,
                    ),
                    onPressed: () {},
                  ),
                ],
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpMotionFrames(6);
      // Mid-push the field and the next page's item are items of one bar.
      expect(toolbars, findsOneWidget);
      for (final key in ['field', 'next']) {
        expect(
          find.descendant(of: toolbars, matching: find.byKey(Key(key))),
          findsOneWidget,
          reason: key,
        );
      }
      await tester.settleMotion();
      expect(find.byKey(const Key('field')).hitTestable(), findsNothing);
      navigator.currentState!.pop();
      await tester.settleMotion();
      expect(field(tester), rest);
      onItsGlass(tester);
    });

    // From the frame after a page over the search's page goes, through
    // [frames] more: the search stands as it was left, the field heading to
    // its focused place, the items it hides never built and the navigation
    // bar never back down; its close button there from the first frame, or
    // from where it shows as items come back on a tab's change ([closeLate]),
    // and from then on; then the field stands focused over no keyboard, and
    // its close button ends the search, the navigation bar back at [rest].
    Future<void> keptOpen(
      WidgetTester tester,
      GlassSearchController controller, {
      required double rest,
      required double risen,
      bool closeLate = false,
      int frames = 60,
    }) async {
      double title() => tester.getRect(find.text('Mail').last).top;
      var closed = !closeLate;
      for (var i = 0; i <= frames; i++) {
        final close = find.bySemanticsLabel('Close').evaluate().length;
        closed = closed || close == 1;
        expect(close, closed ? 1 : 0, reason: '$i');
        expect(
          field(tester).center.dx,
          moreOrLessEquals((8 + 334) / 2, epsilon: 1),
          reason: '$i',
        );
        expect(find.byKey(const Key('first')), findsNothing, reason: '$i');
        expect(find.byKey(const Key('last')), findsNothing, reason: '$i');
        expect(title(), moreOrLessEquals(risen, epsilon: 0.5), reason: '$i');
        await tester.pump(glassPumpStep);
      }
      expect(controller.isOpen, isTrue);
      expect(controller.text, 'milk');
      expect(field(tester).left, 8);
      expect(field(tester).bottom, 874 - 10);
      expect(find.bySemanticsLabel('Close').hitTestable(), findsOneWidget);
      onItsGlass(tester);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.settleMotion();
      expect(controller.isOpen, isFalse);
      expect(controller.text, isEmpty);
      expect(find.byKey(const Key('first')), findsOneWidget);
      expect(title(), rest);
    }

    testWidgets('a page pushed over a focused search and popped finds the '
        'search as it was left from the first frame, with no turn again', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        routed(page(controller, focus: focus, bar: true), navigator: navigator),
      );
      final rest = tester.getRect(find.text('Mail').last).top;
      focus.requestFocus();
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
      await tester.settleMotion();
      controller.text = 'milk';
      await tester.pump();
      expect(field(tester).bottom, 874 - 336 - 10);
      final risen = tester.getRect(find.text('Mail').last).top;
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => GlassPageScaffold(
              toolbar: GlassToolbar(
                items: [
                  GlassBarItem(
                    icon: const SizedBox.square(dimension: 22),
                    onPressed: () {},
                  ),
                ],
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      tester.view.resetViewInsets();
      await tester.settleMotion();
      expect(
        tester.getRect(find.text('Mail', skipOffstage: false).last).top,
        risen,
        reason: "the page under the push keeps its search's lift",
      );
      navigator.currentState!.pop();
      await tester.pump();
      await keptOpen(tester, controller, rest: rest, risen: risen);
    });

    testWidgets('a search closed by its controller under a push stands at '
        'rest from the first frame of the pop', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final navigator = GlobalKey<NavigatorState>();
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        routed(page(controller, focus: focus, bar: true), navigator: navigator),
      );
      final rest = field(tester);
      final title = tester.getRect(find.text('Mail').last).top;
      focus.requestFocus();
      await tester.pump();
      await tester.settleMotion();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            builder: (_) => const GlassPageScaffold(child: SizedBox.expand()),
          ),
        ),
      );
      await tester.settleMotion();
      controller.closeView();
      await tester.settleMotion();
      navigator.currentState!.pop();
      await tester.pump();
      for (var i = 0; i <= 60; i++) {
        expect(find.bySemanticsLabel('Close'), findsNothing, reason: '$i');
        expect(find.byKey(const Key('first')), findsOneWidget, reason: '$i');
        await tester.pump(glassPumpStep);
      }
      expect(field(tester), rest);
      expect(tester.getRect(find.text('Mail').last).top, title);
    });

    testWidgets('a tab left with its search focused and chosen again brings '
        'it back open, the field heading to its focused place from the first '
        'frame and its close button coming in with the items', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      final tabs = GlassTabController();
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(tabs.dispose);
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _app(
          GlassTabScaffold(
            controller: tabs,
            tabs: [
              GlassTab(
                id: 'one',
                icon: const SizedBox.square(dimension: 24),
                label: const Text('One'),
                builder: (context) => page(controller, focus: focus, bar: true),
              ),
              GlassTab(
                id: 'two',
                icon: const SizedBox.square(dimension: 24),
                label: const Text('Two'),
                builder: (context) => const GlassPageScaffold(
                  child: SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.settleMotion();
      final rest = tester.getRect(find.text('Mail').last).top;
      focus.requestFocus();
      await tester.pump();
      await tester.settleMotion();
      controller.text = 'milk';
      await tester.pump();
      expect(field(tester).left, 8);
      final risen = tester.getRect(find.text('Mail').last).top;
      tabs.selectedTab = 'two';
      await tester.settleMotion();
      tabs.selectedTab = 'one';
      await tester.pump();
      await keptOpen(
        tester,
        controller,
        rest: rest,
        risen: risen,
        closeLate: true,
      );
    });

    testWidgets('in a sheet, focused, it stands above the keyboard inside '
        "the sheet, and the sheet's content above it still takes taps", (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      late BuildContext context;
      var taps = 0;
      await tester.pumpWidget(
        routed(
          Builder(
            builder: (inner) {
              context = inner;
              return const GlassPageScaffold(child: SizedBox.expand());
            },
          ),
        ),
      );
      showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.medium],
        builder: (_) => GlassPageScaffold(
          toolbar: GlassToolbar(
            items: [
              GlassBarItem(
                icon: const SizedBox.square(key: Key('first'), dimension: 22),
                onPressed: () {},
              ),
              GlassBarItem.search(
                controller: controller,
                field: GlassSearchField(
                  key: const Key('field'),
                  controller: controller,
                  focusNode: focus,
                ),
              ),
            ],
          ),
          child: Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox(
                key: Key('content'),
                width: 100,
                height: 40,
              ),
            ),
          ),
        ),
      ).ignore();
      await tester.settleMotion();
      final content = find.byKey(const Key('content'));
      await tester.tap(content);
      expect(taps, 1);
      focus.requestFocus();
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
      await tester.settleMotion();
      final sheet = tester.getRect(find.byType(GlassPageScaffold).last);
      final close = tester.getRect(find.bySemanticsLabel('Close'));
      expect(find.byKey(const Key('first')), findsNothing);
      expect(field(tester).bottom, lessThan(874 - 336));
      expect(field(tester).bottom, greaterThan(874 - 336 - 12));
      expect(field(tester).left, greaterThan(sheet.left));
      expect(close.right, lessThan(sheet.right));
      expect(tester.getRect(content).bottom, lessThan(field(tester).top));
      await tester.tap(content);
      expect(taps, 2);
      tester.view.resetViewInsets();
    });

    testWidgets('the items beside it keep their menus, badges, selection '
        'and fixed spacers', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      addTearDown(controller.dispose);
      final states = WidgetStatesController();
      addTearDown(states.dispose);
      await tester.pumpWidget(
        routed(
          GlassPageScaffold(
            toolbar: GlassToolbar(
              items: [
                const GlassBarItem(
                  icon: SizedBox.square(key: Key('menu'), dimension: 22),
                  semanticLabel: 'Sort',
                  menuChildren: [GlassMenuItem(title: 'Newest')],
                ),
                const GlassBarSpacer.fixed(20),
                GlassBarItem.search(
                  controller: controller,
                  field: GlassSearchField(
                    key: const Key('field'),
                    controller: controller,
                  ),
                ),
                GlassBarItem(
                  icon: const SizedBox.square(dimension: 22),
                  badge: const Text('3'),
                  selected: true,
                  statesController: states,
                  onPressed: () {},
                ),
              ],
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.settleMotion();
      expect(states.value, {WidgetState.selected});
      final menu = tester.getRect(find.byKey(const Key('menu'))).inflate(13);
      expect(field(tester).left, menu.right + 12 + 20);
      expect(find.text('3'), findsOneWidget);
      await tester.tap(find.byKey(const Key('menu')));
      await tester.settleMotion();
      expect(find.text('Newest'), findsOneWidget);
    });

    testWidgets('in a window compact in height its field and capsule are 44 '
        'points tall', (tester) async {
      GlassTestWindows.iPhoneLandscape.apply(tester);
      final controller = GlassSearchController();
      addTearDown(controller.dispose);
      const padding = EdgeInsets.only(left: 62, right: 62, bottom: 21);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(874, 402),
            devicePixelRatio: 3,
            padding: padding,
            viewPadding: padding,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassTestScope(
              child: page(controller),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      expect(field(tester).height, 44);
      expect(fieldGlass(tester), field(tester));
    });

    testWidgets('a touch lifts the capsule the field stands on and a tap '
        'focuses it; the field keeps its element and its focus as the bar '
        'turns', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      await tester.settleMotion();
      final rest = fieldGlass(tester);
      final element = find.byKey(const Key('field')).evaluate().single;
      final touch = await tester.startGesture(rest.center);
      await tester.pumpMotionFrames(60);
      final lifted = [
        for (final surface in tester.widgetList<GlassSurface>(
          find.byType(GlassSurface),
        ))
          if (surface.frame?.value case final frame?
              when (frame.rect?.width ?? 0) >= rest.width)
            frame,
      ].single;
      expect(lifted.scaleX, greaterThan(1));
      // The field draws no glass of its own and its own lift stays off: it
      // wears the bar's glass.
      final own = [
        for (final surface in tester.widgetList<GlassSurface>(
          find.descendant(
            of: find.byKey(const Key('field')),
            matching: find.byType(GlassSurface),
          ),
        ))
          surface.frame!.value,
      ];
      expect(own, isNotEmpty);
      for (final frame in own) {
        expect(frame.opacity, 0);
        expect(frame.scaleX, 1);
      }
      await touch.up();
      await tester.settleMotion();
      expect(fieldGlass(tester), rest);
      await tester.tapAt(rest.center);
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      await tester.pumpWidget(search(controller, focus: focus, keyboard: 336));
      await tester.settleMotion();
      expect(field(tester).left, 8);
      expect(find.byKey(const Key('field')).evaluate().single, same(element));
      expect(focus.hasFocus, isTrue);
    });

    for (final inRoute in [false, true]) {
      testWidgets('focused, the page under the bar still takes taps above the '
          'field${inRoute ? ', in a glass page route' : ''}', (tester) async {
        GlassTestWindows.iPhone.apply(tester);
        final controller = GlassSearchController();
        final focus = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focus.dispose);
        var taps = 0;
        final home = GlassPageScaffold(
          toolbar: GlassToolbar(
            items: [
              GlassBarItem.search(
                controller: controller,
                field: GlassSearchField(
                  key: const Key('field'),
                  controller: controller,
                  focusNode: focus,
                ),
              ),
            ],
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox.expand(),
          ),
        );
        if (inRoute) {
          await tester.pumpWidget(routed(home));
          focus.requestFocus();
          await tester.pump();
          tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
          addTearDown(tester.view.resetViewInsets);
        } else {
          await tester.pumpWidget(_app(home));
          focus.requestFocus();
          await tester.pump();
          await tester.pumpWidget(_app(home, keyboard: 336));
        }
        await tester.settleMotion();
        expect(field(tester).bottom, 874 - 336 - 10);
        await tester.tapAt(const Offset(200, 300));
        expect(taps, 1);
      });
    }

    testWidgets('cancelled as an unannounced keyboard drops, its glass stays '
        'with the field in every frame', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      final rest = field(tester);
      focus.requestFocus();
      await tester.pump();
      for (var i = 1; i <= 15; i++) {
        await tester.pumpWidget(
          search(controller, focus: focus, keyboard: 336 * i / 15),
        );
        await tester.pump(glassPumpStep);
      }
      await tester.settleMotion();
      expect(field(tester).bottom, 874 - 336 - 10);
      await tester.tap(find.bySemanticsLabel('Close'));
      for (var i = 14; i >= 0; i--) {
        await tester.pumpWidget(
          search(controller, focus: focus, keyboard: 336 * i / 15),
        );
        onItsGlass(tester);
        await tester.pump(glassPumpStep);
        onItsGlass(tester);
      }
      await tester.settleMotion();
      onItsGlass(tester);
      expect(field(tester), rest);
    });

    testWidgets('its controller opens the search without the focus, and '
        'closing it ends the search and clears the query', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController(text: 'glass');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      final rest = field(tester);
      expect(find.bySemanticsLabel('Close').hitTestable(), findsNothing);
      controller.openView();
      await tester.pump();
      await tester.settleMotion();
      expect(focus.hasFocus, isFalse);
      expect(field(tester).left, 8);
      expect(field(tester).bottom, 874 - 10);
      expect(find.bySemanticsLabel('Close').hitTestable(), findsOneWidget);
      controller.closeView();
      await tester.pump();
      await tester.settleMotion();
      expect(controller.isOpen, isFalse);
      expect(controller.text, isEmpty);
      expect(field(tester), rest);
      expect(find.bySemanticsLabel('Close').hitTestable(), findsNothing);
    });

    testWidgets('its controller hears a focus open the search and the close '
        'button end it', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      expect(controller.isOpen, isFalse);
      focus.requestFocus();
      await tester.pump();
      expect(controller.isOpen, isTrue);
      await tester.settleMotion();
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      expect(controller.isOpen, isFalse);
      expect(focus.hasFocus, isFalse);
      await tester.settleMotion();
      expect(controller.isOpen, isFalse);
    });

    testWidgets('a controller open at mount opens the search', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController()..openView();
      addTearDown(controller.dispose);
      await tester.pumpWidget(search(controller));
      await tester.settleMotion();
      expect(controller.isOpen, isTrue);
      expect(field(tester).left, 8);
      expect(find.bySemanticsLabel('Close').hitTestable(), findsOneWidget);
    });

    testWidgets('a controller swapped in opens or closes the search as it '
        'stands', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final closed = GlassSearchController();
      final open = GlassSearchController()..openView();
      addTearDown(closed.dispose);
      addTearDown(open.dispose);
      await tester.pumpWidget(search(closed));
      final rest = field(tester);
      await tester.pumpWidget(search(open));
      await tester.settleMotion();
      expect(field(tester).left, 8);
      await tester.pumpWidget(search(closed));
      await tester.settleMotion();
      expect(field(tester), rest);
      expect(open.isOpen, isTrue);
    });

    testWidgets('closing the controller ends a focused search: the field '
        'lets the focus go and the query clears', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassSearchController(text: 'glass');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(search(controller, focus: focus));
      final rest = field(tester);
      focus.requestFocus();
      await tester.pump();
      await tester.pumpWidget(search(controller, focus: focus, keyboard: 336));
      await tester.settleMotion();
      controller.closeView();
      await tester.pumpWidget(search(controller, focus: focus));
      await tester.settleMotion();
      expect(focus.hasFocus, isFalse);
      expect(controller.text, isEmpty);
      expect(field(tester), rest);
    });

    testWidgets('a search item asserts on a field of another controller, a '
        'second search item, a search field in a custom item and a search '
        'item in a navigation bar', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final a = GlassSearchController();
      final b = GlassSearchController();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      Future<void> asserts(GlassPageScaffold page) async {
        await tester.pumpWidget(_app(page));
        expect(tester.takeException(), isA<AssertionError>());
      }

      await asserts(
        GlassPageScaffold(
          toolbar: GlassToolbar(
            items: [
              GlassBarItem.search(
                controller: a,
                field: GlassSearchField(controller: b),
              ),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      );
      await asserts(
        GlassPageScaffold(
          toolbar: GlassToolbar(
            items: [
              GlassBarItem.search(controller: a),
              GlassBarItem.search(controller: b),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      );
      await asserts(
        GlassPageScaffold(
          toolbar: GlassToolbar(
            items: [
              GlassBarItem.custom(child: GlassSearchField(controller: a)),
            ],
          ),
          child: const SizedBox.expand(),
        ),
      );
      await asserts(
        GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: const Text('Mail'),
            trailing: [GlassBarItem.search(controller: a)],
          ),
          child: const SizedBox.expand(),
        ),
      );
    });
  });

  testWidgets('a toolbar that gets more items than fit turns into them on its '
      'springs', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget page(int count) => _app(
      GlassPageScaffold(
        toolbar: GlassToolbar(
          items: [
            for (var i = 0; i < count; i++)
              GlassBarItem(
                key: ValueKey(i),
                icon: const SizedBox.square(dimension: 22),
                semanticLabel: '$i',
                onPressed: () {},
              ),
          ],
        ),
        child: const SizedBox.expand(),
      ),
    );
    Rect glass() => tester
        .probeGlassContainer()
        .unions
        .where((union) => union.isShown)
        .map((union) => union.rect)
        .reduce((a, b) => a.expandToInclude(b));

    await tester.pumpWidget(page(2));
    await tester.settleMotion();
    final before = glass();
    await tester.pumpWidget(page(14));
    final widths = <double>[];
    for (var i = 0; i < 4; i++) {
      widths.add(glass().width);
      await tester.pump(glassPumpStep);
    }
    await tester.settleMotion();
    expect(find.bySemanticsLabel('More'), findsOneWidget);
    final rest = glass().width;
    expect(widths.first, lessThan((before.width + rest) / 2));
    expect(widths.last, lessThan(rest - 20));
  });
}
