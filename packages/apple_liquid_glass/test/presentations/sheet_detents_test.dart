import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Future<void> _present(
  WidgetTester tester, {
  required List<GlassSheetDetent> detents,
  WidgetBuilder builder = sheetContent,
  GlassSheetDetent? initialDetent,
  GlassSheetDetent? largestUndimmedDetent,
  GlassSheetController? controller,
  ValueChanged<GlassSheetDetent>? onDetentChanged,
}) => presentSheet(
  tester,
  (context) => showGlassSheet<void>(
    context: context,
    builder: builder,
    detents: detents,
    initialDetent: initialDetent,
    largestUndimmedDetent: largestUndimmedDetent,
    controller: controller,
    onDetentChanged: onDetentChanged,
  ),
);

Widget _list(String name) => ListView.builder(
  itemCount: 40,
  itemBuilder: (context, i) => SizedBox(height: 50, child: Text('$name $i')),
);

void main() {
  testWidgets('setDetents keeps the detent the sheet rests at by equality, '
      "else moves to the one asked for on the sheet's spring, else to the "
      'nearest by height, and largestUndimmedDetent reads back', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    var heard = 0;
    controller.addListener(() => heard++);
    final picked = <GlassSheetDetent>[];
    await _present(
      tester,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      initialDetent: GlassSheetDetent.large,
      controller: controller,
      onDetentChanged: picked.add,
    );
    final large = sheetRect(tester);
    const quarter = GlassSheetDetent.fraction(0.25);
    controller.setDetents(
      const [quarter, GlassSheetDetent.medium, GlassSheetDetent.large],
      largestUndimmedDetent: GlassSheetDetent.medium,
    );
    await tester.settleMotion();
    expect(controller.detent, GlassSheetDetent.large);
    expect(sheetRect(tester).top, moreOrLessEquals(large.top, epsilon: 0.01));
    expect(heard, 0);
    expect(controller.detents, const [
      quarter,
      GlassSheetDetent.medium,
      GlassSheetDetent.large,
    ]);
    expect(sheetOf(tester).largestUndimmedDetent, GlassSheetDetent.medium);

    controller.setDetents(
      const [quarter, GlassSheetDetent.medium],
      selected: quarter,
      largestUndimmedDetent: controller.largestUndimmedDetent,
    );
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    final moving = sheetRect(tester).top;
    expect(moving, greaterThan(large.top + 1));
    await tester.settleMotion();
    final low = sheetRect(tester).top;
    expect(moving, lessThan(low - 1));
    expect(controller.detent, quarter);
    expect(heard, 1);
    expect(picked, isEmpty);
    expect(controller.largestUndimmedDetent, GlassSheetDetent.medium);

    sheetOf(tester).setDetents(const [
      GlassSheetDetent.height(150),
      GlassSheetDetent.height(500),
    ]);
    await tester.settleMotion();
    expect(controller.detent, const GlassSheetDetent.height(150));
    expect(controller.largestUndimmedDetent, isNull);
    expect(picked, isEmpty);
  });

  testWidgets('a bare vertical list in a sheet moves the sheet at its top', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      builder: (context) =>
          SizedBox.expand(key: sheetContentKey, child: _list('row')),
    );
    final rest = sheetRect(tester).top;
    final gesture = await tester.startGesture(Offset(201, rest + 120));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump(glassPumpStep);
    }
    expect(sheetRect(tester).top, greaterThan(rest + 60));
    await gesture.up();
    await tester.settleMotion();
  }, variant: const TargetPlatformVariant({.android, .iOS}));

  testWidgets('on a desktop two lists in a sheet attach to no primary '
      'controller, so a scroll intent from outside them stays disabled', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext outside;
    await _present(
      tester,
      detents: const [GlassSheetDetent.large],
      builder: (context) => Column(
        key: sheetContentKey,
        children: [
          Focus(
            autofocus: true,
            child: Builder(
              builder: (context) {
                outside = context;
                return const Text('title');
              },
            ),
          ),
          Expanded(
            child: PageView(
              allowImplicitScrolling: true,
              children: [_list('first'), _list('second')],
            ),
          ),
        ],
      ),
    );
    expect(find.text('second 0', skipOffstage: false), findsOneWidget);
    expect(
      Actions.maybeInvoke(
        outside,
        const ScrollIntent(direction: AxisDirection.down),
      ),
      isNull,
    );
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a custom detent reads its container and size classes, and one '
      'that turns inactive leaves the sheet at the nearest active detent '
      'until it comes back', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    final read = <GlassSheetDetentContext>[];
    final tall = GlassSheetDetent.custom((context) {
      read.add(context);
      return context.container.width > context.container.height ? null : 300;
    }, identifier: 'tall only');
    final picked = <GlassSheetDetent>[];
    await _present(
      tester,
      detents: [tall, GlassSheetDetent.medium, GlassSheetDetent.large],
      onDetentChanged: picked.add,
    );
    expect(read.last.horizontalSizeClass, GlassSizeClass.regular);
    expect(read.last.verticalSizeClass, GlassSizeClass.regular);
    expect(read.last.container, const Size(834, 1210));
    expect(sheetOf(tester).detent, tall);
    final portrait = sheetRect(tester).height;

    iPadWindow(const Size(1210, 834)).apply(tester);
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);
    expect(sheetRect(tester).height, greaterThan(portrait + 50));

    GlassTestWindows.iPadPro11.apply(tester);
    await tester.settleMotion();
    expect(sheetOf(tester).detent, tall);
    expect(sheetRect(tester).height, moreOrLessEquals(portrait, epsilon: 0.5));
    expect(picked, isEmpty);
  });

  testWidgets('a resolver that changes its answer moves the sheet at '
      'invalidateDetents, not at the next unrelated rebuild', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var small = true;
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    final low = GlassSheetDetent.custom(
      (context) => small ? 200 : null,
      identifier: 'low',
    );
    await _present(
      tester,
      controller: controller,
      detents: [low, GlassSheetDetent.medium],
    );
    final before = sheetRect(tester);
    small = false;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.settleMotion();
    expect(sheetRect(tester), before);
    expect(controller.detent, low);
    controller.invalidateDetents();
    await tester.settleMotion();
    expect(controller.detent, GlassSheetDetent.medium);
    expect(sheetRect(tester).height, greaterThan(before.height + 100));
  });

  testWidgets("a custom detent follows another detent's value", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      detents: const [GlassSheetDetent.medium],
      builder: (context) => const SizedBox.expand(key: sheetContentKey),
    );
    final medium = sheetRect(tester).height;
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.settleMotion();
    await _present(
      tester,
      detents: [
        GlassSheetDetent.custom(
          (context) => context.resolvedValueOf(GlassSheetDetent.medium)! / 2,
          identifier: 'half the medium',
        ),
      ],
    );
    const bottom = 34 * 386 / 402;
    expect(
      sheetRect(tester).height - bottom,
      moreOrLessEquals((medium - bottom) / 2, epsilon: 0.5),
    );
  });

  testWidgets('a sheet whose every detent turns inactive reports it and keeps '
      'the heights it last resolved', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var active = true;
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    await _present(
      tester,
      controller: controller,
      detents: [
        GlassSheetDetent.custom(
          (context) => active ? 300 : null,
          identifier: 'while active',
        ),
      ],
    );
    final before = sheetRect(tester);
    active = false;
    controller.invalidateDetents();
    await tester.pump(glassPumpStep);
    expect(tester.takeException(), isFlutterError);
    await tester.settleMotion();
    expect(sheetRect(tester), before);
  });
}
