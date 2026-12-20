import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/solid_backdrop.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _present(
  WidgetTester tester,
  WidgetBuilder builder, {
  Brightness brightness = Brightness.light,
  GlassSheetStyle? style,
}) async {
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      pageRouteBuilder: <T>(settings, builder) =>
          GlassPageRoute<T>(builder: builder, settings: settings),
      builder: (context, child) => GlassTestScope(
        traits: GlassTraitsOverrideData(brightness: brightness),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Center(
          child: GestureDetector(
            onTap: () => unawaited(
              showGlassSheet<void>(
                context: context,
                detents: const [
                  GlassSheetDetent.medium,
                  GlassSheetDetent.large,
                ],
                style: style,
                builder: builder,
              ),
            ),
            child: const Text('present'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('present'));
  await tester.settleMotion();
}

Widget _sheetList(BuildContext context, List<Widget> children) => ListView(
  controller: GlassSheet.scrollControllerOf(context),
  children: children,
);

Finder _inRow(String title, Finder matching) => find.descendant(
  of: find.widgetWithText(GlassListRow, title),
  matching: matching,
);

GlassHighlightPaint _paint(WidgetTester tester, String title) =>
    tester.widget<GlassHighlightPaint>(
      _inRow(title, find.byType(GlassHighlightPaint)),
    );

// What [_Reader]s saw, one entry a build.
final _seen = <bool>[];

// The share the last [_Reader] built under.
ValueListenable<double>? _share;

class const _Reader() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final material = GlassMaterialContext.of(context);
    _share = material.glass;
    _seen.add(material.isGlass);
    return const SizedBox(height: 10);
  }
}

Widget _on(ValueListenable<double> glass, Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: GlassTestScope(
    child: GlassMaterialScope(glass: glass, child: child),
  ),
);

Widget _fill({
  GlassVibrancy? vibrancy = _vibrancy,
  ValueListenable<double>? strength,
}) => SizedBox(
  width: 100,
  height: 40,
  child: GlassVibrantFill(
    color: const Color(0xFFFF0000),
    vibrancy: vibrancy,
    strength: strength,
    child: const SizedBox.expand(key: _content),
  ),
);

const _vibrancy = GlassVibrancy(light: -15.3, dark: 15.3);
const _content = Key('content');

double _colourOpacity(WidgetTester tester) => tester
    .widget<MotionTransition>(
      find.ancestor(
        of: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == const Color(0xFFFF0000),
        ),
        matching: find.byType(MotionTransition),
      ),
    )
    .opacity!
    .value;

// Whether the last [_Reader] built for the share as it stands.
void _sameFrame() => expect(_seen.last, _share!.value > 0.5);

