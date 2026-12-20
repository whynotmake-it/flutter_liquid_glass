import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_route.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

final _light = GlassColors.label.resolvedWith(const GlassTraits());
final _dark = GlassColors.label.resolvedWith(
  const GlassTraits(brightness: .dark),
);

Widget _app(
  Widget home, {
  GlobalKey<NavigatorState>? navigator,
  GlassThemeData theme = const GlassThemeData(),
  TextStyle? text,
}) => WidgetsApp(
  navigatorKey: navigator,
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassTestScope(
    theme: theme,
    child: text == null ? child! : DefaultTextStyle(style: text, child: child!),
  ),
  home: home,
);

// A glyph that keeps the color and the traits it was last built with.
class const _Glyph({required final String name}) extends StatefulWidget {
  @override
  State<_Glyph> createState() => _GlyphState();
}

class _GlyphState() extends State<_Glyph> {
  late Color color;
  late GlassTraits traits;

  @override
  Widget build(BuildContext context) {
    color = IconTheme.of(context).color!;
    traits = GlassTraits.of(context);
    return const SizedBox.square(dimension: 22);
  }
}

GlassBarItem _item(
  String name, {
  LocalKey? key,
  List<GlassMenuEntry>? menuChildren,
  MotionSource? zoomSource,
}) => GlassBarItem(
  key: key,
  icon: _Glyph(name: name),
  semanticLabel: name,
  onPressed: menuChildren == null ? () {} : null,
  menuChildren: menuChildren,
  zoomSource: zoomSource,
);

Widget _page(
  String name, {
  Brightness? navigation,
  Brightness? toolbar,
  List<GlassBarEntry> trailing = const [],
}) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    title: Text(name),
    trailing: [_item('$name top'), ...trailing],
    style: GlassNavigationBar.styleFrom(brightness: navigation),
  ),
  toolbar: GlassToolbar(
    items: [_item('$name bottom')],
    style: GlassToolbar.styleFrom(brightness: toolbar),
  ),
  child: const ColoredBox(color: Color(0xFFFFFFFF)),
);

Widget _in(Brightness? brightness, Widget page) => GlassTraitsOverride(
  data: GlassTraitsOverrideData(brightness: brightness),
  child: page,
);

_GlyphState _glyph(WidgetTester tester, String name) => tester.state(
  find.byWidgetPredicate((widget) => widget is _Glyph && widget.name == name),
);

// The brightness the glass of each of [kind]'s islands draws in.
Set<Brightness> _glass(WidgetTester tester, GlassBarKind kind) => {
  for (final island
      in find
          .descendant(
            of: find.byWidgetPredicate(
              (widget) => widget is GlassBarView && widget.kind == kind,
            ),
            matching: find.byType(GlassIsland),
          )
          .evaluate())
    GlassTraits.of(island).brightness,
};

Color? _title(WidgetTester tester, String name) =>
    DefaultTextStyle.of(tester.element(find.text(name))).style.color;

void _expectBars(
  WidgetTester tester,
  String page, {
  Brightness navigation = .light,
  Brightness toolbar = .light,
}) {
  Color label(Brightness brightness) => brightness == .dark ? _dark : _light;
  expect(_glyph(tester, '$page top').color, isSameColorAs(label(navigation)));
  expect(_glass(tester, .navigation), {navigation});
  expect(_glyph(tester, '$page bottom').color, isSameColorAs(label(toolbar)));
  expect(_glass(tester, .toolbar), {toolbar});
}

