import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/solid_backdrop.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart';

typedef _Seen = ({Color? accent, bool reduceTransparency, bool reduceMotion});

_Seen _seen(BuildContext context) => (
  accent: GlassTheme.primaryColorOf(context),
  reduceTransparency: GlassTraits.of(context).reduceTransparency,
  reduceMotion: MotionTraitsOverride.of(context).reduceMotion,
);

const _accent = Color(0xFFFF2D55);

void main() {
  Future<BuildContext> pump(WidgetTester tester) async {
    late BuildContext source;
    await tester.pumpWidget(
      GlassTestApp(
        home: GlassTheme(
          data: const GlassThemeData(primaryColor: _accent),
          child: GlassTraitsOverride(
            data: const GlassTraitsOverrideData(
              reduceTransparency: true,
            ),
            child: MotionTraitsOverride(
              reduceMotion: true,
              child: Builder(
                builder: (context) {
                  source = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      ),
    );
    return source;
  }

  const expected = (
    accent: _accent,
    reduceTransparency: true,
    reduceMotion: true,
  );

  testWidgets("a sheet's content keeps the theme, the traits and the motion "
      'preferences around where it was shown from', (tester) async {
    final source = await pump(tester);
    _Seen? seen;
    unawaited(
      showGlassSheet<void>(
        context: source,
        builder: (context) {
          seen = _seen(context);
          return const SizedBox();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(seen, expected);
  });

  testWidgets('a sheet shown from under a nested theme keeps it and follows '
      "a change of the root's theme", (tester) async {
    late BuildContext source;
    Widget app(Color accent) => GlassTestApp(
      theme: GlassThemeData(primaryColor: accent, fontFamily: 'Root'),
      home: GlassTheme(
        data: const GlassThemeData(fontFamily: 'Nested'),
        child: Builder(
          builder: (context) {
            source = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    await tester.pumpWidget(app(const Color(0xFF000001)));
    GlassThemeData? seen;
    unawaited(
      showGlassSheet<void>(
        context: source,
        builder: (context) {
          seen = GlassTheme.of(context);
          return const SizedBox();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(
      (seen?.primaryColor, seen?.fontFamily),
      (const Color(0xFF000001), 'Nested'),
    );

    await tester.pumpWidget(app(_accent));
    await tester.pumpAndSettle();
    expect((seen?.primaryColor, seen?.fontFamily), (_accent, 'Nested'));
  });

  testWidgets("a popover's content keeps them too", (tester) async {
    final source = await pump(tester);
    _Seen? seen;
    unawaited(
      showGlassPopover<void>(
        context: source,
        anchor: const GlassAnchor.rect(Rect.fromLTWH(100, 100, 40, 40)),
        adaptation: GlassPopoverAdaptation.none,
        builder: (context) {
          seen = _seen(context);
          return const SizedBox(width: 100, height: 100);
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(seen, expected);
  });

  testWidgets('a sheet shown from under two nested doors keeps both and '
      'follows the root as it changes', (tester) async {
    late BuildContext source;
    Widget app(double slider) => GlassTestApp(
      traits: GlassTraitsOverrideData(glassSliderPosition: slider),
      home: GlassTraitsOverride(
        data: const GlassTraitsOverrideData(reduceTransparency: true),
        child: GlassTraitsOverride(
          data: const GlassTraitsOverrideData(brightness: Brightness.dark),
          child: Builder(
            builder: (context) {
              source = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(0.2));
    late GlassTraits seen;
    late Brightness media;
    unawaited(
      showGlassSheet<void>(
        context: source,
        builder: (context) {
          seen = GlassTraits.of(context);
          media = MediaQuery.platformBrightnessOf(context);
          return const SizedBox();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(seen.reduceTransparency, isTrue);
    expect(seen.brightness, Brightness.dark);
    expect(media, Brightness.dark);
    expect(seen.glassSliderPosition, 0.2);
    await tester.pumpWidget(app(0.6));
    await tester.pump();
    expect(seen.glassSliderPosition, 0.6);
    expect(seen.reduceTransparency, isTrue);
    expect(seen.brightness, Brightness.dark);
  });

  Future<BuildContext> plain(WidgetTester tester, {Widget? home}) async {
    late BuildContext source;
    await tester.pumpWidget(
      GlassTestApp(
        home:
            home ??
            Builder(
              builder: (context) {
                source = context;
                return const SizedBox.expand();
              },
            ),
      ),
    );
    return home == null ? source : tester.element(find.byWidget(home));
  }

  GlassInterfaceLevel levelOf(WidgetTester tester, Finder finder) =>
      GlassTraits.of(tester.element(finder)).interfaceLevel;

  testWidgets('a sheet, a popover and an alert raise the interface level of '
      'their content, and a full screen shown from a sheet is back at base', (
    tester,
  ) async {
    final source = await plain(tester);
    late BuildContext sheet;
    unawaited(
      showGlassSheet<void>(
        context: source,
        builder: (context) {
          sheet = context;
          return const Text('sheet');
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(levelOf(tester, find.text('sheet')), GlassInterfaceLevel.elevated);
    expect(
      tester.widget<Text>(find.text('sheet')).style,
      isNull,
      reason: "the default text is the place's",
    );
    final sheetText = DefaultTextStyle.of(tester.element(find.text('sheet')));
    expect(sheetText.style.fontSize, 17);
    expect(
      sheetText.style.color,
      GlassDynamicColor.resolve(GlassColors.label, sheet),
    );

    unawaited(
      showGlassFullScreen<void>(
        context: sheet,
        builder: (context) => const Text('full'),
      ),
    );
    await tester.pumpAndSettle();
    expect(levelOf(tester, find.text('full')), GlassInterfaceLevel.base);

    final page = await plain(tester);
    unawaited(
      showGlassPopover<void>(
        context: page,
        anchor: const GlassAnchor.rect(Rect.fromLTWH(100, 100, 40, 40)),
        builder: (context) => const Text('popover'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      levelOf(tester, find.text('popover')),
      GlassInterfaceLevel.elevated,
    );

    final alertFrom = await plain(tester);
    unawaited(showGlassAlert(context: alertFrom, title: const Text('alert')));
    await tester.pumpAndSettle();
    expect(levelOf(tester, find.text('alert')), GlassInterfaceLevel.elevated);
  });

  testWidgets("a menu opened from a list row's trailing control draws its "
      "glass from the screen, not from the card's color, and keeps its "
      "presenter's level", (tester) async {
    final controller = GlassMenuController();
    await plain(
      tester,
      home: Align(
        alignment: Alignment.topCenter,
        child: GlassListSection(
          children: [
            GlassListRow(
              title: const Text('Row'),
              accessories: [
                GlassListAccessory.custom(
                  GlassMenuAnchor(
                    controller: controller,
                    menuChildren: [
                      GlassMenuItem(title: 'Copy', onPressed: () {}),
                    ],
                    builder: (context, controller, child) => const Text('More'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final control = tester.element(find.text('More'));
    expect(GlassSolidBackdrop.colorOf(control), isNotNull);
    controller.open();
    await tester.pumpAndSettle();
    final item = tester.element(find.text('Copy'));
    expect(GlassSolidBackdrop.colorOf(item), isNull);
    expect(GlassMaterialContext.of(item).isGlass, isFalse);
    expect(levelOf(tester, find.text('Copy')), GlassInterfaceLevel.base);
  });

  testWidgets("a menu opened from a sheet keeps the sheet's raised level", (
    tester,
  ) async {
    final source = await plain(tester);
    final controller = GlassMenuController();
    unawaited(
      showGlassSheet<void>(
        context: source,
        builder: (context) => GlassMenuAnchor(
          controller: controller,
          menuChildren: [GlassMenuItem(title: 'Copy', onPressed: () {})],
          builder: (context, controller, child) => const Text('More'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    controller.open();
    await tester.pumpAndSettle();
    expect(levelOf(tester, find.text('Copy')), GlassInterfaceLevel.elevated);
  });

  testWidgets("a tooltip's text does not take the style around the control "
      'it names', (tester) async {
    macWindow.apply(tester);
    await plain(
      tester,
      home: Center(
        child: DefaultTextStyle(
          style: const TextStyle(fontWeight: FontWeight.w700),
          maxLines: 1,
          child: GlassTooltip(
            message: 'New letter',
            child: Container(
              key: const Key('named'),
              width: 44,
              height: 44,
              color: const Color(0xFF3478F6),
            ),
          ),
        ),
      ),
    );
    await tester.showGlassTooltip(find.byKey(const Key('named')));
    final tip = DefaultTextStyle.of(tester.element(find.text('New letter')));
    expect(tip.style.fontWeight, isNot(FontWeight.w700));
    expect(tip.maxLines, isNull);
  });

  testWidgets('a sheet carries the renderer of where it was shown', (
    tester,
  ) async {
    late BuildContext source;
    await plain(
      tester,
      home: GlassRendererScope(
        renderer: const LiquidGlassRenderer(),
        child: Builder(
          builder: (context) {
            source = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    GlassRenderer? seen;
    unawaited(
      showGlassSheet<void>(
        context: source,
        builder: (context) {
          seen = GlassRendererScope.of(context);
          return const SizedBox();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(seen, isA<LiquidGlassRenderer>());
  });
}
