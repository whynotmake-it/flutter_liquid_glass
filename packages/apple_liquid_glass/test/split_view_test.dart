import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass/src/widgets/controls/chevron.dart'
    show GlassChevronPainter;
import 'package:apple_liquid_glass/src/widgets/navigation/sidebar_glyph.dart'
    show GlassSidebarGlyph;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The test window is a tablet's, regular across: its bar items stand 10
// points in from each column's sides, as an iPad's (iOS 27.2 simulator,
// iPad Pro 11 inch: the split's sidebar button glass at 266 at the end of a
// 320 point column, at 290 past a 280 point tab sidebar).
const double _side = 10;

// The sidebar glyph, 25 points wide, centers in its round 44 point capsule,
// as a lone icon's capsule is round whatever its glyph (the split's sidebar
// button: a 36 point button in a 44 point circle on the iPad).
const double _glyphInset = (44 - 25) / 2;

Widget _page(String title, {List<GlassBarEntry> leading = const []}) =>
    GlassPageScaffold(
      navigationBar: GlassNavigationBar(title: Text(title), leading: leading),
      child: SizedBox.expand(key: Key(title)),
    );

// A primary column a hand drags down to 200, below UIKit's 280.
const _from200 = GlassWidthRange(minimum: 200, preferred: 320, maximum: 400);

Widget _split({
  GlassSplitViewController? controller,
  GlassSplitViewMode? mode,
  GlassWidthRange primaryWidth = GlassSplitView.defaultPrimaryWidth,
  double minimumSecondaryWidth = GlassSplitView.defaultMinimumSecondaryWidth,
  bool resizable = false,
  bool showsSidebarButton = true,
  GlassSplitViewColumn topColumnWhenCollapsed = GlassSplitViewColumn.secondary,
  Widget? primary,
  Widget? secondary,
  GlassSplitViewStyle? style,
  GlassSidebarButtonBuilder? sidebarButtonBuilder,
}) => GlassSplitView(
  style: style,
  sidebarButtonBuilder: sidebarButtonBuilder,
  mode: mode,
  topColumnWhenCollapsed: topColumnWhenCollapsed,
  controller: controller,
  primaryWidth: primaryWidth,
  minimumSecondaryWidth: minimumSecondaryWidth,
  resizable: resizable,
  showsSidebarButton: showsSidebarButton,
  primary: primary ?? _page('Primary'),
  secondary: secondary ?? _page('Secondary'),
);

final _sidebarGlyph = find.byType(GlassSidebarGlyph);

final _backChevron = find.descendant(
  of: find.backButton(),
  matching: find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is GlassChevronPainter,
  ),
);

Rect _column(WidgetTester tester, String title) =>
    tester.getRect(find.byKey(Key(title)));