void main() {
  setUp(() {
    _seen.clear();
    _share = null;
  });

  test('a vibrancy shifts every channel by its light or dark levels', () {
    expect(_vibrancy.matrixOf(Brightness.light), [
      1, 0, 0, 0, -15.3, //
      0, 1, 0, 0, -15.3, //
      0, 0, 1, 0, -15.3, //
      0, 0, 0, 1, 0, //
    ]);
    expect(_vibrancy.matrixOf(Brightness.dark)[4], 15.3);
  });

  testWidgets('outside any scope content sits on an opaque fill, and a '
      'vibrant fill is its colour', (tester) async {
    late GlassMaterialContext material;
    GlassMaterialContext? maybe;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            material = GlassMaterialContext.of(context);
            maybe = GlassMaterialContext.maybeOf(context);
            return _fill();
          },
        ),
      ),
    );
    expect(maybe, isNull);
    expect(material, GlassMaterialContext.opaque);
    expect(material.isGlass, isFalse);
    expect(material.glass.value, 0);
    expect(find.byType(GlassBackdropFill), findsNothing);
    final box = tester.widget<ColoredBox>(
      find.ancestor(
        of: find.byKey(_content),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(box.color, const Color(0xFFFF0000));
  });

  testWidgets('an opaque scope tells glass below its color, or to read the '
      'screen without one; a scope on glass leaves the reads as they are', (
    tester,
  ) async {
    const card = Color(0xFF2C2C2E);
    final glass = ValueNotifier<double>(1);
    addTearDown(glass.dispose);
    late BuildContext inner;
    var builds = 0;
    final probe = StatefulBuilder(
      builder: (context, _) {
        inner = context;
        builds++;
        return const SizedBox();
      },
    );
    Future<void> pump(Widget Function(Widget child) scope) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GlassMaterialScope.opaque(
          color: card,
          child: scope(KeyedSubtree(key: _content, child: probe)),
        ),
      ),
    );

    await pump((child) => child);
    expect(GlassSolidBackdrop.colorOf(inner), card);
    expect(GlassMaterialContext.of(inner), GlassMaterialContext.opaque);

    await pump((child) => GlassMaterialScope(glass: glass, child: child));
    expect(GlassSolidBackdrop.colorOf(inner), card);
    expect(GlassMaterialContext.of(inner).isGlass, isTrue);
    final state = tester.state(find.byType(StatefulBuilder));

    await pump((child) => GlassMaterialScope.opaque(child: child));
    expect(GlassSolidBackdrop.colorOf(inner), isNull);
    expect(GlassMaterialContext.of(inner).isGlass, isFalse);

    await pump(
      (child) => GlassMaterialScope.opaque(
        color: const Color(0xFFFFFFFF),
        child: child,
      ),
    );
    expect(GlassSolidBackdrop.colorOf(inner), const Color(0xFFFFFFFF));
    expect(tester.state(find.byType(StatefulBuilder)), same(state));
    expect(builds, greaterThan(1));
  });

  testWidgets('an opaque card of a dynamic color gives glass below the '
      'value of the brightness it sits in', (tester) async {
    const card = GlassDynamicColor.withBrightness(
      color: Color(0xFFFFFFFF),
      darkColor: Color(0xFF1C1C1E),
    );
    late BuildContext inner;
    for (final (brightness, expected) in [
      (Brightness.light, const Color(0xFFFFFFFF)),
      (Brightness.dark, const Color(0xFF1C1C1E)),
    ]) {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(platformBrightness: brightness),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: GlassMaterialScope.opaque(
              color: card,
              child: Builder(
                builder: (context) {
                  inner = context;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(
        GlassSolidBackdrop.colorOf(inner)?.toARGB32(),
        expected.toARGB32(),
        reason: '$brightness',
      );
    }
  });

  testWidgets('content counts as on glass only above half of it, and '
      'rebuilds only as that changes', (tester) async {
    final glass = ValueNotifier<double>(1);
    addTearDown(glass.dispose);
    await tester.pumpWidget(_on(glass, const _Reader()));
    expect(_seen, [true]);
    for (final share in [0.9, 0.7, 0.51]) {
      glass.value = share;
      await tester.pump();
    }
    expect(_seen, [true]);
    glass.value = 0.5;
    await tester.pump();
    expect(_seen, [true, false]);
    glass.value = 0;
    await tester.pump();
    glass.value = 0.5000001;
    await tester.pump();
    expect(_seen, [true, false, true]);
  });

  testWidgets('a share set while the frame lays out turns the content in '
      'the next frame', (tester) async {
    final glass = ValueNotifier<double>(1);
    addTearDown(glass.dispose);
    var set = false;
    await tester.pumpWidget(
      _on(
        glass,
        Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                if (set) glass.value = 0;
                return const SizedBox();
              },
            ),
            const _Reader(),
          ],
        ),
      ),
    );
    set = true;
    tester.element(find.byType(LayoutBuilder)).markNeedsBuild();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(_seen, [true]);
    await tester.pump();
    expect(_seen, [true, false]);
  });

  testWidgets('a vibrant fill on a share of glass is the shifted glass '
      'with its colour faded in by the rest, following the share with no '
      'build', (tester) async {
    final glass = ValueNotifier<double>(0.75);
    addTearDown(glass.dispose);
    await tester.pumpWidget(_on(glass, _fill()));
    final backdrop = tester.widget<GlassBackdropFill>(
      find.byType(GlassBackdropFill),
    );
    expect(backdrop.matrix, _vibrancy.matrixOf(Brightness.light));
    expect(backdrop.fallback, const Color(0xFFFF0000));
    expect(backdrop.strength, isNull);
    expect(_colourOpacity(tester), 0.25);
    glass.value = 0.4;
    expect(_colourOpacity(tester), closeTo(0.6, 1e-12));
    expect(find.byKey(_content), findsOneWidget);
  });

  testWidgets('a vibrant fill with no vibrancy leaves the glass as it is', (
    tester,
  ) async {
    final glass = ValueNotifier<double>(1);
    addTearDown(glass.dispose);
    await tester.pumpWidget(_on(glass, _fill(vibrancy: null)));
    expect(find.byType(GlassBackdropFill), findsNothing);
    expect(_colourOpacity(tester), 0);
  });

  testWidgets('a vibrant fill at a strength is the shifted glass at that '
      'strength on glass, and its colour at that opacity off it', (
    tester,
  ) async {
    final glass = ValueNotifier<double>(1);
    final strength = ValueNotifier<double>(0.5);
    addTearDown(glass.dispose);
    addTearDown(strength.dispose);
    await tester.pumpWidget(_on(glass, _fill(strength: strength)));
    expect(
      tester.widget<GlassBackdropFill>(find.byType(GlassBackdropFill)).strength,
      same(strength),
    );
    expect(find.byType(MotionTransition), findsNothing);
    glass.value = 0.2;
    await tester.pump();
    expect(find.byType(GlassBackdropFill), findsNothing);
    expect(_colourOpacity(tester), 0.5);
    expect(find.byKey(_content), findsOneWidget);
  });

  testWidgets("an app's own scope makes a list card and its row's press "
      'glass, and plain once it is opaque', (tester) async {
    final glass = ValueNotifier<double>(1);
    addTearDown(glass.dispose);
    await tester.pumpWidget(
      _on(
        glass,
        ListView(
          children: [
            GlassListSection(
              children: [
                GlassListRow(title: const Text('row'), onPressed: () {}),
              ],
            ),
          ],
        ),
      ),
    );
    final card = tester
        .widgetList<GlassBackdropFill>(find.byType(GlassBackdropFill))
        .singleWhere((fill) => fill.strength == null);
    expect(card.matrix, _vibrancy.matrixOf(Brightness.light));
    expect(_inRow('row', find.byType(GlassBackdropFill)), findsOneWidget);
    expect(_paint(tester, 'row').pressColor, isNull);
    glass.value = 0;
    await tester.pump();
    expect(_inRow('row', find.byType(GlassBackdropFill)), findsNothing);
    expect(_paint(tester, 'row').pressColor, isNotNull);
  });

  group('in a floating sheet', () {
    testWidgets('a card that says it is opaque keeps a stock card plain', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      await _present(
        tester,
        (context) => _sheetList(context, [
          GlassMaterialScope.opaque(
            child: GlassListSection(
              children: [
                GlassListRow(title: const Text('row'), onPressed: () {}),
              ],
            ),
          ),
        ]),
      );
      expect(find.byType(GlassBackdropFill), findsNothing);
      expect(_paint(tester, 'row').pressColor, isNotNull);
    });

    testWidgets('its drag handle sits on its glass as its content does; its '
        'background, the glass itself, does not', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      bool? dragHandle;
      bool? background;
      await _present(
        tester,
        (context) => _sheetList(context, const [_Reader()]),
        style: GlassSheetStyle(
          dragHandleBuilder: (context, details) {
            dragHandle = GlassMaterialContext.of(context).isGlass;
            return const SizedBox.shrink();
          },
          backgroundBuilder: (context, details) {
            background = GlassMaterialContext.of(context).isGlass;
            return const SizedBox.shrink();
          },
        ),
      );
      expect(_seen.last, isTrue);
      expect(dragHandle, isTrue);
      expect(background, isFalse);
    });

    testWidgets('its content sits on glass, and once it docks on its opaque '
        'fill, rebuilding as it turns rather than with every frame', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      await _present(
        tester,
        (context) => _sheetList(context, const [_Reader()]),
      );
      expect(_seen, [true]);
      GlassSheet.of(
        tester.element(find.byType(_Reader)),
      ).animateTo(GlassSheetDetent.large);
      await tester.settleMotion();
      expect(_seen.first, isTrue);
      expect(_seen.last, isFalse);
      expect(
        _seen.length,
        lessThan(5),
        reason: 'a build with every frame of the docking would be dozens',
      );
    });

    for (final (how, dock) in [
      (
        'on its spring',
        (WidgetTester tester) async {
          GlassSheet.of(
            tester.element(find.byType(_Reader)),
          ).animateTo(GlassSheetDetent.large);
          for (var i = 0; i < 90; i++) {
            await tester.pump(glassPumpStep);
            _sameFrame();
          }
        },
      ),
      (
        'under a finger',
        (WidgetTester tester) async {
          final finger = await tester.startGesture(
            tester.getCenter(find.byType(_Reader)),
          );
          for (var i = 0; i < 40; i++) {
            await finger.moveBy(const Offset(0, -10));
            await tester.pump(glassPumpStep);
            _sameFrame();
          }
          await finger.up();
          for (var i = 0; i < 90; i++) {
            await tester.pump(glassPumpStep);
            _sameFrame();
          }
        },
      ),
    ]) {
      testWidgets('its content turns in the frame the sheet docks $how', (
        tester,
      ) async {
        GlassTestWindows.iPhone.apply(tester);
        await _present(
          tester,
          (context) => _sheetList(context, const [_Reader()]),
        );
        _sameFrame();
        await dock(tester);
        expect(_seen.last, isFalse);
      });
    }
    testWidgets('a row on a card of its own colour presses plain: its card '
        'is no glass', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await _present(
        tester,
        (context) => _sheetList(context, [
          GlassListSection(
            style: const GlassListStyle(
              backgroundColor: WidgetStatePropertyAll(Color(0xFFFFE0E0)),
            ),
            children: [
              GlassListRow(title: const Text('row'), onPressed: () {}),
            ],
          ),
        ]),
      );
      expect(find.byType(GlassBackdropFill), findsNothing);
      expect(_paint(tester, 'row').pressColor, isNotNull);
    });

    testWidgets('a row outside a section presses plain', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await _present(
        tester,
        (context) => _sheetList(context, [
          GlassListRow(title: const Text('row'), onPressed: () {}),
        ]),
      );
      expect(find.byType(GlassBackdropFill), findsNothing);
      expect(_paint(tester, 'row').pressColor, isNotNull);
    });

    testWidgets('a lifted card is plain while it is held, and its row '
        'follows the finger to where it drops', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      final ids = ['One', 'Two'];
      final moves = <(int, int)>[];
      await _present(
        tester,
        (context) => GlassListEditing(
          editing: true,
          child: _sheetList(context, [
            GlassListSection(
              ids: ids,
              onReorderItem: (from, to) => moves.add((from, to)),
              children: [
                for (final id in ids)
                  GlassListRow(
                    key: ValueKey(id),
                    title: Text(id),
                    id: id,
                  ),
              ],
            ),
          ]),
        ),
      );
      final section = find.byType(GlassListSection);
      Finder fills() => find.descendant(
        of: section,
        matching: find.byType(GlassBackdropFill),
      );
      expect(fills(), findsNWidgets(2));
      final row = find.widgetWithText(GlassListRow, 'One');
      final top = tester.getRect(row).top;
      final grip = _inRow('One', find.byType(RawGlassReorderHandle));
      final finger = await tester.startGesture(tester.getCenter(grip));
      await tester.pump();
      expect(fills(), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await finger.moveBy(const Offset(0, 10));
        await tester.pump(glassPumpStep);
      }
      expect(tester.getRect(row).top, moreOrLessEquals(top + 60, epsilon: 4));
      await finger.up();
      await tester.settleMotion();
      expect(moves, [(0, 1)]);
      expect(fills(), findsNWidgets(2));
    });

    testWidgets('in dark a card is the glass under it 0.06 lighter and a '
        "pressed row's further shift 0.05", (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await _present(
        tester,
        brightness: Brightness.dark,
        (context) => _sheetList(context, [
          GlassListSection(
            children: [
              GlassListRow(title: const Text('row'), onPressed: () {}),
            ],
          ),
        ]),
      );
      final fills = tester
          .widgetList<GlassBackdropFill>(find.byType(GlassBackdropFill))
          .toList();
      final card = fills.singleWhere((fill) => fill.strength == null);
      final press = fills.singleWhere((fill) => fill.strength != null);
      expect(card.matrix, [
        1, 0, 0, 0, 15.3, //
        0, 1, 0, 0, 15.3, //
        0, 0, 1, 0, 15.3, //
        0, 0, 0, 1, 0, //
      ]);
      expect(press.matrix, [
        1, 0, 0, 0, 12.75, //
        0, 1, 0, 0, 12.75, //
        0, 0, 1, 0, 12.75, //
        0, 0, 0, 1, 0, //
      ]);
    });
  });
}