void main() {
  testWidgets("a navigator's bars draw in their page's appearance, whichever "
      'door set it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page('Plain')));
    await tester.settleMotion();
    _expectBars(tester, 'Plain');

    await tester.pumpWidget(_app(_in(.dark, _page('Dark'))));
    await tester.settleMotion();
    _expectBars(tester, 'Dark', navigation: .dark, toolbar: .dark);

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(platformBrightness: Brightness.dark),
            child: _page('Media'),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    _expectBars(tester, 'Media', navigation: .dark, toolbar: .dark);
  });

  testWidgets('the bars turn with their page, their items and an open menu '
      'the same ones', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget home(Brightness? brightness) => _app(
      _in(
        brightness,
        _page(
          'Home',
          trailing: [
            const GlassBarSpacer(),
            _item(
              'more',
              key: const ValueKey('more'),
              menuChildren: [
                GlassMenuItem(
                  onPressed: () {},
                  icon: const _Glyph(name: 'row'),
                  title: 'Row',
                ),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(home(null));
    await tester.settleMotion();
    await tester.tapGlassBarItem(const ValueKey('more'));
    await tester.settleMotion();
    expect(_glyph(tester, 'row').traits.brightness, Brightness.light);
    final glyphs = [_glyph(tester, 'Home top'), _glyph(tester, 'row')];

    await tester.pumpWidget(home(.dark));
    expect(_glyph(tester, 'Home top').color, isSameColorAs(_dark));
    expect(_glass(tester, .navigation), {Brightness.dark});
    expect(_glyph(tester, 'row').traits.brightness, Brightness.dark);

    await tester.pumpWidget(home(null));
    expect(_glyph(tester, 'Home top').color, isSameColorAs(_light));
    expect(_glass(tester, .navigation), {Brightness.light});
    expect(_glyph(tester, 'row').traits.brightness, Brightness.light);
    expect([_glyph(tester, 'Home top'), _glyph(tester, 'row')], glyphs);
  });

  testWidgets('the bars take the appearance of the page a push or a pop heads '
      'to, and keep it through a swipe let go of', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_app(_page('Light'), navigator: navigator));
    await tester.settleMotion();

    navigator.currentState!
        .push(GlassPageRoute<void>(builder: (_) => _in(.dark, _page('Dark'))))
        .ignore();
    await tester.pump();
    await tester.pump();
    expect(_glass(tester, .navigation), {Brightness.dark});
    expect(_glass(tester, .toolbar), {Brightness.dark});
    await tester.settleMotion();
    _expectBars(tester, 'Dark', navigation: .dark, toolbar: .dark);

    final swipe = await tester.startGlassPageBackSwipe(0.2);
    await tester.pump();
    await swipe.up();
    await tester.settleMotion();
    expect(find.text('Dark'), findsOneWidget);
    _expectBars(tester, 'Dark', navigation: .dark, toolbar: .dark);

    navigator.currentState!.pop();
    await tester.settleMotion();
    _expectBars(tester, 'Light');
  });

  testWidgets("a bar's own brightness stands over its page's, in its title, "
      'its items and their glass', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_page('Home', navigation: .dark)));
    await tester.settleMotion();
    _expectBars(tester, 'Home', navigation: .dark);
    expect(_title(tester, 'Home'), isSameColorAs(_dark));

    await tester.pumpWidget(_app(_page('Home', toolbar: .dark)));
    await tester.settleMotion();
    _expectBars(tester, 'Home', toolbar: .dark);
    expect(_title(tester, 'Home'), isSameColorAs(_light));

    await tester.pumpWidget(
      _app(
        _in(.dark, _page('Home', toolbar: .light)),
        theme: const GlassThemeData(
          styles: [GlassNavigationBarStyle(brightness: .light)],
        ),
      ),
    );
    await tester.settleMotion();
    _expectBars(tester, 'Home');
    expect(_title(tester, 'Home'), isSameColorAs(_light));
  });

  testWidgets("a bar outside a navigator takes its own brightness", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Widget bar(Brightness? brightness) => Directionality(
      textDirection: TextDirection.ltr,
      child: GlassTestScope(
        child: Align(
          alignment: Alignment.topCenter,
          child: GlassNavigationBar(
            title: const Text('Alone'),
            trailing: [_item('Alone top')],
            style: GlassNavigationBarStyle(brightness: brightness),
          ),
        ),
      ),
    );
    await tester.pumpWidget(bar(null));
    await tester.settleMotion();
    final glyph = _glyph(tester, 'Alone top');
    expect(glyph.color, isSameColorAs(_light));
    await tester.pumpWidget(bar(.dark));
    await tester.settleMotion();
    expect(_glyph(tester, 'Alone top'), same(glyph));
    expect(glyph.color, isSameColorAs(_dark));
    expect(_title(tester, 'Alone'), isSameColorAs(_dark));
  });

  testWidgets("a page's other traits reach its bars", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const set = GlassTraitsOverrideData(
      highContrast: true,
      boldText: true,
      reduceMotion: true,
      reduceTransparency: true,
      showBorders: true,
      reduceHighlighting: true,
      glassSliderPosition: 0.5,
    );
    late GlassTraits page;
    await tester.pumpWidget(
      _app(
        GlassTraitsOverride(
          data: set,
          child: Builder(
            builder: (context) {
              page = GlassTraits.of(context);
              return _page('Home');
            },
          ),
        ),
      ),
    );
    await tester.settleMotion();
    expect(page.boldText, isTrue);
    expect(_glyph(tester, 'Home top').traits, page);
    expect(_glyph(tester, 'Home bottom').traits, page);
  });

  testWidgets("custom content of a bar keeps the app's text color where its "
      'page sets no appearance', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const red = Color(0xFFFF0000);
    Widget home(Brightness? brightness) => _app(
      _in(
        brightness,
        const GlassPageScaffold(
          navigationBar: GlassNavigationBar(
            title: Text('Home'),
            trailing: [GlassBarCustomItem(child: Text('mine'))],
          ),
          child: SizedBox.expand(),
        ),
      ),
      text: const TextStyle(color: red),
    );
    await tester.pumpWidget(home(null));
    await tester.settleMotion();
    expect(_title(tester, 'mine'), red);
    await tester.pumpWidget(home(.dark));
    await tester.settleMotion();
    expect(_title(tester, 'mine'), isSameColorAs(_dark));
  });

  testWidgets("the look a page zooms out of an item's capsule with is in the "
      "bar's appearance wherever it draws", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final source = MotionSource();
    await tester.pumpWidget(
      _app(
        _in(
          .dark,
          _page('Home', trailing: [_item('zooms', zoomSource: source)]),
        ),
      ),
    );
    await tester.settleMotion();
    final look = zoomSourceOf(source)!.child;
    await tester.pumpWidget(_app(Center(child: look)));
    final surface = tester.element(find.byType(GlassSurface).first);
    expect(GlassTraits.of(surface).brightness, Brightness.dark);
  });

  testWidgets("a sheet shown from an item keeps what its page sets and "
      'follows the platform in the rest', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearAllTestValues);
    void light() => platform
      ..platformBrightnessTestValue = Brightness.light
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    void dark() => platform
      ..platformBrightnessTestValue = Brightness.dark
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        boldText: true,
        disableAnimations: true,
      );
    for (final own in [null, Brightness.dark]) {
      light();
      late BuildContext item;
      late BuildContext sheet;
      await tester.pumpWidget(
        _app(
          _in(
            own,
            _page(
              'Home',
              trailing: [
                GlassBarCustomItem(
                  child: Builder(
                    builder: (context) {
                      item = context;
                      return const SizedBox.square(dimension: 22);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.settleMotion();
      showGlassSheet<void>(
        context: item,
        builder: (context) {
          sheet = context;
          return const SizedBox.expand();
        },
      ).ignore();
      for (final change in [light, dark, light]) {
        change();
        await tester.settleMotion();
        final page = GlassTraits.of(
          tester.element(find.byType(GlassPageScaffold)),
        );
        final traits = GlassTraits.of(sheet);
        final dim = identical(change, dark);
        expect(page.brightness, dim ? Brightness.dark : own ?? .light);
        expect(traits.brightness, page.brightness);
        expect((page.boldText, page.reduceMotion), (dim, dim));
        expect((traits.boldText, traits.reduceMotion), (dim, dim));
        expect(LiquidGlassTheme.of(sheet).reduceMotion, dim);
        expect(traits.interfaceLevel, GlassInterfaceLevel.elevated);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the bar changes its items the same way whatever the '
      "appearance of the page it heads to", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<List<Object>> push(Brightness? next) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _app(
          _page('A', trailing: [const GlassBarSpacer(), _item('gone')]),
          navigator: navigator,
        ),
      );
      await tester.settleMotion();
      navigator.currentState!
          .push(
            GlassPageRoute<void>(builder: (_) => _in(next, _page('B'))),
          )
          .ignore();
      final seen = <Object>[];
      for (var i = 0; i < 30; i++) {
        await tester.pump(glassPumpStep);
        for (final probe in tester.probeGlassContainers(
          find.descendant(
            of: find.byType(GlassBarView),
            matching: find.byType(GlassContainer),
          ),
        )) {
          seen.add(
            [
              for (final body in probe.bodies)
                (body.frame.rect, body.opacity.toStringAsFixed(6)),
            ].toString(),
          );
        }
      }
      await tester.pumpWidget(const SizedBox());
      return seen;
    }

    final light = await push(null);
    expect(light.toSet(), hasLength(greaterThan(10)));
    expect(await push(.dark), light);
  });
}