void _window(WidgetTester tester, {double width = 867, double height = 500}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  test('the state of a split view is one value: set at once it tells its '
      'listeners once, and it goes through JSON under its own keys', () {
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    var heard = 0;
    controller.addListener(() => heard++);
    controller.state = const GlassSplitViewState(
      primaryWidth: 300,
      showsPrimary: false,
    );
    expect(heard, 1);
    expect(controller.primaryWidth, 300);
    expect(controller.showsPrimary, isFalse);
    controller.state = const GlassSplitViewState(
      primaryWidth: 300,
      showsPrimary: false,
    );
    expect(heard, 1, reason: 'nothing changed');
    controller.state = const GlassSplitViewState();
    expect(heard, 2);
    expect(controller.state.isEmpty, isTrue);

    const state = GlassSplitViewState(primaryWidth: 300, showsPrimary: false);
    expect(state.toJson(), {'primaryWidth': 300.0, 'showsPrimary': false});
    expect(GlassSplitViewState.fromJson(state.toJson()), state);
    expect(
      GlassSplitViewState.fromJson(const {
        'primaryWidth': -1,
        'showsPrimary': 'no',
        'width': 300,
      }),
      const GlassSplitViewState(),
    );
  });

  testWidgets('the primary column stands 320 wide beside the secondary, '
      'each column with its own bar, the sidebar button at the trailing end '
      'of the primary bar', (tester) async {
    _window(tester);
    await tester.pumpWidget(GlassTestApp(home: _split()));
    await tester.pump();
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 320, 500));
    expect(
      _column(tester, 'Secondary'),
      const Rect.fromLTWH(320, 0, 547, 500),
    );
    expect(tester.getCenter(find.text('Primary')).dx, 160);
    expect(tester.getCenter(find.text('Secondary')).dx, (320 + 867) / 2);
    expect(find.glassSidebarButton(), findsOneWidget);
    expect(tester.getRect(_sidebarGlyph).right, 320 - _side - _glyphInset);
  });

  testWidgets('a column knows where it stands: beside the other while '
      'both show, alone with the primary hidden or collapsed', (tester) async {
    _window(tester);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    final read = <String, (GlassSplitViewColumn?, bool)>{};
    Widget page(String title) => Builder(
      builder: (context) {
        read[title] = (
          GlassSplitView.maybeColumnOf(context),
          GlassSplitView.besideOf(context),
        );
        return _page(title);
      },
    );
    Widget split({GlassSplitViewMode? mode}) => GlassTestApp(
      home: _split(
        controller: controller,
        mode: mode,
        primary: page('Primary'),
        secondary: page('Secondary'),
      ),
    );
    await tester.pumpWidget(split());
    await tester.pump();
    expect(read['Primary'], (GlassSplitViewColumn.primary, true));
    expect(read['Secondary'], (GlassSplitViewColumn.secondary, true));

    controller.hide(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    expect(read['Secondary'], (GlassSplitViewColumn.secondary, false));

    controller.show(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    expect(read['Secondary'], (GlassSplitViewColumn.secondary, true));

    await tester.pumpWidget(split(mode: GlassSplitViewMode.stacked));
    await tester.settleMotion();
    expect(read['Secondary'], (GlassSplitViewColumn.secondary, false));
    expect(read['Primary']?.$2, isFalse);
  });

  testWidgets('the primary column keeps the secondary 448 wide, and takes '
      'its preferred width, fraction and maximum', (tester) async {
    for (final (width, range, expected) in [
      (
        867.0,
        const GlassWidthRange.fraction(0.25, minimum: 0, maximum: 1000),
        216.75,
      ),
      (
        867.0,
        const GlassWidthRange.fraction(0.5, minimum: 0, maximum: 1000),
        419.0,
      ),
      (
        834.0,
        const GlassWidthRange.fraction(0.5, minimum: 0, maximum: 1000),
        386.0,
      ),
      (
        834.0,
        const GlassWidthRange(minimum: 0, preferred: 250, maximum: 1000),
        250.0,
      ),
      (
        867.0,
        const GlassWidthRange(minimum: 0, preferred: 400, maximum: 1000),
        400.0,
      ),
      (
        867.0,
        const GlassWidthRange.fraction(0.5, minimum: 0, maximum: 300),
        300.0,
      ),
      (867.0, GlassSplitView.defaultPrimaryWidth, 320.0),
      (
        1180.0,
        const GlassWidthRange.fraction(0.5, minimum: 220, maximum: 400),
        400.0,
      ),
    ]) {
      _window(tester, width: width);
      await tester.pumpWidget(GlassTestApp(home: _split(primaryWidth: range)));
      expect(_column(tester, 'Primary').width, expected);
      expect(_column(tester, 'Secondary').left, expected);
    }
  });

  testWidgets('a view too narrow for both minimums shares its width as the '
      'minimums do', (tester) async {
    _window(tester, width: 500);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          minimumSecondaryWidth: 280,
          mode: GlassSplitViewMode.beside,
        ),
      ),
    );
    expect(_column(tester, 'Primary').width, 250);
    expect(_column(tester, 'Secondary').width, 250);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the primary column takes the sidebar tint', (tester) async {
    _window(tester);
    await tester.pumpWidget(GlassTestApp(home: _split()));
    expect(
      find.descendant(
        of: find.byKey(const Key('Primary')).first,
        matching: find.byType(ColoredBox),
      ),
      findsNothing,
    );
    final tinted = find.byWidgetPredicate(
      (widget) =>
          widget is GlassGround && widget.color.toARGB32() == 0xFFEAEFF2,
    );
    expect(tinted, findsOneWidget);
    expect(tester.getRect(tinted).width, 320);
  });

  testWidgets('beside an opaque primary the secondary column draws inside '
      'its frame, beside a translucent one past it too', (tester) async {
    _window(tester);
    Rect? clip() {
      var column = tester.renderObject<RenderObject>(
        find.byKey(const Key('Secondary')).first,
      );
      while ('${column.parent.runtimeType}' != '_RenderSplit') {
        column = column.parent!;
      }
      return column.parent!.describeApproximatePaintClip(column);
    }

    await tester.pumpWidget(GlassTestApp(home: _split()));
    expect(clip(), const Rect.fromLTWH(320, 0, 547, 500));
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          style: const GlassSplitViewStyle(
            primaryBackgroundColor: Color(0xCCEAEFF2),
          ),
        ),
      ),
    );
    expect(clip(), isNull);
    await tester.pumpWidget(
      GlassTestApp(home: _split(mode: GlassSplitViewMode.secondaryOnly)),
    );
    await tester.settleMotion();
    expect(clip(), isNull);
  });

  testWidgets("a theme's style sets the primary background, and the view's "
      'own style wins over it', (tester) async {
    _window(tester);
    const green = Color(0xFF00AA00);
    const red = Color(0xFFDD0000);
    Finder tinted(Color color) => find.byWidgetPredicate(
      (widget) => widget is GlassGround && widget.color == color,
    );
    Widget themed(Widget split) => GlassTheme(
      data: const GlassThemeData(
        styles: [GlassSplitViewStyle(primaryBackgroundColor: green)],
      ),
      child: split,
    );
    await tester.pumpWidget(GlassTestApp(home: themed(_split())));
    expect(tinted(green), findsOneWidget);
    expect(tester.getRect(tinted(green)).width, 320);
    expect(tinted(const Color(0xFFEAEFF2)), findsNothing);

    await tester.pumpWidget(
      GlassTestApp(
        home: themed(
          _split(style: const GlassSplitViewStyle(primaryBackgroundColor: red)),
        ),
      ),
    );
    expect(tinted(red), findsOneWidget);
    expect(tinted(green), findsNothing);
  });

  testWidgets("a style's sidebar button style colors the default button's "
      "glyph over the bar's items", (tester) async {
    _window(tester);
    const red = Color(0xFFDD0000);
    await tester.pumpWidget(GlassTestApp(home: _split()));
    final label = IconTheme.of(tester.element(_sidebarGlyph)).color;
    expect(label, isNot(red));
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          style: GlassSplitViewStyle(
            sidebarButtonStyle: GlassBarItem.styleFrom(foregroundColor: red),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(IconTheme.of(tester.element(_sidebarGlyph)).color, red);
  });

  testWidgets("a style's divider style reaches the divider, the view's over "
      "the theme's field by field", (tester) async {
    _window(tester);
    const green = WidgetStatePropertyAll<Color?>(Color(0xFF00AA00));
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTheme(
          data: const GlassThemeData(
            styles: [
              GlassSplitViewStyle(
                dividerStyle: GlassColumnDividerStyle(
                  grabberColor: green,
                  grabberSize: Size(6, 40),
                ),
              ),
            ],
          ),
          child: _split(
            resizable: true,
            style: const GlassSplitViewStyle(
              dividerStyle: GlassColumnDividerStyle(grabberSize: Size(8, 50)),
            ),
          ),
        ),
      ),
    );
    final style = tester
        .widget<GlassColumnDivider>(find.byType(GlassColumnDivider))
        .style;
    expect(style?.grabberSize, const Size(8, 50));
    expect(style?.grabberColor, green);
  });

  testWidgets("a sidebar button builder's button gets whether the primary "
      'column shows and a toggle that works, and the test kit finds it by '
      'its label', (tester) async {
    _window(tester);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    late GlassSidebarButtonDetails last;
    Widget button(BuildContext context, GlassSidebarButtonDetails details) {
      last = details;
      return GlassButton(
        onPressed: details.toggle,
        semanticLabel: details.semanticLabel,
        child: const SizedBox.square(key: Key('own button'), dimension: 20),
      );
    }

    await tester.pumpWidget(
      GlassTestApp(
        home: _split(controller: controller, sidebarButtonBuilder: button),
      ),
    );
    final strings = GlassLocalizations.of(
      tester.element(find.byType(GlassSplitView)),
    );
    expect(_sidebarGlyph, findsNothing);
    expect(find.byKey(const Key('own button')), findsOneWidget);
    expect(last.shown, isTrue);
    expect(last.semanticLabel, strings.hideSidebarLabel);
    expect(
      tester.getRect(find.byKey(const Key('own button'))).right,
      lessThanOrEqualTo(320),
    );

    last.toggle();
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    expect(last.shown, isFalse);
    expect(last.semanticLabel, strings.showSidebarLabel);
    expect(find.byKey(const Key('own button')), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('own button'))).left,
      lessThan(100),
    );

    await tester.toggleGlassSidebar();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    await tester.toggleGlassSidebar();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
  });

  testWidgets('with no shortcuts given, control-command-S toggles the '
      'sidebar on macOS and binds nothing on Linux', (tester) async {
    _window(tester);
    Future<bool> pressed(TargetPlatform platform) async {
      debugDefaultTargetPlatformOverride = platform;
      try {
        final controller = GlassSplitViewController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          GlassTestApp(
            home: _split(
              controller: controller,
              secondary: Focus(autofocus: true, child: _page('Secondary')),
            ),
          ),
        );
        await tester.pump();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.settleMotion();
        return !controller.isShowing(GlassSplitViewColumn.primary);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }

    expect(await pressed(TargetPlatform.macOS), isTrue);
    expect(await pressed(TargetPlatform.linux), isFalse);
    expect(
      GlassToggleSidebarIntent.defaultShortcutsFor(TargetPlatform.iOS),
      GlassToggleSidebarIntent.defaultShortcutsFor(TargetPlatform.macOS),
    );
    expect(
      GlassToggleSidebarIntent.defaultShortcutsFor(TargetPlatform.windows),
      isEmpty,
    );
  });

  testWidgets('the sidebar button hides the primary column, then stands at '
      'the leading end of the secondary bar and shows it again', (
    tester,
  ) async {
    _window(tester);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(GlassTestApp(home: _split(controller: controller)));
    await tester.tap(find.glassSidebarButton());
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    await tester.pump();
    await tester.pump(glassPumpStep * 4);
    final sliding = _column(tester, 'Secondary').left;
    expect(sliding, inExclusiveRange(0, 320));
    await tester.settleMotion();
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 867, 500));
    expect(find.text('Primary').hitTestable(), findsNothing);
    expect(tester.getCenter(find.text('Secondary')).dx, 867 / 2);
    expect(find.glassSidebarButton(), findsOneWidget);
    expect(tester.getRect(_sidebarGlyph).left, _side + _glyphInset);
    await tester.tap(find.glassSidebarButton());
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 320, 500));
    expect(tester.getRect(_sidebarGlyph).right, 320 - _side - _glyphInset);
  });

  testWidgets('the sidebar button leaves the leading items of the secondary '
      'bar beside it, and showsSidebarButton false leaves it out', (
    tester,
  ) async {
    _window(tester);
    final controller = GlassSplitViewController(showsPrimary: false);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          secondary: _page(
            'Secondary',
            leading: [
              GlassBarItem(
                icon: const SizedBox(key: Key('edit'), width: 22, height: 22),
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getRect(_sidebarGlyph).left, _side + _glyphInset);
    expect(
      tester.getRect(find.byKey(const Key('edit'))).left,
      greaterThan(tester.getRect(_sidebarGlyph).right + 11),
    );
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassSplitView(
          controller: controller,
          showsSidebarButton: false,
          primary: _page('Primary'),
          secondary: _page('Secondary'),
        ),
      ),
    );
    await tester.settleMotion();
    expect(find.glassSidebarButton(), findsNothing);
  });

  testWidgets('a touch at the top of a column goes to the page at rest on '
      'top of its navigator, slid or zoomed in, never to the page under it', (
    tester,
  ) async {
    _window(tester, width: 1280, height: 800);
    tester.view.padding = const FakeViewPadding(top: 28);
    final source = MotionSource();
    for (final zoom in [false, true]) {
      final navigator = GlobalKey<NavigatorState>();
      var under = 0;
      var top = 0;
      Widget page(String title, VoidCallback onTap, {Widget? child}) =>
          GlassPageScaffold(
            navigationBar: GlassNavigationBar(title: Text(title)),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Center(child: child),
            ),
          );
      await tester.pumpWidget(
        GlassTestApp(
          home: GlassSplitView(
            key: ValueKey(zoom),
            primary: _page('Primary'),
            secondary: Navigator(
              key: navigator,
              onGenerateRoute: (settings) => GlassPageRoute<void>(
                settings: settings,
                builder: (_) => page(
                  'Under',
                  () => under++,
                  child: GlassZoomSource(
                    source: source,
                    child: const SizedBox(width: 100, height: 60),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.settleMotion();
      unawaited(
        navigator.currentState!.push(
          GlassPageRoute<void>(
            source: zoom ? source : null,
            builder: (_) => page('Top', () => top++),
          ),
        ),
      );
      await tester.settleMotion();
      for (final y in [2.0, 10.0, 40.0, 100.0]) {
        await tester.tapAt(Offset(1000, y));
        await tester.settleMotion();
      }
      expect(under, 0, reason: zoom ? 'zoomed' : 'slid');
      expect(top, 2, reason: zoom ? 'zoomed' : 'slid');
    }
  });

  testWidgets('each column gets the safe area of the sides it touches', (
    tester,
  ) async {
    _window(tester);
    tester.view.padding = const FakeViewPadding(left: 20, right: 30, top: 24);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(GlassTestApp(home: _split(controller: controller)));
    MediaQueryData media(String title) =>
        MediaQuery.of(tester.element(find.byKey(Key(title))));
    expect(media('Primary').size, const Size(320, 500));
    expect(media('Primary').padding.left, 20);
    expect(media('Primary').padding.right, 0);
    expect(media('Secondary').size, const Size(547, 500));
    expect(media('Secondary').padding.left, 0);
    expect(media('Secondary').padding.right, 30);
    controller.hide(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    expect(media('Secondary').size, const Size(867, 500));
    expect(media('Secondary').padding.left, 20);
  });

  testWidgets('a leading inset widens the primary column under it, and is '
      'the leading safe area of the column at the leading side', (
    tester,
  ) async {
    _window(tester, width: 1210, height: 834);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    Widget split({double? fraction}) => GlassTestApp(
      home: GlassSplitView(
        controller: controller,
        leadingInset: 280,
        primaryWidth: fraction == null
            ? GlassSplitView.defaultPrimaryWidth
            : GlassWidthRange.fraction(fraction, minimum: 280, maximum: 400),
        primary: _page('Primary'),
        secondary: _page('Secondary'),
      ),
    );
    MediaQueryData media(String title) =>
        MediaQuery.of(tester.element(find.byKey(Key(title))));
    await tester.pumpWidget(split());
    await tester.pump();
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 600, 834));
    expect(
      _column(tester, 'Secondary'),
      const Rect.fromLTWH(600, 0, 610, 834),
    );
    expect(media('Primary').padding.left, 280);
    expect(media('Secondary').padding.left, 0);
    expect(
      tester.getCenter(find.text('Primary')).dx,
      moreOrLessEquals((280 + 600) / 2, epsilon: 0.5),
      reason: 'the title centers on the part the inset leaves',
    );
    expect(tester.getRect(_sidebarGlyph).right, 600 - _side - _glyphInset);

    await tester.pumpWidget(split(fraction: 0.5));
    await tester.settleMotion();
    expect(
      _column(tester, 'Primary').width,
      280 + GlassSplitView.defaultPrimaryWidth.maximum,
      reason:
          'the width rule takes the view beside the inset, half of it '
          'past the widest a column gets',
    );

    await tester.pumpWidget(split());
    controller.hide(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 1210, 834));
    expect(media('Secondary').padding.left, 280);
    expect(tester.getRect(_sidebarGlyph).left, 280 + _side + _glyphInset);
    expect(
      tester.getCenter(find.text('Secondary')).dx,
      moreOrLessEquals((280 + 1210) / 2, epsilon: 0.5),
    );
  });

  for (final direction in TextDirection.values) {
    testWidgets('a leading inset over columns that are navigators, '
        '${direction.name}', (tester) async {
      _window(tester, width: 1210, height: 834);
      final controller = GlassSplitViewController();
      addTearDown(controller.dispose);
      Widget stack(String title) => Navigator(
        onGenerateRoute: (settings) => GlassPageRoute<void>(
          settings: settings,
          builder: (context) => _page(title),
        ),
      );
      await tester.pumpWidget(
        GlassTestApp(
          textDirection: direction,
          home: GlassSplitView(
            controller: controller,
            leadingInset: 280,
            primary: stack('Primary'),
            secondary: stack('Secondary'),
          ),
        ),
      );
      await tester.pump();
      final ltr = direction == TextDirection.ltr;
      double x(double fromLeading) => ltr ? fromLeading : 1210 - fromLeading;
      expect(
        _column(tester, 'Primary'),
        Rect.fromLTWH(ltr ? 0 : 610, 0, 600, 834),
      );
      expect(
        tester.getCenter(find.text('Primary')).dx,
        moreOrLessEquals(x((280 + 600) / 2), epsilon: 0.5),
      );
      expect(
        ltr
            ? tester.getRect(_sidebarGlyph).right
            : tester.getRect(_sidebarGlyph).left,
        x(600 - _side - _glyphInset),
      );

      controller.hide(GlassSplitViewColumn.primary);
      await tester.settleMotion();
      expect(
        tester.getCenter(find.text('Secondary')).dx,
        moreOrLessEquals(x((280 + 1210) / 2), epsilon: 0.5),
      );
      expect(
        ltr
            ? tester.getRect(_sidebarGlyph).left
            : tester.getRect(_sidebarGlyph).right,
        x(280 + _side + _glyphInset),
      );
    });
  }

  testWidgets('a large title starts past the leading inset', (tester) async {
    _window(tester, width: 1210, height: 834);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassSplitView(
          controller: controller,
          leadingInset: 280,
          primary: _page('Primary'),
          secondary: GlassPageScaffold(
            navigationBar: const GlassNavigationBar(largeTitle: Text('Large')),
            child: GlassContentScroll(
              child: ListView(children: const [SizedBox(height: 2000)]),
            ),
          ),
        ),
      ),
    );
    controller.hide(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    final titles = [
      for (final element in find.text('Large').evaluate())
        tester.getRect(
          find.byElementPredicate((each) => identical(each, element)),
        ),
    ]..sort((a, b) => b.height.compareTo(a.height));
    expect(titles.first.left, moreOrLessEquals(280 + 16, epsilon: 0.5));
  });

  testWidgets('a navigator in the primary column leaves the secondary '
      'column to a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    _window(tester, width: 1210, height: 834);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassSplitView(
          primary: Navigator(
            onGenerateRoute: (settings) => GlassPageRoute<void>(
              settings: settings,
              builder: (context) => _page('Primary'),
            ),
          ),
          secondary: _page('Secondary'),
        ),
      ),
    );
    await tester.pump();
    expect(find.semantics.byLabel('Primary'), findsOneWidget);
    expect(find.semantics.byLabel('Secondary'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('right to left, the primary column stands at the right', (
    tester,
  ) async {
    _window(tester);
    await tester.pumpWidget(
      GlassTestApp(textDirection: TextDirection.rtl, home: _split()),
    );
    expect(
      _column(tester, 'Primary'),
      const Rect.fromLTWH(867 - 320, 0, 320, 500),
    );
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 547, 500));
    expect(tester.getRect(_sidebarGlyph).left, 867 - 320 + _side + _glyphInset);
  });

  testWidgets('a drag of the divider resizes the columns, stops at the '
      'limits, 400 points at the most, and writes where it let go', (
    tester,
  ) async {
    _window(tester);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          resizable: true,
          primaryWidth: _from200,
        ),
      ),
    );
    final drag = await tester.startGesture(const Offset(320, 250));
    for (var i = 0; i < 6; i++) {
      await drag.moveBy(const Offset(10, 0));
      await tester.pump(glassPumpStep);
    }
    expect(_column(tester, 'Primary').width, 379);
    expect(_column(tester, 'Secondary').left, 379);
    expect(controller.primaryWidth, isNull);
    await drag.moveBy(const Offset(400, 0));
    await tester.pump(glassPumpStep);
    expect(_column(tester, 'Primary').width, 400);
    await drag.up();
    await tester.settleMotion();
    expect(controller.primaryWidth, 400);
    expect(_column(tester, 'Primary').width, 400);

    final back = await tester.startGesture(const Offset(400, 250));
    await back.moveBy(const Offset(-200, 0));
    await tester.pump(glassPumpStep);
    await back.moveBy(const Offset(-40, 0));
    await tester.pump(glassPumpStep);
    expect(_column(tester, 'Primary').width, 200);
    await back.up();
    await tester.settleMotion();
    expect(controller.primaryWidth, 200);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
  });

  testWidgets('a slide or a drag of the columns builds no column in its '
      'frames past the first', (tester) async {
    _window(tester, width: 1180, height: 820);
    var builds = 0;
    Widget counted(String title) => GlassPageScaffold(
      navigationBar: GlassNavigationBar(title: Text(title)),
      child: Builder(
        builder: (context) {
          MediaQuery.sizeOf(context);
          builds++;
          return SizedBox.expand(key: Key(title));
        },
      ),
    );
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          resizable: true,
          primary: counted('Primary'),
          secondary: counted('Secondary'),
        ),
      ),
    );
    await tester.settleMotion();
    controller.hide(GlassSplitViewColumn.primary);
    await tester.pump();
    builds = 0;
    for (var i = 0; i < 20; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(builds, 0);
    controller.show(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    final drag = await tester.startGesture(
      tester.getCenter(find.byType(GlassColumnDivider)),
    );
    await drag.moveBy(const Offset(20, 0));
    await tester.pump(glassPumpStep);
    builds = 0;
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(-4, 0));
      await tester.pump(glassPumpStep);
    }
    expect(builds, 0);
    await drag.up();
    await tester.settleMotion();
  });

  testWidgets('a mouse dragging the divider past the minimum hides the '
      'primary column, and in the same drag brings it back at the width it '
      'had', (tester) async {
    _window(tester);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          resizable: true,
          primaryWidth: _from200,
        ),
      ),
    );
    final drag = await tester.startGesture(
      const Offset(320, 250),
      kind: PointerDeviceKind.mouse,
    );
    await drag.moveBy(const Offset(-120, 0));
    await tester.pump(glassPumpStep);
    await drag.moveBy(const Offset(-45, 0));
    await tester.pump(glassPumpStep);
    expect(_column(tester, 'Primary').width, 200);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    var edge = _column(tester, 'Primary').right;
    await drag.moveBy(const Offset(-10, 0));
    for (var i = 0; i < 6; i++) {
      await tester.pump(glassPumpStep);
      final column = _column(tester, 'Primary');
      expect(column.width, 200, reason: 'it leaves at the width in hand');
      expect(column.right, lessThanOrEqualTo(edge));
      edge = column.right;
    }
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    await tester.pumpMotionFrames(90);
    expect(_column(tester, 'Secondary').left, 0);

    await drag.moveBy(const Offset(50, 0));
    await tester.pump(glassPumpStep);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    await tester.pumpMotionFrames(90);
    expect(_column(tester, 'Primary').width, 320);
    await drag.moveBy(const Offset(30, 0));
    await tester.pump(glassPumpStep);
    expect(_column(tester, 'Primary').width, 350);
    await drag.moveBy(const Offset(-30, 0));
    await drag.up();
    await tester.settleMotion();
    expect(controller.primaryWidth, isNull, reason: 'back where it was');

    final away = await tester.startGesture(const Offset(320, 250));
    await away.moveBy(const Offset(-300, 0));
    await tester.pump(glassPumpStep);
    await away.up();
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    expect(controller.primaryWidth, isNull, reason: 'not the stuck minimum');
    controller.show(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    expect(_column(tester, 'Primary').width, 320);
  });

  testWidgets('without the sidebar button the divider stops at the minimum, '
      'and a double tap forgets the width a hand gave', (tester) async {
    _window(tester);
    final controller = GlassSplitViewController(primaryWidth: 400);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          resizable: true,
          primaryWidth: _from200,
          showsSidebarButton: false,
        ),
      ),
    );
    final drag = await tester.startGesture(const Offset(400, 250));
    await drag.moveBy(const Offset(-390, 0));
    await tester.pump(glassPumpStep);
    await drag.up();
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(controller.primaryWidth, 200);

    await tester.tapAt(const Offset(200, 250));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(200, 250));
    await tester.settleMotion();
    expect(controller.primaryWidth, isNull);
    expect(_column(tester, 'Primary').width, 320);
  });

  testWidgets('a reset returns the primary column to its preferred width on '
      'a spring', (tester) async {
    _window(tester);
    final controller = GlassSplitViewController(primaryWidth: 400);
    addTearDown(controller.dispose);
    await tester.pumpWidget(GlassTestApp(home: _split(controller: controller)));
    expect(_column(tester, 'Primary').width, 400);
    controller.resetPrimaryWidth();
    expect(controller.primaryWidth, isNull);
    await tester.pump();
    await tester.pump(glassPumpStep * 4);
    expect(_column(tester, 'Primary').width, inExclusiveRange(320, 400));
    await tester.settleMotion();
    expect(_column(tester, 'Primary').width, 320);
  });

  testWidgets('a touch beside the divider reaches the secondary column', (
    tester,
  ) async {
    _window(tester);
    final taps = <String>[];
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassSplitView(
          resizable: true,
          primary: const SizedBox.expand(),
          secondary: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps.add('secondary'),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(322, 250));
    await tester.tapAt(const Offset(320 + GlassColumnDivider.width, 250));
    expect(taps, ['secondary']);
  });

  testWidgets('the divider is a Tab stop whose arrows step a twentieth of '
      'the view in whole points, and a screen reader reads it as a slider', (
    tester,
  ) async {
    _window(tester);
    final semantics = tester.ensureSemantics();
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(home: _split(controller: controller, resizable: true)),
    );
    final divider = find.semantics.byPredicate(
      (node) => node.label == 'Column divider' && node.flagsCollection.isSlider,
    );
    expect(divider, findsOne);
    expect(divider.evaluate().single.value, '37%');
    final region = find.byWidgetPredicate(
      (widget) =>
          widget is InputRegion &&
          widget.mouseCursor == SystemMouseCursors.resizeColumn,
    );
    Focus.of(
      tester.element(
        find.descendant(of: region, matching: find.byType(SizedBox)),
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.settleMotion();
    expect(
      controller.primaryWidth,
      closeTo(320 + (867 / 20).roundToDouble(), 0.001),
    );
    tester.semantics.performAction(divider, SemanticsAction.decrease);
    await tester.settleMotion();
    expect(controller.primaryWidth, closeTo(320, 0.001));
    semantics.dispose();
  });

  testWidgets('a step down from the minimum hides the primary column', (
    tester,
  ) async {
    _window(tester);
    final controller = GlassSplitViewController(primaryWidth: 200);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          resizable: true,
          primaryWidth: _from200,
        ),
      ),
    );
    final region = find.byWidgetPredicate(
      (widget) =>
          widget is InputRegion &&
          widget.mouseCursor == SystemMouseCursors.resizeColumn,
    );
    Focus.of(
      tester.element(
        find.descendant(of: region, matching: find.byType(SizedBox)),
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    expect(controller.primaryWidth, 200);
  });

  testWidgets('a page pushed in the secondary column slides across that '
      'column and keeps its back button; with the primary column hidden the '
      'sidebar button stands before it, still through a push and a pop', (
    tester,
  ) async {
    _window(tester);
    final navigator = GlobalKey<NavigatorState>();
    final controller = GlassSplitViewController(showsPrimary: false);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          secondary: Navigator(
            key: navigator,
            onGenerateRoute: (settings) =>
                GlassPageRoute<void>(builder: (_) => _page('Secondary')),
          ),
        ),
      ),
    );
    await tester.pump();
    controller.show(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('Detail')),
      ),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(_column(tester, 'Detail').left, lessThanOrEqualTo(867));
    expect(_column(tester, 'Detail').left, greaterThan(320));
    await tester.settleMotion();
    expect(_column(tester, 'Detail'), const Rect.fromLTWH(320, 0, 547, 500));
    expect(find.bySemanticsLabel('Secondary'), findsWidgets);
    controller.hide(GlassSplitViewColumn.primary);
    await tester.settleMotion();
    expect(tester.getRect(_sidebarGlyph).left, _side + _glyphInset);
    expect(
      tester.getRect(_backChevron).left,
      greaterThan(tester.getRect(_sidebarGlyph).right + 11 + 12),
    );
    unawaited(
      navigator.currentState!.push(
        GlassPageRoute<void>(builder: (_) => _page('More')),
      ),
    );
    for (var i = 0; i < 90; i++) {
      await tester.pump(glassPumpStep);
      expect(tester.getRect(_sidebarGlyph).left, _side + _glyphInset);
    }
    expect(find.backButton(), findsOneWidget);
    navigator.currentState!.pop();
    await tester.settleMotion();
    navigator.currentState!.pop();
    await tester.settleMotion();
    expect(tester.getRect(_sidebarGlyph).left, _side + _glyphInset);
    expect(find.backButton(), findsNothing);
    await tester.tap(find.glassSidebarButton());
    await tester.settleMotion();
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 320, 500));
  });

  testWidgets('a split view in a glass page gives its columns bars apart '
      "from the page's", (tester) async {
    _window(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassPageScaffold(
          navigationBar: const GlassNavigationBar(title: Text('Outer')),
          child: _split(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Primary'), findsOneWidget);
    expect(find.text('Secondary'), findsOneWidget);
    expect(find.text('Outer'), findsOneWidget);
    expect(tester.getRect(_sidebarGlyph).right, 320 - _side - _glyphInset);
  });

  testWidgets('narrower than collapseBelow the columns collapse into one '
      'stack, the secondary on top with a back button to the primary', (
    tester,
  ) async {
    _window(tester, width: 402, height: 874);
    final semantics = tester.ensureSemantics();
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    final heard = <GlassSplitViewMode?>[];
    controller.addListener(() => heard.add(controller.mode));
    await tester.pumpWidget(GlassTestApp(home: _split(controller: controller)));
    await tester.pump();
    expect(controller.mode, GlassSplitViewMode.stacked);
    expect(heard, [GlassSplitViewMode.stacked]);
    expect(controller.isShowing(GlassSplitViewColumn.secondary), isTrue);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 402, 874));
    expect(find.byKey(const Key('Primary')), findsNothing);
    expect(find.glassSidebarButton(), findsNothing);
    await tester.settleMotion();
    final back = find.bySemanticsLabel('Primary');
    expect(back, findsOneWidget);
    await tester.tap(back);
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 402, 874));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color.toARGB32() == 0xFFEAEFF2,
      ),
      findsNothing,
    );
    controller.show(GlassSplitViewColumn.secondary);
    await tester.settleMotion();
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 402, 874));
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.secondary), isFalse);
    semantics.dispose();
  });

  testWidgets('the columns keep their state and their bars across a '
      'collapse and an expansion', (tester) async {
    _window(tester);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          secondary: const GlassPageScaffold(
            navigationBar: GlassNavigationBar(title: Text('Secondary')),
            child: _Counter(key: Key('Secondary')),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('Secondary')));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    _window(tester, width: 402, height: 874);
    await tester.settleMotion();
    expect(controller.mode, GlassSplitViewMode.stacked);
    expect(find.text('1'), findsOneWidget);
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 402, 874));
    await tester.tap(find.byKey(const Key('Secondary')));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    _window(tester);
    await tester.settleMotion();
    expect(controller.mode, GlassSplitViewMode.beside);
    expect(find.text('2'), findsOneWidget);
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 320, 500));
    expect(tester.getRect(_sidebarGlyph).right, 320 - _side - _glyphInset);
    expect(tester.getCenter(find.text('Secondary')).dx, (320 + 867) / 2);
  });

  testWidgets('a primary column that scrolls goes under the secondary as '
      'the columns collapse, with semantics on', (tester) async {
    final semantics = tester.ensureSemantics();
    _window(tester);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          primary: GlassPageScaffold(
            navigationBar: const GlassNavigationBar(title: Text('Primary')),
            child: ListView(
              children: [for (var i = 0; i < 3; i++) Text('row $i')],
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    for (final width in [402.0, 867.0, 402.0]) {
      _window(tester, width: width, height: width < 500 ? 874 : 500);
      await tester.settleMotion();
      expect(tester.takeException(), isNull);
      expect(
        _column(tester, 'Secondary').left,
        width < 500 ? 0 : greaterThan(0),
        reason: 'collapsed only where compact',
      );
    }
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 402, 874));
    await tester.binding.handlePopRoute();
    await tester.settleMotion();
    expect(tester.takeException(), isNull);
    expect(find.text('row 0'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('collapsed, a navigator in the secondary column gets a back '
      'button to the primary on its first page', (tester) async {
    _window(tester, width: 402, height: 874);
    final semantics = tester.ensureSemantics();
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          secondary: Navigator(
            onGenerateRoute: (settings) =>
                GlassPageRoute<void>(builder: (_) => _page('Secondary')),
          ),
        ),
      ),
    );
    await tester.pump();
    final back = find.bySemanticsLabel('Back');
    expect(back, findsOneWidget);
    await tester.tap(back);
    await tester.settleMotion();
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 402, 874));
    semantics.dispose();
  });

  testWidgets('mode beside keeps the columns side by side in a compact '
      'window, and topColumnWhenCollapsed puts the primary on top', (
    tester,
  ) async {
    _window(tester, width: 402, height: 874);
    await tester.pumpWidget(
      GlassTestApp(home: _split(mode: GlassSplitViewMode.beside)),
    );
    expect(_column(tester, 'Primary').left, 0);
    expect(_column(tester, 'Secondary').right, 402);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          mode: GlassSplitViewMode.stacked,
          topColumnWhenCollapsed: GlassSplitViewColumn.primary,
        ),
      ),
    );
    await tester.settleMotion();
    expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 402, 874));
    expect(find.byKey(const Key('Secondary')), findsNothing);
  });

  testWidgets("by default the view takes UIKit's mode at its width: one "
      'stack where compact, the primary hidden until its button shows it '
      'below 728, and the primary beside at 280 from 728', (tester) async {
    for (final (width, mode, primary) in [
      (667.0, GlassSplitViewMode.stacked, null),
      (700.0, GlassSplitViewMode.secondaryOnly, null),
      (727.0, GlassSplitViewMode.secondaryOnly, null),
      (728.0, GlassSplitViewMode.beside, 280.0),
      (867.0, GlassSplitViewMode.beside, 320.0),
    ]) {
      _window(tester, width: width, height: 834);
      final controller = GlassSplitViewController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        GlassTestApp(home: _split(controller: controller)),
      );
      await tester.settleMotion();
      expect(controller.mode, mode, reason: 'at $width');
      expect(
        controller.isShowing(GlassSplitViewColumn.primary),
        primary != null,
        reason: 'at $width',
      );
      if (mode == GlassSplitViewMode.secondaryOnly) {
        expect(_column(tester, 'Secondary'), Rect.fromLTWH(0, 0, width, 834));
        expect(tester.getRect(_sidebarGlyph).left, _side + _glyphInset);
      }
      if (primary != null) {
        expect(_column(tester, 'Primary').width, primary, reason: 'at $width');
        expect(_column(tester, 'Secondary').left, primary);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the mode follows the width the view is given, not the '
      "window's", (tester) async {
    _window(tester, width: 1200, height: 834);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: 700, child: _split(controller: controller)),
        ),
      ),
    );
    await tester.settleMotion();
    expect(controller.mode, GlassSplitViewMode.secondaryOnly);
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 700, 834));
  });

  testWidgets('a view widened past 728 shows its primary column in that '
      'frame, with no slide, and its button comes to say it hides it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _window(tester, width: 727, height: 834);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(GlassTestApp(home: _split(controller: controller)));
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Show Sidebar'), findsOneWidget);
    _window(tester, width: 728, height: 834);
    await tester.pump();
    for (var frame = 0; frame < 2; frame++) {
      expect(_column(tester, 'Primary'), const Rect.fromLTWH(0, 0, 280, 834));
      expect(
        _column(tester, 'Secondary'),
        const Rect.fromLTWH(280, 0, 448, 834),
      );
      await tester.pump(glassPumpStep);
    }
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Hide Sidebar'), findsOneWidget);
    expect(find.bySemanticsLabel('Show Sidebar'), findsNothing);
    _window(tester, width: 727, height: 834);
    await tester.pump();
    expect(_column(tester, 'Secondary'), const Rect.fromLTWH(0, 0, 727, 834));
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Show Sidebar'), findsOneWidget);
    expect(find.bySemanticsLabel('Hide Sidebar'), findsNothing);
    semantics.dispose();
  });

  testWidgets('the listeners hear each change of mode once, after its '
      'frame, and the first layout only where it hides a column', (
    tester,
  ) async {
    for (final (start, first) in [
      (1180.0, <GlassSplitViewMode?>[]),
      (700.0, [GlassSplitViewMode.secondaryOnly]),
    ]) {
      _window(tester, width: start, height: 834);
      final controller = GlassSplitViewController();
      addTearDown(controller.dispose);
      final heard = <GlassSplitViewMode?>[];
      controller.addListener(() => heard.add(controller.mode));
      await tester.pumpWidget(
        GlassTestApp(home: _split(controller: controller)),
      );
      await tester.settleMotion();
      expect(heard, first, reason: 'from $start');
      for (final (width, mode) in [
        (667.0, GlassSplitViewMode.stacked),
        (1180.0, GlassSplitViewMode.beside),
        (700.0, GlassSplitViewMode.secondaryOnly),
        (1180.0, GlassSplitViewMode.beside),
      ]) {
        heard.clear();
        _window(tester, width: width, height: 834);
        await tester.settleMotion();
        expect(heard, [mode], reason: 'from $start to $width');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets("a layout that springs in the frame of a change of mode keeps "
      'its spring', (tester) async {
    _window(tester, width: 727, height: 834);
    final ids = ValueNotifier(['a', 'b']);
    addTearDown(ids.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          secondary: GlassPageScaffold(
            child: ValueListenableBuilder(
              valueListenable: ids,
              builder: (context, ids, _) => Align(
                alignment: Alignment.topLeft,
                child: MotionLayout(
                  layoutBuilder: (context, children) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                  children: [
                    for (final id in ids)
                      SizedBox(key: ValueKey(id), width: 100, height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    double top() => tester.getTopLeft(find.byKey(const ValueKey('b'))).dy;
    final from = top();
    _window(tester, width: 728, height: 834);
    withSpring(Spring.smooth, () => ids.value = ids.value.reversed.toList());
    await tester.pump();
    await tester.pump(glassPumpStep);
    expect(top(), greaterThan(from - 40 + 4), reason: 'it did not jump');
    await tester.pump(const Duration(milliseconds: 100));
    expect(top(), lessThan(from - 4), reason: 'it moves');
    await tester.settleMotion();
    expect(top(), from - 40);
  });

  testWidgets('a layout changed in the frame the primary column slides or '
      "resizes keeps the app's animation, or none", (tester) async {
    _window(tester, width: 1180, height: 834);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    final ids = ValueNotifier(['a', 'b']);
    addTearDown(ids.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(
          controller: controller,
          secondary: GlassPageScaffold(
            child: ValueListenableBuilder(
              valueListenable: ids,
              builder: (context, ids, _) => Align(
                alignment: Alignment.topLeft,
                child: MotionLayout(
                  layoutBuilder: (context, children) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                  children: [
                    for (final id in ids)
                      SizedBox(key: ValueKey(id), width: 100, height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    double top(String id) => tester.getTopLeft(find.byKey(ValueKey(id))).dy;
    for (final change in [
      () => controller.primaryWidth = 360,
      () => controller.hide(GlassSplitViewColumn.primary),
    ]) {
      final first = ids.value.first;
      final to = top(first);
      change();
      ids.value = ids.value.reversed.toList();
      await tester.pump();
      await tester.pump(glassPumpStep);
      expect(top(ids.value.first), to, reason: 'it jumped');
      await tester.settleMotion();
    }
    expect(controller.primaryWidth, 360);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isFalse);

    // A slow spring of the app's, far from the split's own.
    const slow = Spring.response(2);
    final first = ids.value.first;
    final to = top(first);
    final from = top(ids.value.last);
    withSpring(slow, () {
      controller.primaryWidth = 320;
      ids.value = ids.value.reversed.toList();
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final moved = (top(ids.value.first) - from).abs();
    expect(moved, greaterThan(0.2), reason: 'it moves');
    expect(moved, lessThan(4), reason: "on the app's slow spring");
    await tester.settleMotion();
    await tester.pump(const Duration(seconds: 3));
    expect(top(ids.value.first), to);
  });

  testWidgets('without the sidebar button a view too narrow for both '
      'columns keeps its primary column beside', (tester) async {
    _window(tester, width: 700, height: 834);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GlassTestApp(
        home: _split(controller: controller, showsSidebarButton: false),
      ),
    );
    await tester.settleMotion();
    expect(controller.mode, GlassSplitViewMode.beside);
    expect(controller.isShowing(GlassSplitViewColumn.primary), isTrue);
    expect(_column(tester, 'Primary').left, 0);
    expect(_column(tester, 'Secondary').right, 700);
    expect(find.glassSidebarButton(), findsNothing);
  });

  testWidgets('side by side the bar column of a window stays with the column '
      'that reaches its side', (tester) async {
    _window(tester, width: 1180, height: 820);
    GlassBarColumn? primary;
    GlassBarColumn? secondary;
    Widget reader(String title, ValueChanged<GlassBarColumn> read) => Builder(
      builder: (context) {
        read(GlassEnvironment.of(context).barColumn);
        return SizedBox.expand(key: Key(title));
      },
    );
    const column = GlassBarColumn(
      side: GlassBarColumnSide.right,
      reservedWidth: 84,
    );
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassEnvironmentOverride(
          barColumn: column,
          child: _split(
            primary: reader('Primary', (read) => primary = read),
            secondary: reader('Secondary', (read) => secondary = read),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(primary, GlassBarColumn.none);
    expect(secondary, column);
  });

  testWidgets('side by side each column reads the size class of its own '
      'width, so a view nested in a narrow column collapses and one in a '
      'wide column does not, whatever the window reports', (tester) async {
    _window(tester, width: 1210, height: 834);
    for (final reported in [null, GlassSizeClass.regular]) {
      final inPrimary = GlassSplitViewController();
      final inSecondary = GlassSplitViewController();
      addTearDown(inPrimary.dispose);
      addTearDown(inSecondary.dispose);
      final split = _split(
        primary: GlassSplitView(
          controller: inPrimary,
          primary: _page('Inner primary'),
          secondary: _page('Inner secondary'),
        ),
        secondary: GlassSplitView(
          controller: inSecondary,
          primary: _page('Detail primary'),
          secondary: _page('Detail secondary'),
        ),
      );
      await tester.pumpWidget(
        GlassTestApp(
          home: reported == null
              ? split
              : GlassEnvironmentOverride(
                  horizontalSizeClass: reported,
                  child: split,
                ),
        ),
      );
      await tester.settleMotion();
      expect(
        inPrimary.mode,
        GlassSplitViewMode.stacked,
        reason: 'reported: $reported',
      );
      expect(
        inSecondary.mode,
        GlassSplitViewMode.beside,
        reason: 'reported: $reported',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a divider that goes under the finger ends its drag at the '
      'width in hand, and a new width is taken after it', (tester) async {
    _window(tester);
    final controller = GlassSplitViewController();
    addTearDown(controller.dispose);
    Widget app({required bool resizable}) => GlassTestApp(
      home: _split(
        controller: controller,
        resizable: resizable,
        primaryWidth: _from200,
      ),
    );
    await tester.pumpWidget(app(resizable: true));
    final drag = await tester.startGesture(const Offset(320, 250));
    await drag.moveBy(const Offset(-60, 0));
    await tester.pump(glassPumpStep);
    final held = _column(tester, 'Primary').width;
    expect(held, closeTo(260, 1));
    await tester.pumpWidget(app(resizable: false));
    await tester.pump(glassPumpStep);
    expect(tester.takeException(), isNull);
    await tester.settleMotion();
    expect(controller.primaryWidth, held);
    controller.primaryWidth = 300;
    await tester.settleMotion();
    expect(_column(tester, 'Primary').width, 300);
    await drag.up();
  });
}

class const _Counter({super.key}) extends StatefulWidget {
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState() extends State<_Counter> {
  var _count = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _count++),
    child: Center(child: Text('$_count')),
  );
}
