import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bar_items.dart';

Widget _app(Widget child, {GlassThemeData theme = const GlassThemeData()}) =>
    MediaQuery(
      data: MediaQueryData(
        size: GlassTestWindows.iPhone.size,
        devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
        padding: GlassTestWindows.iPhone.padding,
        viewPadding: GlassTestWindows.iPhone.padding,
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          theme: theme,
          child: child,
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

// Two icons share a capsule: its padding at each end, two buttons as wide
// as a lone icon's, and the gap between them.
Size _twoIcons(GlassBarMetrics metrics) => Size(
  2 * metrics.capsulePadding + 2 * metrics.minButtonWidth + metrics.buttonGap,
  metrics.capsuleHeight,
);

void main() {
  testWidgets("a navigation bar's capsules and buttons follow the theme's "
      "metrics; without them the window picks iOS 27's", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final custom = GlassBarMetrics.navigation.copyWith(
      capsuleHeight: 40,
      buttonHeight: 32,
      buttonGap: 10,
      iconPadding: 4,
    );
    Widget page(GlassThemeData theme) => _app(
      GlassPageScaffold(
        navigationBar: GlassNavigationBar(
          title: const Text('Title'),
          trailing: [barIcon('a'), barIcon('b')],
        ),
        child: const SizedBox.expand(),
      ),
      theme: theme,
    );

    await tester.pumpWidget(page(const GlassThemeData()));
    await tester.settleMotion();
    expect(
      _capsules(tester).single.size,
      _twoIcons(GlassBarMetrics.navigation),
    );

    await tester.pumpWidget(
      page(
        GlassThemeData(styles: [GlassNavigationBarStyle(metrics: custom)]),
      ),
    );
    await tester.settleMotion();
    expect(_capsules(tester).single.size, _twoIcons(custom));
    expect(_twoIcons(custom), const Size(78, 40));
    final title = tester.getCenter(find.text('Title')).dy;
    final rowTop = tester.getTopLeft(find.byType(GlassNavigationBar)).dy;
    expect(title - rowTop, moreOrLessEquals(20, epsilon: 0.5));
  });

  testWidgets("at AX3 a bar's item labels and inline title stop at their "
      'extra extra large size, 21 points', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: GlassTestWindows.iPhone.size,
          devicePixelRatio: GlassTestWindows.iPhone.devicePixelRatio,
          padding: GlassTestWindows.iPhone.padding,
          viewPadding: GlassTestWindows.iPhone.padding,
          textScaler: const TextScaler.linear(40 / 17),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: GlassTestScope(
            child: GlassPageScaffold(
              navigationBar: GlassNavigationBar(
                title: const Text('Title'),
                trailing: [
                  GlassBarItem(label: const Text('Done'), onPressed: () {}),
                ],
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    double drawn(String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      return paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
    }

    expect(drawn('Done'), moreOrLessEquals(21, epsilon: 0.01));
    expect(drawn('Title'), moreOrLessEquals(21, epsilon: 0.01));
  });

  testWidgets("a toolbar's buttons follow the theme's metrics, and the "
      'toolbar is as tall as their capsules', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget page(GlassThemeData theme) => _app(
      GlassPageScaffold(
        toolbar: GlassToolbar(items: [barIcon('a'), barIcon('b')]),
        child: const SizedBox.expand(),
      ),
      theme: theme,
    );
    await tester.pumpWidget(page(const GlassThemeData()));
    await tester.settleMotion();
    expect(_capsules(tester).single.size, _twoIcons(GlassBarMetrics.toolbar));

    final custom = GlassBarMetrics.toolbar.copyWith(
      buttonHeight: 40,
      capsulePadding: 2,
      buttonGap: 20,
      iconPadding: 10,
    );
    await tester.pumpWidget(
      page(GlassThemeData(styles: [GlassToolbarStyle(metrics: custom)])),
    );
    await tester.settleMotion();
    expect(_capsules(tester).single.size, _twoIcons(custom));
    expect(
      GlassToolbar.metricsOf(tester.element(find.byType(GlassToolbar))),
      custom,
    );

    late BuildContext tall;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            tall = context;
            return const SizedBox.expand();
          },
        ),
        theme: GlassThemeData(
          styles: [
            GlassToolbarStyle(
              metrics: GlassBarMetrics.toolbar.copyWith(capsuleHeight: 52),
            ),
          ],
        ),
      ),
    );
    await tester.settleMotion();
    expect(GlassToolbar.heightOf(tall), 52);
  });

  testWidgets("a floating tab bar lays itself and the page out by its own "
      "style's metrics, and its lens rests on their buttons and lifts over "
      "them as iOS's does", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final custom = GlassTabBarMetrics.compact.copyWith(
      height: 70,
      bottomInset: 30,
    );
    expect(custom.buttonHeight, 62);
    GlassSelectorDetails? details;
    double? bottom;
    var selected = 0;
    Widget bar(GlassTabBarStyle? style) => _app(
      StatefulBuilder(
        builder: (context, setState) => GlassFloatingTabBar(
          tabBar: GlassTabBar(
            destinations: [
              for (var i = 0; i < 3; i++)
                GlassTabDestination(
                  icon: const SizedBox.square(dimension: 24),
                  label: Text('Tab $i'),
                ),
            ],
            selectedIndex: selected,
            onDestinationSelected: (index) => setState(() => selected = index),
            style: style,
          ),
          child: Builder(
            builder: (context) {
              bottom = MediaQuery.paddingOf(context).bottom;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
      theme: GlassThemeData(
        styles: [
          GlassTabBarStyle(
            builder: (context, given) {
              details = given;
              return given.items();
            },
          ),
        ],
      ),
    );

    Future<double> liftedLens() async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Tab 1')),
      );
      await tester.pumpMotionFrames(30);
      final height = details!.lens.value.rect!.height;
      await gesture.cancel();
      await tester.settleMotion();
      return height;
    }

    await tester.pumpWidget(bar(null));
    await tester.settleMotion();
    expect(bottom, 21 + 62);
    expect(tester.getRect(find.byType(RawGlassSelector)).bottom, 874 - 21);
    final iosLift = await liftedLens();
    expect(iosLift, greaterThan(54));

    selected = 0;
    await tester.pumpWidget(bar(GlassTabBar.styleFrom(metrics: custom)));
    await tester.settleMotion();
    expect(bottom, 30 + 70);
    final rect = tester.getRect(find.byType(RawGlassSelector));
    expect(rect.height, 70);
    expect(rect.bottom, 874 - 30);
    expect(details!.lens.value.rect!.height, 62);
    expect(
      await liftedLens() - 62,
      moreOrLessEquals(iosLift - 54, epsilon: 1),
      reason: "the lens lifts by iOS's points over its button, at any size",
    );

    await tester.tap(find.text('Tab 2'));
    await tester.settleMotion();
    expect(selected, 2);
    expect(details!.lens.value.rect!.height, 62);
    expect(details!.lens.value.rect!.right, lessThanOrEqualTo(rect.width));
  });

  test('bar metrics copy, lerp and compare every field by name, and the '
      "title item's least width defaults to the bar's", () {
    const a = GlassBarMetrics.navigation;
    const b = GlassBarMetrics(
      capsuleHeight: 50,
      buttonHeight: 40,
      capsulePadding: 6,
      buttonGap: 20,
      labelPadding: 14,
      iconPadding: 9,
      iconSize: 24,
      groupGap: 14,
      backChevronInset: 14,
      backChevronWidth: 18,
      backChevronGap: 8,
      backTrailingPadding: 19,
      selectedIndicatorOutset: 9,
      selectedIndicatorHeight: 39,
      badgeOffset: Offset(5, 4.5),
      titleItemMinWidth: 95,
    );
    final fields =
        <
          String,
          (
            Object Function(GlassBarMetrics m),
            GlassBarMetrics Function(GlassBarMetrics from),
          )
        >{
          'capsuleHeight': (
            (m) => m.capsuleHeight,
            (f) => a.copyWith(capsuleHeight: f.capsuleHeight),
          ),
          'buttonHeight': (
            (m) => m.buttonHeight,
            (f) => a.copyWith(buttonHeight: f.buttonHeight),
          ),
          'capsulePadding': (
            (m) => m.capsulePadding,
            (f) => a.copyWith(capsulePadding: f.capsulePadding),
          ),
          'buttonGap': (
            (m) => m.buttonGap,
            (f) => a.copyWith(buttonGap: f.buttonGap),
          ),
          'labelPadding': (
            (m) => m.labelPadding,
            (f) => a.copyWith(labelPadding: f.labelPadding),
          ),
          'iconPadding': (
            (m) => m.iconPadding,
            (f) => a.copyWith(iconPadding: f.iconPadding),
          ),
          'iconSize': (
            (m) => m.iconSize,
            (f) => a.copyWith(iconSize: f.iconSize),
          ),
          'groupGap': (
            (m) => m.groupGap,
            (f) => a.copyWith(groupGap: f.groupGap),
          ),
          'backChevronInset': (
            (m) => m.backChevronInset,
            (f) => a.copyWith(backChevronInset: f.backChevronInset),
          ),
          'backChevronWidth': (
            (m) => m.backChevronWidth,
            (f) => a.copyWith(backChevronWidth: f.backChevronWidth),
          ),
          'backChevronGap': (
            (m) => m.backChevronGap,
            (f) => a.copyWith(backChevronGap: f.backChevronGap),
          ),
          'backTrailingPadding': (
            (m) => m.backTrailingPadding,
            (f) => a.copyWith(backTrailingPadding: f.backTrailingPadding),
          ),
          'loneIconHugsGlyph': (
            (m) => m.loneIconHugsGlyph,
            (f) => a.copyWith(loneIconHugsGlyph: f.loneIconHugsGlyph),
          ),
          'selectedIndicatorOutset': (
            (m) => m.selectedIndicatorOutset,
            (f) =>
                a.copyWith(selectedIndicatorOutset: f.selectedIndicatorOutset),
          ),
          'selectedIndicatorHeight': (
            (m) => m.selectedIndicatorHeight,
            (f) =>
                a.copyWith(selectedIndicatorHeight: f.selectedIndicatorHeight),
          ),
          'badgeOffset': (
            (m) => m.badgeOffset,
            (f) => a.copyWith(badgeOffset: f.badgeOffset),
          ),
          'titleItemMinWidth': (
            (m) => m.titleItemMinWidth,
            (f) => a.copyWith(titleItemMinWidth: f.titleItemMinWidth),
          ),
        };
    expect(fields, hasLength(17));
    final quarter = GlassBarMetrics.lerp(a, b, 0.25)!;
    final threeQuarters = GlassBarMetrics.lerp(a, b, 0.75)!;
    for (final MapEntry(key: name, value: (get, copy)) in fields.entries) {
      expect(get(b), isNot(get(a)), reason: name);
      final one = copy(b);
      for (final MapEntry(key: other, value: (otherGet, _)) in fields.entries) {
        expect(
          otherGet(one),
          other == name ? get(b) : otherGet(a),
          reason: '$name copied, $other read',
        );
      }
      expect(one, isNot(a), reason: name);
      expect(one.hashCode, isNot(a.hashCode), reason: name);
      expect(copy(a), a, reason: name);
      expect(copy(a).hashCode, a.hashCode, reason: name);
      switch ((get(a), get(b))) {
        case (final double start, final double end):
          expect(
            get(quarter),
            moreOrLessEquals(start + (end - start) / 4),
            reason: name,
          );
        case (final Offset start, final Offset end):
          expect(get(quarter), Offset.lerp(start, end, 0.25), reason: name);
        case (final bool start, final bool end):
          expect(get(quarter), start, reason: name);
          expect(get(threeQuarters), end, reason: name);
        default:
          fail('$name: no lerp rule for ${get(a).runtimeType}');
      }
    }
    expect(a.titleItemMinWidth, glassBarTitleMinWidth);
  });

  test('halfway to the tall navigation metrics a capsule is 46 tall with an '
      'icon padding of 8; tab bar metrics copy and lerp by value, and a '
      "navigation bar's style lerps its metrics", () {
    final half = GlassBarMetrics.lerp(
      GlassBarMetrics.navigation,
      GlassBarMetrics.tallNavigation,
      0.5,
    )!;
    expect(half.capsuleHeight, 46);
    expect(half.iconPadding, 8);
    expect(GlassTabBarMetrics.compact.copyWith(), GlassTabBarMetrics.compact);
    final tabs = GlassTabBarMetrics.lerp(
      GlassTabBarMetrics.compact,
      GlassTabBarMetrics.wide,
      0.25,
    )!;
    expect(tabs.height, 57.5);
    expect(tabs.titlesBeside, isFalse);
    expect(tabs.hostedMaximum, isNull);
    expect(tabs.searchFieldHeight, 47);
    const style = GlassNavigationBarStyle(metrics: GlassBarMetrics.navigation);
    expect(
      style
          .lerp(
            const GlassNavigationBarStyle(
              metrics: GlassBarMetrics.tallNavigation,
            ),
            1,
          )
          .metrics,
      GlassBarMetrics.tallNavigation,
    );
  });
}
