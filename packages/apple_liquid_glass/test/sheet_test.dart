import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/rendering.dart';

import 'presentations/support.dart';

Widget _list(BuildContext context) => ListView.builder(
  key: sheetContentKey,
  controller: GlassSheet.scrollControllerOf(context),
  itemCount: 50,
  itemBuilder: (context, i) => SizedBox(height: 50, child: Text('row $i')),
);

// A phone with a Home button: no home indicator, a 20 point status bar.
const _homeButtonPhone = GlassTestWindow(
  'iPhone with a Home button',
  size: Size(375, 667),
  padding: EdgeInsets.only(top: 20),
  devicePixelRatio: 2,
);

// Holds a finger down for 90 frames: a held finger keeps the motion from
// resting, so the wait is counted.
Future<void> _hold(WidgetTester tester) => tester.pumpMotionFrames(90);

Future<void> _present(
  WidgetTester tester,
  WidgetBuilder builder, {
  List<GlassSheetDetent> detents = const [
    GlassSheetDetent.medium,
    GlassSheetDetent.large,
  ],
  GlassSheetDetent? largestUndimmedDetent,
  bool showDragHandle = false,
  bool isDismissible = true,
  ValueChanged<GlassSheetDetent>? onDetentChanged,
  VoidCallback? onDismissAttempt,
  ValueChanged<Object?>? onResult,
  VoidCallback? onPageTap,
  Brightness brightness = Brightness.light,
  String? semanticLabel,
  GlassSheetStyle? style,
  GlassSheetController? controller,
  bool scalesOnTouch = true,
  GlassTestKeyboard? keyboardReader,
}) => presentSheet(
  tester,
  (context) => showGlassSheet<String>(
    context: context,
    builder: builder,
    detents: detents,
    largestUndimmedDetent: largestUndimmedDetent,
    showDragHandle: showDragHandle,
    isDismissible: isDismissible,
    scalesOnTouch: scalesOnTouch,
    semanticLabel: semanticLabel,
    onDetentChanged: onDetentChanged,
    onDismissAttempt: onDismissAttempt,
    style: style,
    controller: controller,
  ).then((value) => onResult?.call(value)),
  traits: GlassTraitsOverrideData(brightness: brightness),
  keyboardReader: keyboardReader,
  onPageTap: onPageTap,
);

bool _docked(WidgetTester tester, Color color) => tester
    .elementList(find.byType(GlassGround))
    .any(
      (e) =>
          isShown(e) &&
          (e.widget as GlassGround).color.toARGB32() == color.toARGB32(),
    );

void main() {
  testWidgets('a sheet shown from a docked sheet stacks on it: the lower one '
      'recedes, a band of it shows above, and the page keeps one dim', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext lower;
    await _present(
      tester,
      (context) {
        lower = context;
        return sheetContent(context);
      },
      detents: const [GlassSheetDetent.large],
    );
    expect(sheetRect(tester).top, moreOrLessEquals(62, epsilon: 0.5));
    unawaited(
      showGlassSheet<void>(
        context: lower,
        builder: (context) =>
            const SizedBox.expand(key: Key('upper'), child: Text('upper')),
      ),
    );
    await tester.settleMotion();
    const scale = 1 - 32 / 402;
    final receded = sheetRect(tester);
    expect(receded.width, moreOrLessEquals(402 * scale, epsilon: 0.5));
    expect(receded.left, moreOrLessEquals(16, epsilon: 0.5));
    expect(receded.top, moreOrLessEquals(62, epsilon: 0.5));
    expect(
      tester.getRect(find.byKey(const Key('upper'))).top,
      moreOrLessEquals(72, epsilon: 0.5),
    );
    expect(
      pageDims,
      findsOneWidget,
      reason: 'the stacked sheet adds no page dim',
    );

    Navigator.of(lower).pop();
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402, epsilon: 0.5));
  });

  for (final sides in [0.0, 8.0]) {
    testWidgets('on a phone wider than 402 points a docked sheet recedes by '
        '20 on each side, by 16 where the window has a safe area on both '
        'sides (sides $sides)', (tester) async {
      GlassTestWindow(
        '440 x 956, sides $sides',
        size: const Size(440, 956),
        padding: EdgeInsets.fromLTRB(sides, 62, sides, 34),
      ).apply(tester);
      late BuildContext lower;
      await _present(
        tester,
        (context) {
          lower = context;
          return sheetContent(context);
        },
        detents: const [GlassSheetDetent.large],
      );
      final width = sheetRect(tester).width;
      unawaited(
        showGlassSheet<void>(
          context: lower,
          builder: (context) => const SizedBox.expand(child: Text('upper')),
        ),
      );
      await tester.settleMotion();
      final margin = sides > 0 ? 16.0 : 20.0;
      expect(
        sheetRect(tester).width,
        moreOrLessEquals(width - 2 * margin, epsilon: 0.5),
      );
    });
  }

  testWidgets("the lower sheet's top stays at the band while it recedes, its "
      'scale riding the stacked sheet in; a medium sheet over it presses it '
      'back only once it grows to large', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext lower;
    await _present(
      tester,
      (context) {
        lower = context;
        return sheetContent(context);
      },
      detents: const [GlassSheetDetent.large],
    );
    unawaited(
      showGlassSheet<void>(
        context: lower,
        builder: (context) =>
            const SizedBox.expand(key: Key('upper'), child: Text('upper')),
      ),
    );
    var narrowest = 402.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final receding = sheetRect(tester);
      expect(receding.top, moreOrLessEquals(62, epsilon: 0.05), reason: '$i');
      expect(receding.width, lessThanOrEqualTo(narrowest + 0.01));
      narrowest = receding.width;
    }
    Navigator.of(lower).pop();
    await tester.settleMotion();

    final controller = GlassSheetController();
    unawaited(
      showGlassSheet<void>(
        context: lower,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        controller: controller,
        builder: (context) =>
            const SizedBox.expand(key: Key('upper'), child: Text('upper')),
      ),
    );
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402, epsilon: 0.5));
    controller.animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(402 - 32, epsilon: 0.5));
  });

  testWidgets('while a finger holds a sheet stacked on a large one, the lower '
      'one recedes by the perspective law, further than the upper has come '
      'in, its top rising by the lead; let go, it moves straight in step with '
      'the upper (iOS 27.2 simulator)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext lower;
    await _present(
      tester,
      (context) {
        lower = context;
        return sheetContent(context);
      },
      detents: const [GlassSheetDetent.large],
    );
    unawaited(
      showGlassSheet<void>(
        context: lower,
        builder: (context) =>
            const SizedBox.expand(key: Key('upper'), child: Text('upper')),
      ),
    );
    await tester.settleMotion();
    double depth() =>
        (874 - tester.getRect(find.byKey(const Key('upper'))).top) / 802;
    double perspective(double depth) =>
        2 * (1 - math.pow(0.5, depth).toDouble());
    double width(double recede) => 402 - 32 * recede;

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('upper')),
    );
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump(glassPumpStep);
    }
    for (var i = 0; i < 10; i++) {
      await tester.pump(glassPumpStep);
    }
    final held = depth();
    expect(held, inInclusiveRange(0.55, 0.75));
    final recede = perspective(held);
    expect(
      sheetRect(tester).width,
      moreOrLessEquals(width(recede), epsilon: 0.05),
    );
    expect(width(held) - sheetRect(tester).width, greaterThan(1));
    expect(
      sheetRect(tester).top,
      moreOrLessEquals(62 - 10 * (recede - held), epsilon: 0.05),
    );

    final left = sheetRect(tester).width;
    await gesture.up();
    for (var i = 0; i < 40; i++) {
      await tester.pump(glassPumpStep);
      final d = depth();
      final chord = left + (width(1) - left) * (d - held) / (1 - held);
      expect(
        sheetRect(tester).width,
        moreOrLessEquals(chord, epsilon: 0.05),
        reason: 'frame $i at depth $d',
      );
    }
    await tester.settleMotion();
    expect(depth(), moreOrLessEquals(1, epsilon: 1e-3));
    expect(sheetRect(tester).width, moreOrLessEquals(width(1), epsilon: 0.05));
    expect(sheetRect(tester).top, moreOrLessEquals(62, epsilon: 0.05));
  });

  testWidgets('a middle sheet rises by the band as a third comes in over it, '
      'so the band above the third shows the middle one (iOS 27.2 simulator: '
      'its top at 62)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext lower;
    late BuildContext middle;
    await _present(
      tester,
      (context) {
        lower = context;
        return sheetContent(context);
      },
      detents: const [GlassSheetDetent.large],
    );
    unawaited(
      showGlassSheet<void>(
        context: lower,
        builder: (context) {
          middle = context;
          return const SizedBox.expand(key: Key('middle'));
        },
      ),
    );
    await tester.settleMotion();
    Rect middleRect() => tester.getRect(find.byKey(const Key('middle')));
    expect(middleRect().top, moreOrLessEquals(72, epsilon: 0.5));
    unawaited(
      showGlassSheet<void>(
        context: middle,
        builder: (context) => const SizedBox.expand(key: Key('top')),
      ),
    );
    await tester.settleMotion();
    expect(middleRect().top, moreOrLessEquals(62, epsilon: 0.5));
    expect(middleRect().width, moreOrLessEquals(402 - 32, epsilon: 0.5));
    expect(
      tester.getRect(find.byKey(const Key('top'))).top,
      moreOrLessEquals(72, epsilon: 0.5),
    );
  });

  testWidgets('a third sheet deepens the cover over the lowest from 0.12 to '
      '0.16 in step with its own dim, the middle one under 0.12 (iOS 27.2 '
      'simulator: 0.2 / 0.16 / 0.12)', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext lower;
    late BuildContext middle;
    await _present(
      tester,
      (context) {
        lower = context;
        return sheetContent(context);
      },
      detents: const [GlassSheetDetent.large],
    );
    unawaited(
      showGlassSheet<void>(
        context: lower,
        builder: (context) {
          middle = context;
          return const SizedBox.expand(key: Key('middle'));
        },
      ),
    );
    await tester.settleMotion();
    RenderObject sheet(Finder content) {
      var node = tester.renderObject(content);
      while (node.runtimeType.toString() != '_RenderSheetBox') {
        node = node.parent!;
      }
      return node;
    }

    PaintPattern covers(double alpha) => paints
      ..something((method, arguments) {
        if (method != #drawRect) return false;
        final color = (arguments[1] as Paint).color;
        return color.r == 0 && (color.a - alpha).abs() < 1e-6;
      });
    expect(sheet(find.byKey(sheetContentKey)), covers(0.12));

    unawaited(
      showGlassSheet<void>(
        context: middle,
        builder: (context) => const SizedBox.expand(key: Key('top')),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(
      sheet(find.byKey(sheetContentKey)),
      isNot(covers(0.16)),
      reason: 'the cover deepens with the third sheet, not at once',
    );
    await tester.settleMotion();
    expect(sheet(find.byKey(sheetContentKey)), covers(0.16));
    expect(sheet(find.byKey(const Key('middle'))), covers(0.12));

    Navigator.of(middle).pop();
    await tester.settleMotion();
    expect(sheet(find.byKey(sheetContentKey)), covers(0.12));
  });

  testWidgets('on a phone with a Home button a stacked sheet docks 20 points '
      'below the one it stacks on, the top offset there', (tester) async {
    _homeButtonPhone.apply(tester);
    late BuildContext lower;
    await _present(tester, (context) {
      lower = context;
      return sheetContent(context);
    }, detents: const [GlassSheetDetent.large]);
    expect(sheetRect(tester).top, moreOrLessEquals(20, epsilon: 0.5));
    unawaited(
      showGlassSheet<void>(
        context: lower,
        builder: (context) =>
            const SizedBox.expand(key: Key('upper'), child: Text('upper')),
      ),
    );
    await tester.settleMotion();
    expect(
      tester.getRect(find.byKey(const Key('upper'))).top,
      moreOrLessEquals(40, epsilon: 0.5),
    );
  });

  testWidgets('a sheet stacked under another dims only inside its corners, '
      'also after a backdrop filter over its scrolled content', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<List<int>> corner({required bool filtered}) async {
      late BuildContext lower;
      await tester.pumpWidget(const SizedBox());
      await _present(tester, (context) {
        lower = context;
        return Stack(
          children: [
            _list(context),
            if (filtered)
              const Positioned(
                left: 100,
                top: 200,
                width: 100,
                height: 40,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ColorFilter.matrix([
                      1, 0, 0, 0, 120, //
                      0, 1, 0, 0, 0, //
                      0, 0, 1, 0, 0, //
                      0, 0, 0, 1, 0,
                    ]),
                    child: SizedBox.expand(),
                  ),
                ),
              ),
          ],
        );
      }, detents: const [GlassSheetDetent.large]);
      unawaited(
        showGlassSheet<void>(
          context: lower,
          builder: (context) => const SizedBox.expand(),
        ),
      );
      await tester.settleMotion();
      final root = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
      final image = (await tester.runAsync(
        () => root.toImage(Offset.zero & const Size(402, 874) * 3),
      ))!;
      final bytes = (await tester.runAsync(image.toByteData))!;
      // Just inside the receded sheet's rect, outside its rounded corner.
      final at = (63 * 3 * image.width + 17 * 3) * 4;
      image.dispose();
      return [for (var i = 0; i < 3; i++) bytes.getUint8(at + i)];
    }

    expect(
      await corner(filtered: true),
      await corner(filtered: false),
      reason: 'past a backdrop read in the content the dim keeps the shape',
    );
  });

  test('a preferred corner radius takes every corner of a floating sheet, '
      'where the display law gave the bottom ones', () {
    final motion = SheetMotion(
      heights: const [400, 800],
      width: 402,
      initial: 0,
    )..preferredRadius = 20;
    expect(motion.floatingRadius, 20);
    expect(motion.bottomRadius, 20);
    motion.preferredRadius = null;
    expect(motion.floatingRadius, 62 - 8);
  });

  testWidgets('a sheet presents with a corner radius of its own', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.medium],
      style: const GlassSheetStyle(cornerRadius: 20),
    );
    expect(find.text('sheet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onDismissed runs once the sheet has gone, after its future '
      'completed at the start of the close', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var dismissed = 0;
    var completed = false;
    await presentSheet(
      tester,
      (context) => showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.medium],
        onDismissed: () => dismissed++,
        builder: sheetContent,
      ).then((_) => completed = true),
    );
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.pump(glassPumpStep);
    expect(completed, isTrue);
    expect(dismissed, 0);
    await tester.settleMotion();
    expect(dismissed, 1);
  });

  testWidgets('invalidateDetents resolves a custom detent again and the '
      'sheet moves to its new height', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var height = 300.0;
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    await presentSheet(
      tester,
      (context) => showGlassSheet<void>(
        context: context,
        controller: controller,
        detents: [
          GlassSheetDetent.custom(
            (context) => height,
            identifier: 'notes',
          ),
        ],
        builder: sheetContent,
      ),
    );
    final before = sheetRect(tester).height;
    height = 400;
    await tester.settleMotion();
    expect(sheetRect(tester).height, before);
    controller.invalidateDetents();
    await tester.settleMotion();
    expect(
      sheetRect(tester).height,
      moreOrLessEquals(before + 100 * 386 / 402, epsilon: 0.1),
    );
  });

  testWidgets('a controller reads and sets the detent from outside while '
      'the sheet is up, and hears every change', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    final heard = <GlassSheetDetent>[];
    controller.addListener(() => heard.add(controller.detent));
    final picked = <GlassSheetDetent>[];
    expect(controller.isAttached, isFalse);
    await _present(
      tester,
      sheetContent,
      showDragHandle: true,
      controller: controller,
      onDetentChanged: picked.add,
    );
    expect(controller.isAttached, isTrue);
    expect(controller.detent, GlassSheetDetent.medium);
    controller.animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(controller.detent, GlassSheetDetent.large);
    expect(sheetRect(tester).top, moreOrLessEquals(62, epsilon: 0.05));
    await tester.tapAt(sheetRect(tester).topCenter + const Offset(0, 4));
    await tester.settleMotion();
    expect(heard, [GlassSheetDetent.large, GlassSheetDetent.medium]);
    expect(picked, [GlassSheetDetent.medium]);
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.settleMotion();
    expect(controller.isAttached, isFalse);
    controller.animateTo(GlassSheetDetent.large);
  });

  testWidgets('presents at the medium detent, floating, and docks at large', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, sheetContent, showDragHandle: true);
    final medium = sheetRect(tester);
    expect(medium.left, moreOrLessEquals(8, epsilon: 0.05));
    expect(medium.right, moreOrLessEquals(394, epsilon: 0.05));
    expect(medium.bottom, moreOrLessEquals(866, epsilon: 0.05));
    expect(medium.height, moreOrLessEquals(469.68 * 386 / 402, epsilon: 0.1));
    final sheet = sheetOf(tester);
    expect(sheet.detent, GlassSheetDetent.medium);
    sheet.animateTo(GlassSheetDetent.large);
    final settled = await tester.settleMotion();
    final large = sheetRect(tester);
    expect(large.top, moreOrLessEquals(62, epsilon: 0.05));
    expect(large.width, moreOrLessEquals(402, epsilon: 0.05));
    expect(sheet.detent, GlassSheetDetent.large);
    expect(settled, lessThan(90), reason: 'rests within 90 frames');
  });

  testWidgets('on a phone in landscape every detent covers the whole window, '
      'docked, with no drag handle, and turned upright the sheet floats at its '
      'detent again', (tester) async {
    GlassTestWindows.iPhoneLandscape.apply(tester);
    final changes = <GlassSheetDetent>[];
    Object? result = 'pending';
    await _present(
      tester,
      sheetContent,
      showDragHandle: true,
      onDetentChanged: changes.add,
      onResult: (value) => result = value,
    );
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(Offset.zero & const Size(874, 402)),
    );
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);
    expect(_docked(tester, const Color(0xFFFFFFFF)), isTrue);
    expect(find.bySemanticsLabel('Sheet grabber'), findsNothing);

    await tester.tapAt(const Offset(437, 4));
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);
    expect(changes, isEmpty, reason: 'a tap at the top cycles nothing');

    await tester.drag(find.text('sheet'), const Offset(0, 60));
    await tester.settleMotion();
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(Offset.zero & const Size(874, 402)),
    );
    expect(changes, isEmpty, reason: 'a short drag returns to the same detent');

    GlassTestWindows.iPhone.apply(tester);
    await tester.settleMotion();
    final medium = sheetRect(tester);
    expect(medium.left, moreOrLessEquals(8, epsilon: 0.05));
    expect(medium.bottom, moreOrLessEquals(866, epsilon: 0.05));
    expect(find.bySemanticsLabel('Sheet grabber'), findsOneWidget);

    await tester.drag(find.text('sheet'), const Offset(0, 600));
    await tester.settleMotion();
    expect(result, isNull);
  });

  testWidgets('a form sheet with detents on an iPad floats as a 580 point '
      'column on the bottom safe area, where its placement puts it', (
    tester,
  ) async {
    GlassTestWindows.iPadPro11.apply(tester);
    for (final (placement, left) in const [
      (GlassSheetPlacement.leading, 25.0),
      (GlassSheetPlacement.trailing, 229.0),
      (GlassSheetPlacement.center, 127.0),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await presentSheet(
        tester,
        (context) => showGlassSheet<void>(
          context: context,
          sizing: GlassSheetSizing.form,
          placement: placement,
          detents: const [
            GlassSheetDetent.height(300),
            GlassSheetDetent.medium,
          ],
          builder: sheetContent,
        ),
      );
      final sheet = sheetRect(tester);
      expect(
        sheet.left,
        moreOrLessEquals(left, epsilon: 0.05),
        reason: '$placement',
      );
      expect(sheet.width, moreOrLessEquals(580, epsilon: 0.05));
      expect(sheet.bottom, moreOrLessEquals(1190, epsilon: 0.05));
      expect(sheet.height, moreOrLessEquals(300, epsilon: 0.05));
    }
  });

  testWidgets("a form sheet's card on an iPad is attached to its controller "
      'at the large detent while shown, and detaches when a flick down '
      'closes it', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    Object? result = 'pending';
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    await presentSheet(
      tester,
      (context) => showGlassSheet<String>(
        context: context,
        builder: sheetContent,
        sizing: GlassSheetSizing.form,
        controller: controller,
      ).then((value) => result = value),
    );
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(formCardRest, epsilon: 0.1),
    );
    expect(controller.isAttached, isTrue);
    expect(controller.detent, GlassSheetDetent.large);

    await tester.flingFrom(formCardRest.center, const Offset(0, 300), 1500);
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsNothing);
    expect(result, isNull);
    expect(controller.isAttached, isFalse);
  });

  testWidgets('a form sheet with a medium detent on a phone is the page '
      'sheet at medium, 8 points in from the sides', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await presentSheet(
      tester,
      (context) => showGlassSheet<String>(
        context: context,
        builder: sheetContent,
        detents: const [GlassSheetDetent.medium],
        sizing: GlassSheetSizing.form,
      ),
    );
    expect(sheetRect(tester).left, moreOrLessEquals(8, epsilon: 0.05));
  });

  testWidgets("a form sheet on an iPad takes its style's form size, as "
      "UIKit's takes preferredContentSize, and one with detents its width", (
    tester,
  ) async {
    GlassTestWindows.iPadPro11.apply(tester);
    for (final detents in const [
      [GlassSheetDetent.large],
      [GlassSheetDetent.height(300), GlassSheetDetent.medium],
    ]) {
      await tester.pumpWidget(const SizedBox());
      await presentSheet(
        tester,
        (context) => showGlassSheet<void>(
          context: context,
          sizing: GlassSheetSizing.form,
          placement: GlassSheetPlacement.center,
          style: const GlassSheetStyle(formSize: Size(500, 400)),
          detents: detents,
          builder: sheetContent,
        ),
      );
      expect(
        sheetRect(tester),
        rectMoreOrLessEquals(
          detents.length == 1
              ? const Rect.fromLTWH(167, 405, 500, 400)
              : const Rect.fromLTWH(167, 890, 500, 300),
          epsilon: 0.1,
        ),
        reason: '$detents',
      );
    }
  });

  testWidgets('a page sheet in a wide iPad window stands clear of its edges, '
      '936 wide on glass with corners of 32 at every detent; the 11 inch '
      "portrait window hangs it across", (tester) async {
    iPadWindow(const Size(1024, 1366)).apply(tester);
    await _present(tester, sheetContent);
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(
        const Rect.fromLTRB(44, 1346 - 0.56 * 1314, 980, 1346),
        epsilon: 0.01,
      ),
      reason: 'medium, iOS 27.2 simulator [44, 610, 936, 736]',
    );
    final clips = tester.layers
        .whereType<ClipRSuperellipseLayer>()
        .map((l) => l.clipRSuperellipse!)
        .where((r) => r.width == 936);
    expect(clips, hasLength(1));
    expect(clips.single.tlRadiusX, 32);
    expect(clips.single.blRadiusX, 32);
    final glass = tester.element(
      find.byWidgetPredicate(
        (w) => w is GlassSurface && w.role == GlassRole.panel,
      ),
    );
    expect(isShown(glass), isTrue);
    expect(
      (glass.widget as GlassSurface).frame!.value.shape,
      const LiquidRoundedSuperellipse.vertical(top: 32, bottom: 32),
    );

    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(
        const Rect.fromLTWH(44, 32, 936, 1314),
        epsilon: 0.01,
      ),
    );
    expect(_docked(tester, const Color(0xFFFFFFFF)), isFalse);
    expect(isShown(glass), isTrue);

    GlassTestWindows.iPadPro11.apply(tester);
    await _present(tester, sheetContent);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(
        const Rect.fromLTWH(0, 32, 834, 1178),
        epsilon: 0.01,
      ),
    );
    expect(_docked(tester, const Color(0xFFFFFFFF)), isTrue);
  });

  testWidgets('an iPad turned to landscape takes its docked page sheet clear '
      'of the window, back on glass, and turned back docks it again', (
    tester,
  ) async {
    GlassTestWindows.iPadPro11.apply(tester);
    await _present(tester, sheetContent);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(_docked(tester, const Color(0xFFFFFFFF)), isTrue);

    iPadWindow(const Size(1210, 834)).apply(tester);
    await tester.settleMotion();
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(
        const Rect.fromLTWH(137, 76, 936, 738),
        epsilon: 0.01,
      ),
    );
    expect(_docked(tester, const Color(0xFFFFFFFF)), isFalse);

    GlassTestWindows.iPadPro11.apply(tester);
    await tester.settleMotion();
    expect(
      sheetRect(tester),
      rectMoreOrLessEquals(
        const Rect.fromLTWH(0, 32, 834, 1178),
        epsilon: 0.01,
      ),
    );
    expect(_docked(tester, const Color(0xFFFFFFFF)), isTrue);
  });

  testWidgets('an inset grouped list is clear while the sheet floats and '
      'shows its gray as the sheet docks', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      (context) =>
          const GlassListBackground(child: Center(child: Text('list'))),
    );
    double gray() => tester
        .widget<MotionTransition>(
          find.descendant(
            of: find.byType(GlassListBackground),
            matching: find.byType(MotionTransition),
          ),
        )
        .opacity!
        .value;
    expect(gray(), 0);
    GlassSheet.of(tester.element(find.text('list'))).animateTo(
      GlassSheetDetent.large,
    );
    await tester.settleMotion();
    expect(gray(), 1);
  });

  testWidgets('the sheet tells the glass renderer the clip around its body, '
      'which places the backdrop pass of a resting sheet', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, sheetContent);
    Rect? clip;
    var child = tester.renderObject(find.byKey(sheetContentKey));
    var parent = child.parent;
    while (parent != null && clip == null) {
      final local = parent.describeApproximatePaintClip(child);
      if (local != null) {
        clip = MatrixUtils.transformRect(parent.getTransformTo(null), local);
      }
      child = parent;
      parent = parent.parent;
    }
    final sheet = sheetRect(tester);
    expect(clip, isNotNull);
    expect(clip!.left, moreOrLessEquals(sheet.left, epsilon: 0.01));
    expect(clip.top, moreOrLessEquals(sheet.top, epsilon: 0.01));
    expect(clip.right, moreOrLessEquals(sheet.right, epsilon: 0.01));
  });

  testWidgets('a tap at the top cycles the detent; a secondary click '
      'neither swells the sheet nor cycles it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final changes = <GlassSheetDetent>[];
    await _present(
      tester,
      sheetContent,
      showDragHandle: true,
      onDetentChanged: changes.add,
    );
    final rest = sheetRect(tester);
    final click = await tester.startGesture(
      rest.topCenter + const Offset(0, 4),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump(glassPumpStep);
    expect(
      tester.binding.hasScheduledFrame,
      isFalse,
      reason: 'a secondary button does not press the sheet',
    );
    await tester.pump(const Duration(milliseconds: 200));
    await click.up();
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);
    expect(sheetRect(tester), rectMoreOrLessEquals(rest, epsilon: 0.01));
    await tester.tapAt(rest.topCenter + const Offset(0, 4));
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.large);
    expect(changes, [GlassSheetDetent.large]);
  });

  testWidgets('a drag up docks it, a drag down dismisses it with no result', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Object? result = 'pending';
    await _present(tester, sheetContent, onResult: (value) => result = value);
    final before = sheetRect(tester).top;
    await tester.drag(find.text('sheet'), const Offset(0, -300));
    await tester.settleMotion();
    final docked = sheetRect(tester);
    expect(docked.top, lessThan(before - 100));
    expect(docked.width, moreOrLessEquals(402, epsilon: 0.05));
    await tester.fling(find.text('sheet'), const Offset(0, 500), 3000);
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsNothing);
    expect(result, isNull);
  });

  testWidgets("the sheet follows a finger past the pan's 10 points, as far "
      'behind it from the start', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, sheetContent);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('sheet')),
    );
    await _hold(tester);
    final held = sheetRect(tester).top;
    for (var dy = 1; dy <= 10; dy++) {
      await gesture.moveBy(const Offset(0, -1));
      await tester.pump();
    }
    expect(sheetRect(tester).top, held);
    // A pan that begins at 15 points reads 5: the sheet catches up at once.
    await gesture.moveBy(const Offset(0, -5));
    await tester.pump();
    expect(held - sheetRect(tester).top, closeTo(5, 0.5));
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a pan along a slider holds the touch against the sheet; one '
      'across it moves the sheet', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final values = <double>[];
    await _present(
      tester,
      (context) => SizedBox.expand(
        key: sheetContentKey,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 60),
            child: SizedBox(
              width: 300,
              child: StatefulBuilder(
                builder: (context, setState) => GlassSlider(
                  value: values.lastOrNull ?? 0.5,
                  onChanged: (value) => setState(() => values.add(value)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final thumb = tester.getCenter(find.byType(GlassSlider));
    final rested = sheetRect(tester).top;

    final along = await tester.startGesture(thumb);
    for (var i = 0; i < 15; i++) {
      await along.moveBy(const Offset(1, 0));
      await tester.pump(glassPumpStep);
    }
    final pressed = sheetRect(tester).top;
    for (var i = 0; i < 80; i++) {
      await along.moveBy(const Offset(0, 1));
      await tester.pump(glassPumpStep);
    }
    expect(sheetRect(tester).top, moreOrLessEquals(pressed, epsilon: 0.5));
    expect(values, isNotEmpty);
    await along.up();
    await tester.settleMotion();

    final dragged = values.length;
    final across = await tester.startGesture(
      tester.getCenter(find.byType(GlassSlider)),
    );
    for (var i = 0; i < 40; i++) {
      await across.moveBy(const Offset(0, 1));
      await tester.pump(glassPumpStep);
    }
    expect(sheetRect(tester).top, greaterThan(rested + 10));
    expect(values, hasLength(dragged));
    await across.up();
    await tester.settleMotion();
  });

  testWidgets('a tap on the dimming dismisses; Navigator.pop returns', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Object? result = 'pending';
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.medium],
      onResult: (value) => result = value,
    );
    await tester.tapAt(const Offset(200, 40));
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsNothing);
    expect(result, isNull);
    await tester.tap(find.text('present'));
    await tester.settleMotion();
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop('done');
    await tester.settleMotion();
    expect(result, 'done');
    expect(find.byKey(sheetContentKey), findsNothing);
  });

  testWidgets('Escape closes a dismissible sheet only', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    for (final dismissible in [true, false]) {
      await _present(
        tester,
        sheetContent,
        detents: const [GlassSheetDetent.medium],
        isDismissible: dismissible,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settleMotion();
      expect(
        find.byKey(sheetContentKey),
        dismissible ? findsNothing : findsOneWidget,
      );
    }
  });

  testWidgets('an undimmed detent leaves the page behind interactive, and a '
      'drag up from it follows and docks', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var taps = 0;
    await _present(
      tester,
      sheetContent,
      largestUndimmedDetent: GlassSheetDetent.medium,
      onPageTap: () => taps++,
    );
    await tester.tap(find.text('page'));
    expect(taps, 1);
    expect(find.byKey(sheetContentKey), findsOneWidget);
    final before = sheetRect(tester).top;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('sheet')),
    );
    for (var i = 0; i < 15; i++) {
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump(glassPumpStep);
    }
    expect(sheetRect(tester).top, lessThan(before - 100));
    await gesture.up();
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.large);
    await tester.tap(find.text('page'), warnIfMissed: false);
    expect(taps, 1, reason: 'the large detent dims and takes the page');
  });

  testWidgets('a floating sheet stretches along a drag, takes touches on '
      'its stretched body only, and springs back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, sheetContent);
    final medium = sheetRect(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('sheet')),
    );
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump(glassPumpStep);
    }
    // The finger slows to a stop: a hold keeps the speed of the last moves,
    // which would fling the sheet away on the lift.
    for (var i = 0; i < 2; i++) {
      await gesture.moveBy(const Offset(0, 0.1));
      await tester.pump(glassPumpStep);
    }
    for (var i = 0; i < 120; i++) {
      await tester.pump(glassPumpStep);
    }
    final held = sheetRect(tester);
    final ratio = (held.height / medium.height) / (held.width / medium.width);
    expect(ratio, greaterThan(1.012));
    expect(ratio, lessThan(1.018));
    final content = tester.renderObject(find.byKey(sheetContentKey));
    bool hits(Offset at) => tester
        .hitTestOnBinding(at)
        .path
        .any((entry) => identical(entry.target, content));
    for (final (inside, outside) in [
      (
        held.centerLeft + const Offset(0.5, 0),
        held.centerLeft - const Offset(0.5, 0),
      ),
      (
        held.centerRight - const Offset(0.5, 0),
        held.centerRight + const Offset(0.5, 0),
      ),
    ]) {
      expect(hits(inside), isTrue, reason: 'the content takes $inside');
      expect(hits(outside), isFalse, reason: '$outside is off the content');
    }
    await gesture.up();
    final settled = await tester.settleMotion();
    final back = sheetRect(tester);
    expect(back.width, moreOrLessEquals(medium.width, epsilon: 0.01));
    expect(back.height, moreOrLessEquals(medium.height, epsilon: 0.01));
    expect(settled, lessThan(90), reason: 'rests within 90 frames');
  });

  testWidgets('a sheet that does not scale on touch keeps its size under a '
      'held finger and its shape along a drag', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, sheetContent, scalesOnTouch: false);
    final rest = sheetRect(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('sheet')),
    );
    await _hold(tester);
    expect(
      sheetRect(tester).width,
      moreOrLessEquals(rest.width, epsilon: 1e-6),
    );
    // Down past medium the sheet slides as it floats: only a stretch would
    // narrow it.
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump(glassPumpStep);
    }
    expect(
      sheetRect(tester).width,
      moreOrLessEquals(rest.width, epsilon: 1e-6),
    );
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets("in a capsule a page's toolbar takes the sheet, centred, and "
      'its navigation bar slides out; at medium the toolbar stands 28 points '
      'above the bottom and the bar is back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const capsule = GlassSheetDetent.height(70);
    await _present(
      tester,
      (context) => const GlassPageScaffold(
        key: sheetContentKey,
        navigationBar: GlassNavigationBar(title: Text('title')),
        toolbar: GlassToolbar(
          items: [
            GlassBarItem.custom(
              child: SizedBox(key: Key('item'), width: 160, height: 36),
            ),
          ],
        ),
        child: SizedBox.expand(),
      ),
      detents: const [capsule, GlassSheetDetent.medium],
    );
    double barShift() => tester
        .widget<MotionTransition>(
          find.byWidgetPredicate(
            (w) => w is MotionTransition && w.child is GlassNavigationBar,
          ),
        )
        .translateY!
        .value;
    Rect item() => tester.getRect(find.byKey(const Key('item')));
    final bar = sheetRect(tester);
    expect(item().center.dy, moreOrLessEquals(bar.center.dy, epsilon: 0.5));
    // The bar has slid up out of the capsule.
    expect(barShift(), moreOrLessEquals(-70, epsilon: 1e-6));
    sheetOf(tester).animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();
    final sheet = sheetRect(tester);
    final scale = sheet.width / 402;
    expect(
      sheet.bottom - item().bottom,
      moreOrLessEquals(34 * scale, epsilon: 0.5),
    );
    expect(barShift(), 0);
  });

  testWidgets("a page's toolbar search in a sheet rides 10 points above the "
      'keyboard and 8 from the sides, the sheet at full height without a '
      "detent change and the page's navigation bar gone above it; the "
      'keyboard gone, the sheet is back at medium', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final changes = <GlassSheetDetent>[];
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await _present(
      tester,
      (context) => GlassPageScaffold(
        key: sheetContentKey,
        navigationBar: const GlassNavigationBar(title: Text('title')),
        toolbar: GlassToolbar(
          items: [
            GlassBarItem.search(
              controller: search,
              field: GlassSearchField(
                key: const Key('field'),
                controller: search,
              ),
            ),
          ],
        ),
        child: const SizedBox.expand(),
      ),
      onDetentChanged: changes.add,
    );
    Rect field() => tester.getRect(find.byKey(const Key('field')));
    expect(sheetRect(tester).top, closeTo(415, 0.5));
    await tester.tap(find.byKey(const Key('field')));
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
    await tester.settleMotion();
    final sheet = sheetRect(tester);
    expect(sheet.top, closeTo(62, 0.5));
    expect(sheet.bottom, 874);
    // The keyboard's top stands at 874 - 328 = 546.
    expect(field().bottom, moreOrLessEquals(546 - 10, epsilon: 0.5));
    expect(field().left, moreOrLessEquals(8, epsilon: 0.5));
    expect(tester.getRect(find.text('title')).bottom, lessThan(sheet.top));
    tester.view.resetViewInsets();
    await tester.settleMotion();
    expect(sheetRect(tester).top, closeTo(415, 0.5));
    expect(changes, isEmpty);
  });

  testWidgets('a finger moving on a resting sheet schedules no frames', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      (context) => GestureDetector(
        onHorizontalDragUpdate: (details) {},
        child: sheetContent(context),
      ),
    );
    final rest = sheetRect(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('sheet')),
    );
    await _hold(tester);
    expect(tester.binding.hasScheduledFrame, isFalse);
    for (var i = 0; i < 3; i++) {
      await gesture.moveBy(const Offset(4, 0));
      expect(tester.binding.hasScheduledFrame, isFalse);
    }
    await gesture.moveBy(const Offset(20, 0));
    await _hold(tester);
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(4, 0));
      expect(tester.binding.hasScheduledFrame, isFalse);
    }
    await gesture.up();
    await tester.settleMotion();
    expect(sheetRect(tester).top, moreOrLessEquals(rest.top, epsilon: 0.05));
  });

  testWidgets('a sheet that may not leave stays and reports each attempt, '
      'but not a short refused pull', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var attempts = 0;
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.medium],
      isDismissible: false,
      onDismissAttempt: () => attempts++,
    );
    final rest = sheetRect(tester);
    await tester.timedDrag(
      find.text('sheet'),
      const Offset(0, 12),
      const Duration(milliseconds: 600),
    );
    await tester.settleMotion();
    expect(attempts, 0);
    await tester.fling(find.text('sheet'), const Offset(0, 400), 3000);
    await tester.settleMotion();
    expect(sheetRect(tester).top, moreOrLessEquals(rest.top, epsilon: 0.05));
    expect(attempts, 1);
    await tester.tapAt(const Offset(200, 40));
    await tester.settleMotion();
    expect(attempts, 2);
    expect(find.byKey(sheetContentKey), findsOneWidget);
  });

  testWidgets('a pop scope that cannot pop also holds the drag', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    var attempts = 0;
    var invoked = 0;
    await _present(
      tester,
      (context) => PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) invoked++;
        },
        child: sheetContent(context),
      ),
      detents: const [GlassSheetDetent.medium],
      onDismissAttempt: () => attempts++,
    );
    final rest = sheetRect(tester);
    await tester.fling(find.text('sheet'), const Offset(0, 400), 3000);
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsOneWidget);
    expect(sheetRect(tester).top, moreOrLessEquals(rest.top, epsilon: 0.05));
    expect(attempts, 1);
    expect(invoked, 1);
  });

  testWidgets('a detent set from code is not reported; one the user picks '
      'is', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final changes = <GlassSheetDetent>[];
    await _present(tester, sheetContent, onDetentChanged: changes.add);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(changes, isEmpty);
    expect(sheetOf(tester).detent, GlassSheetDetent.large);
    await tester.drag(find.text('sheet'), const Offset(0, 250));
    await tester.settleMotion();
    expect(changes, [GlassSheetDetent.medium]);
  });

  testWidgets("a tap on a button of the sheet's own bar is the button's, "
      'not a tap on the drag handle band', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var pressed = 0;
    await _present(
      tester,
      showDragHandle: true,
      (context) => GlassPageScaffold(
        navigationBar: GlassNavigationBar(
          automaticallyImplyLeading: false,
          title: const Text('Customize'),
          leading: [
            GlassBarButton(
              icon: const SizedBox.square(key: Key('lead'), dimension: 20),
              semanticLabel: 'Reset',
              onPressed: () => pressed++,
            ),
          ],
        ),
        child: GlassContentScroll(
          child: ListView(
            key: sheetContentKey,
            controller: GlassSheet.scrollControllerOf(context),
            children: const [Text('row')],
          ),
        ),
      ),
    );
    final lead = tester.getCenter(find.byKey(const Key('lead')));
    expect(lead.dy - sheetRect(tester).top, lessThan(40));
    await tester.tapAt(lead);
    await tester.settleMotion();
    expect(pressed, 1);
    expect(sheetOf(tester).detent, GlassSheetDetent.medium);

    await tester.tapAt(
      Offset(sheetRect(tester).center.dx, sheetRect(tester).top + 6),
    );
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.large);
  });

  testWidgets("a sheet's navigation bar stands 16 points below the sheet's "
      'top at every detent, the compact one included', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      detents: const [
        GlassSheetDetent.height(70),
        GlassSheetDetent.medium,
        GlassSheetDetent.large,
      ],
      isDismissible: false,
      showDragHandle: true,
      (context) => GlassPageScaffold(
        navigationBar: GlassNavigationBar(
          automaticallyImplyLeading: false,
          title: const Text('Customize'),
          leading: [
            GlassBarButton(
              icon: const SizedBox.square(key: Key('lead'), dimension: 20),
              semanticLabel: 'Reset',
              onPressed: () {},
            ),
          ],
        ),
        child: GlassContentScroll(
          child: ListView.builder(
            key: sheetContentKey,
            controller: GlassSheet.scrollControllerOf(context),
            itemCount: 30,
            itemBuilder: (context, i) =>
                SizedBox(height: 44, child: Text('row $i')),
          ),
        ),
      ),
    );
    // The title and the leading button of a UIKit sheet's bar, iOS 27.2
    // simulator, 402 x 874: the compact bar, medium and large.
    for (final (detent, titleTop, titleBottom, lead) in const [
      (GlassSheetDetent.height(70), 809.56, 827.35, Offset(60.7, 818.47)),
      (GlassSheetDetent.medium, 441.59, 461.43, Offset(44.49, 451.52)),
      (GlassSheetDetent.large, 89.67, 110.34, Offset(38, 100)),
    ]) {
      sheetOf(tester).animateTo(detent);
      await tester.settleMotion();
      final title = tester.getRect(find.text('Customize'));
      expect(title.top, moreOrLessEquals(titleTop, epsilon: 0.5));
      expect(title.bottom, moreOrLessEquals(titleBottom, epsilon: 0.5));
      final center = tester.getCenter(find.byKey(const Key('lead')));
      expect(center.dx, moreOrLessEquals(lead.dx, epsilon: 0.5));
      expect(center.dy, moreOrLessEquals(lead.dy, epsilon: 0.5));
    }
  });

  testWidgets('a page in a sheet lets the glass show while the sheet floats '
      'and fills as it docks, and its bar keeps the hard edge effect', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    const page = Color(0xFF123456);
    await _present(
      tester,
      (context) => GlassPageScaffold(
        backgroundColor: page,
        navigationBar: const GlassNavigationBar(title: Text('Bar')),
        child: GlassContentScroll(
          child: ListView.builder(
            key: sheetContentKey,
            controller: GlassSheet.scrollControllerOf(context),
            itemCount: 40,
            itemBuilder: (context, i) =>
                SizedBox(height: 44, child: Text('row $i')),
          ),
        ),
      ),
    );
    double pageFill() {
      final box = find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color.toARGB32() == page.toARGB32(),
      );
      final fade = tester.widget<MotionTransition>(
        find.ancestor(of: box, matching: find.byType(MotionTransition)).first,
      );
      return fade.opacity!.value;
    }

    expect(pageFill(), 0);
    tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position
        .jumpTo(200);
    await tester.settleMotion();
    final band = tester.widget<ScrollEdgeBand>(
      find.byType(ScrollEdgeBand).first,
    );
    expect(band.details.hard, isTrue);
    expect(
      band.details.background.a,
      0,
      reason: 'floating, the band fades the content toward the glass',
    );

    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(pageFill(), 1);
    expect(
      tester
          .widget<ScrollEdgeBand>(find.byType(ScrollEdgeBand).first)
          .details
          .background,
      page,
      reason: 'docked, toward the page',
    );
  });

  testWidgets('a drag that starts on the page above an undimmed sheet picks '
      'the sheet up as the finger crosses its top edge', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [
        GlassSheetDetent.height(70),
        GlassSheetDetent.medium,
        GlassSheetDetent.large,
      ],
      largestUndimmedDetent: GlassSheetDetent.large,
      isDismissible: false,
    );
    sheetOf(tester).animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();
    final top = sheetRect(tester).top;
    final finger = await tester.startGesture(Offset(200, top - 200));
    for (var y = top - 180; y <= top + 200; y += 20) {
      await finger.moveTo(Offset(200, y));
      await tester.pump(glassPumpStep);
    }
    expect(
      sheetRect(tester).top,
      greaterThan(top + 180),
      reason: 'from the crossing on, the sheet follows the finger down',
    );
    await finger.up();
    await tester.settleMotion();
    expect(sheetOf(tester).detent, const GlassSheetDetent.height(70));

    sheetOf(tester).animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();
    await tester.dragFrom(Offset(200, top - 200), const Offset(0, 150));
    await tester.settleMotion();
    expect(
      sheetRect(tester).top,
      moreOrLessEquals(top, epsilon: 0.5),
      reason: 'a drag that stops short of the edge leaves the sheet alone',
    );
  });

  testWidgets('a list card in a floating sheet is the glass under it a '
      'shade darker, and its plain fill once the sheet docks', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      (context) => ListView(
        key: sheetContentKey,
        controller: GlassSheet.scrollControllerOf(context),
        children: const [
          GlassListSection(children: [GlassListRow(title: Text('row'))]),
        ],
      ),
    );
    final card = tester.widget<GlassBackdropFill>(
      find.descendant(
        of: find.byType(GlassListSection),
        matching: find.byType(GlassBackdropFill),
      ),
    );
    expect(card.matrix, [
      1, 0, 0, 0, -15.3, //
      0, 1, 0, 0, -15.3, //
      0, 0, 1, 0, -15.3, //
      0, 0, 0, 1, 0, //
    ]);
    double plain() => tester
        .widget<MotionTransition>(
          find.descendant(
            of: find.byType(GlassListSection),
            matching: find.byWidgetPredicate(
              (w) => w is MotionTransition && w.child is ColoredBox,
            ),
          ),
        )
        .opacity!
        .value;
    expect(plain(), 0);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(plain(), 1);
  });

  testWidgets('a row pressed on a card in a floating sheet shifts the glass '
      'card the rest of the way to the selected cell, and is plain once the '
      'sheet docks', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      (context) => ListView(
        key: sheetContentKey,
        controller: GlassSheet.scrollControllerOf(context),
        children: [
          GlassListSection(
            children: [
              GlassListRow(title: const Text('row'), onPressed: () {}),
            ],
          ),
        ],
      ),
    );
    final row = find.byType(GlassListRow);
    Finder inRow(Finder matching) =>
        find.descendant(of: row, matching: matching);
    GlassHighlightPaint paint() => tester.widget<GlassHighlightPaint>(
      inRow(find.byType(GlassHighlightPaint)),
    );
    final press = tester.widget<GlassBackdropFill>(
      inRow(find.byType(GlassBackdropFill)),
    );
    expect(press.matrix, [
      1, 0, 0, 0, -15.3, //
      0, 1, 0, 0, -15.3, //
      0, 0, 1, 0, -15.3, //
      0, 0, 0, 1, 0, //
    ]);
    expect(press.strength, isNotNull);
    expect(paint().pressColor, isNull);
    sheetOf(tester).animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(inRow(find.byType(GlassBackdropFill)), findsNothing);
    expect(
      paint().pressColor,
      GlassDynamicColor.resolve(
        GlassColors.systemGray4,
        tester.element(row),
      ),
    );
  });

  testWidgets('with the liquid renderer a row on a glass card reads its '
      'backdrop only while it shows pressed', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) =>
            GlassScope(renderer: const LiquidGlassRenderer(), child: child!),
        home: sheetOpener(
          (context) => showGlassSheet<void>(
            context: context,
            detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
            builder: (context) => ListView(
              key: sheetContentKey,
              controller: GlassSheet.scrollControllerOf(context),
              children: [
                GlassListSection(
                  children: [
                    GlassListRow(title: const Text('row'), onPressed: () {}),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('present'));
    await tester.settleMotion();
    RenderLiquidGlassBackdropFilter filter() => tester.renderObject(
      find.descendant(
        of: find.descendant(
          of: find.byType(GlassListRow),
          matching: find.byType(GlassBackdropFill),
        ),
        matching: find.byType(MotionDriven),
      ),
    );
    expect(filter().enabled, isFalse);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('row')),
    );
    await _hold(tester);
    expect(filter().enabled, isTrue);
    await gesture.up();
    await tester.settleMotion();
    expect(filter().enabled, isFalse);
  });

  testWidgets("a drag on the sheet's own bar moves the sheet where it is "
      'released, and no drag in the band at its top cycles the detents as '
      'a tap does', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      detents: const [
        GlassSheetDetent.height(70),
        GlassSheetDetent.medium,
        GlassSheetDetent.large,
      ],
      isDismissible: false,
      (context) => GlassPageScaffold(
        navigationBar: const GlassNavigationBar(
          automaticallyImplyLeading: false,
          title: Text('Bar'),
        ),
        child: GlassContentScroll(
          child: ListView.builder(
            key: sheetContentKey,
            controller: GlassSheet.scrollControllerOf(context),
            itemCount: 40,
            itemBuilder: (context, i) =>
                SizedBox(height: 44, child: Text('row $i')),
          ),
        ),
      ),
    );
    sheetOf(tester).animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();
    final bar = find.text('Bar');
    expect(
      tester.getCenter(bar).dy - sheetRect(tester).top,
      lessThan(SheetMotion.dragHandleHitHeight),
      reason: "the bar's title stands in the band where a tap cycles",
    );

    await tester.drag(bar, const Offset(0, 300), warnIfMissed: false);
    await tester.settleMotion();
    expect(sheetOf(tester).detent, const GlassSheetDetent.height(70));

    sheetOf(tester).animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();
    await tester.drag(bar, const Offset(0, -200), warnIfMissed: false);
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.large);

    await tester.dragFrom(
      Offset(110, tester.getCenter(bar).dy),
      const Offset(0, -150),
    );
    await tester.settleMotion();
    expect(
      sheetOf(tester).detent,
      GlassSheetDetent.large,
      reason:
          'a scroll at the largest detent is no tap on the drag handle band',
    );
  });

  testWidgets('a scrollable hands its drags to the sheet, and one drag up '
      'expands the sheet, then scrolls the list', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, _list);
    final medium = sheetRect(tester).top;
    await tester.drag(find.text('row 2'), const Offset(0, -250));
    await tester.settleMotion();
    final expanded = sheetRect(tester).top;
    expect(expanded, lessThan(medium - 100));
    expect(find.text('row 0'), findsOneWidget);
    await tester.drag(find.text('row 2'), const Offset(0, -200));
    await tester.settleMotion();
    expect(sheetRect(tester).top, expanded);
    expect(find.text('row 0'), findsNothing);

    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.settleMotion();
    await tester.tap(find.text('present'));
    await tester.settleMotion();
    await tester.timedDrag(
      find.text('row 2'),
      const Offset(0, -600),
      const Duration(milliseconds: 900),
    );
    await tester.settleMotion();
    expect(sheetRect(tester).top, moreOrLessEquals(62, epsilon: 0.1));
    expect(find.text('row 0'), findsNothing);
  });

  testWidgets('a finger that moves a little at a time scrolls the list of an '
      'expanded sheet, and the sheet stays', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, _list, detents: const [GlassSheetDetent.large]);
    final top = sheetRect(tester).top;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('row 4')),
    );
    for (var i = 0; i < 60; i++) {
      await gesture.moveBy(const Offset(0, -3));
      await tester.pump(glassPumpStep);
      expect(sheetRect(tester).top, top);
    }
    await gesture.up();
    await tester.settleMotion();
    expect(sheetRect(tester).top, top);
    expect(find.text('row 0'), findsNothing);
  });

  testWidgets('a finger that moves a little at a time on a plain list scrolls '
      'it, not the sheet', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      (context) => ListView.builder(
        key: sheetContentKey,
        primary: false,
        itemCount: 50,
        itemBuilder: (context, i) =>
            SizedBox(height: 50, child: Text('row $i')),
      ),
    );
    final top = sheetRect(tester).top;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('row 4')),
    );
    for (var i = 0; i < 40; i++) {
      await gesture.moveBy(const Offset(0, -3));
      await tester.pump(glassPumpStep);
    }
    await gesture.up();
    await tester.settleMotion();
    expect(sheetRect(tester).top, top);
    expect(find.text('row 0'), findsNothing);
  });

  testWidgets("the page's dim follows the appearance while the sheet is "
      'up: 0.2 in the light, 0.48 in the dark, from the next frame', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<void> show(BuildContext context) =>
        showGlassSheet<void>(context: context, builder: sheetContent);
    // presentSheet's own app, pumped again with another appearance.
    Widget app(Brightness brightness) => GlassTestApp(
      traits: GlassTraitsOverrideData(brightness: brightness),
      home: sheetOpener(show),
    );
    await presentSheet(
      tester,
      show,
      traits: const GlassTraitsOverrideData(brightness: Brightness.light),
    );
    expect(pageDim(tester), moreOrLessEquals(0.2, epsilon: 1e-6));
    await tester.pumpWidget(app(Brightness.dark));
    await tester.pump(glassPumpStep);
    expect(pageDim(tester), moreOrLessEquals(0.48, epsilon: 1e-6));
    await tester.pumpWidget(app(Brightness.light));
    await tester.pump(glassPumpStep);
    expect(pageDim(tester), moreOrLessEquals(0.2, epsilon: 1e-6));
  });

  testWidgets('docked, the sheet is opaque white, or dark gray in the dark', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.large],
      brightness: Brightness.dark,
    );
    expect(_docked(tester, const Color(0xFF1C1C1E)), isTrue);
    expect(sheetRect(tester).width, 402);
  });

  testWidgets('a drag past the docking midpoint turns the fill opaque', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(tester, sheetContent);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('sheet')),
    );
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(glassPumpStep);
    }
    await _hold(tester);
    expect(_docked(tester, const Color(0xFFFFFFFF)), isFalse);
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(glassPumpStep);
    }
    await _hold(tester);
    expect(_docked(tester, const Color(0xFFFFFFFF)), isTrue);
    expect(
      tester
          .elementList(
            find.byWidgetPredicate(
              (w) => w is GlassSurface && w.role == GlassRole.panel,
            ),
          )
          .where(isShown),
      isEmpty,
    );
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a detent of 100 points or less is a capsule 28 points from '
      'the sides and the bottom, without the bottom safe area', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.height(60), GlassSheetDetent.medium],
    );
    final sheet = sheetRect(tester);
    expect(sheet.width, moreOrLessEquals(346, epsilon: 0.05));
    expect(sheet.height, moreOrLessEquals(60 * 346 / 402, epsilon: 0.05));
    expect(sheet.bottom, moreOrLessEquals(874 - 28, epsilon: 0.05));
    final clip = tester.layers
        .whereType<ClipRSuperellipseLayer>()
        .map((l) => l.clipRSuperellipse!)
        .firstWhere((r) => r.height == 60);
    expect(clip.tlRadiusX, 30);
    expect(clip.blRadiusX, 30);

    // A touch swells the sheet by the glass press of its unscaled size:
    // 402 x 60 here, 402 x 469.67 at medium (iOS 27.2 simulator, 70 and
    // medium detents: 346 to 357.46 and 386 to 389.29 wide).
    Future<double> pressed(Offset at) async {
      final touch = await tester.startGesture(at);
      for (var i = 0; i < 90; i++) {
        await tester.pump(glassPumpStep);
      }
      final width = sheetRect(tester).width;
      await touch.up();
      await tester.settleMotion();
      return width;
    }

    const lift = 16 - 12 * (60 - 44) / 116;
    expect(
      await pressed(Offset(sheet.center.dx, sheet.bottom - 6)),
      moreOrLessEquals(346 * (402 + lift) / 402, epsilon: 0.05),
    );
    expect(sheetRect(tester).width, moreOrLessEquals(346, epsilon: 0.05));
    sheetOf(tester).animateTo(GlassSheetDetent.medium);
    await tester.settleMotion();
    expect(
      await pressed(sheetRect(tester).center),
      moreOrLessEquals(389.29, epsilon: 0.05),
    );
  });

  testWidgets("between a capsule and the next detent every corner turns in "
      "a line from the capsule's half height to the floating radius", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.height(70), GlassSheetDetent.medium],
      isDismissible: false,
    );
    final rest = sheetRect(tester);
    final finger = await tester.startGesture(
      Offset(rest.center.dx, rest.bottom - 4),
    );
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, -15));
      await tester.pump(glassPumpStep);
    }
    final clip = tester.layers
        .whereType<ClipRSuperellipseLayer>()
        .map((l) => l.clipRSuperellipse!)
        .firstWhere((r) => r.height > 120 && r.height < 470);
    // The share of the way from the 70 point capsule to medium (435.67
    // plus the 34 point bottom safe area); iOS 27.2: top 35 to 38, bottom
    // 35 to 54, in a line.
    final p = (clip.height - 70) / (469.67 - 70);
    expect(clip.tlRadiusX, moreOrLessEquals(35 + 3 * p, epsilon: 0.05));
    expect(clip.blRadiusX, moreOrLessEquals(35 + 19 * p, epsilon: 0.05));
    await finger.up();
    await tester.settleMotion();
  });

  testWidgets('a change from a capsule to medium runs its frame from rest to '
      'rest on the height, not on the drag law', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.height(70), GlassSheetDetent.medium],
    );
    // The rest shifts of the 70 point capsule (28 in) and of medium (8 in,
    // 435.67 plus the 34 point safe area), and iOS 27.2's frame between
    // them: the scale from the inset, the shift in step with the height.
    const medium = 469.67;
    const from = 28 * (70 / 402 - 1);
    const to = 8 * (medium / 402 - 1);
    sheetOf(tester).animateTo(GlassSheetDetent.medium);
    var checked = 0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(glassPumpStep);
      final drawn = sheetRect(tester);
      final scale = drawn.width / 402;
      final h = drawn.height / scale;
      if (h < 120 || h > 420) continue;
      final p = (h - 70) / (medium - 70);
      final gap = h * (1 - scale) / 2 - (from + (to - from) * p);
      expect(874 - drawn.bottom, moreOrLessEquals(gap, epsilon: 0.05));
      checked++;
    }
    expect(checked, greaterThan(2));
  });

  testWidgets('the sheet clips with continuous corners, the bottom ones '
      'concentric with the display', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.medium],
    );
    final clips = tester.layers.whereType<ClipRSuperellipseLayer>().where(
      (l) => l.clipRSuperellipse!.tlRadiusX == 38,
    );
    expect(clips, hasLength(1));
    expect(clips.single.clipRSuperellipse!.blRadiusX, 54);
    final glass = tester.widget<GlassSurface>(
      find.byWidgetPredicate(
        (w) => w is GlassSurface && w.role == GlassRole.panel,
      ),
    );
    expect(
      glass.frame!.value.shape,
      const LiquidRoundedSuperellipse.vertical(top: 38, bottom: 54),
      reason:
          'the glass has the outline of the clip, so its rim runs '
          'round the bottom corners',
    );
  });

  testWidgets('a capsule the keyboard raises is a sheet until the keyboard '
      'goes', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.height(70)],
    );
    expect(sheetRect(tester).width, moreOrLessEquals(346, epsilon: 0.05));
    tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(386, epsilon: 0.05));
    tester.view.resetViewInsets();
    await tester.settleMotion();
    expect(sheetRect(tester).width, moreOrLessEquals(346, epsilon: 0.05));
  });

  testWidgets('the keyboard raises a medium sheet by its height without '
      'rebuilding content that ignores it, and gives the content the part '
      'of the sheet it covers as its bottom view inset, its padding without '
      'the keyboard', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var builds = 0;
    late EdgeInsets padding;
    late EdgeInsets viewInsets;
    late double keyboard;
    await _present(tester, (context) {
      builds++;
      return Builder(
        builder: (context) {
          padding = MediaQuery.paddingOf(context);
          viewInsets = MediaQuery.viewInsetsOf(context);
          keyboard = GlassKeyboard.heightOf(context);
          return sheetContent(context);
        },
      );
    }, detents: const [GlassSheetDetent.medium]);
    final settled = builds;
    expect(sheetRect(tester).top, closeTo(415.0, 0.5));
    expect(padding.bottom, 34);
    tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
    await tester.settleMotion();
    // UIKit: value 435.68 + 328, still floating: top 100.1.
    expect(sheetRect(tester).top, closeTo(100.1, 0.5));
    expect(builds, settled);
    // Over the floating sheet, 8 above the screen's bottom and drawn at
    // 386 / 402 of its size, the keyboard covers 320 drawn points, and the
    // home indicator's band under it with them.
    const covered = 320 * 402 / 386;
    expect(viewInsets.bottom, moreOrLessEquals(covered, epsilon: 1e-6));
    expect(viewInsets.copyWith(bottom: 0), EdgeInsets.zero);
    expect(keyboard, viewInsets.bottom);
    expect(padding.bottom, 0);
    expect(padding.top, 0);
    tester.view.resetViewInsets();
    await tester.settleMotion();
    expect(sheetRect(tester).top, closeTo(415.0, 0.5));
    expect(keyboard, 0);
    expect(padding.bottom, 34);
  });

  testWidgets("with no keyboard a sheet's content keeps the bottom padding "
      'it is presented over, whatever the view padding says', (tester) async {
    late double padding;
    for (final (given, view) in [(34.0, 0.0), (76.0, 34.0), (34.0, 34.0)]) {
      GlassTestWindows.iPhone.apply(tester);
      tester.view.padding = FakeViewPadding(top: 62 * 3, bottom: given * 3);
      tester.view.viewPadding = FakeViewPadding(top: 62 * 3, bottom: view * 3);
      await _present(
        tester,
        (context) => Builder(
          builder: (context) {
            padding = MediaQuery.paddingOf(context).bottom;
            return sheetContent(context);
          },
        ),
      );
      expect(padding, given, reason: '$given over $view');
      Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
      await tester.settleMotion();
    }
  });

  testWidgets('content in a sheet that resizes by the view insets, as a '
      "Scaffold's body does, counts the keyboard once: its list ends at the "
      "keyboard's top", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await _present(
      tester,
      (context) => SizedBox.expand(
        key: sheetContentKey,
        child: Builder(
          builder: (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: ListView(
              controller: controller,
              children: [
                for (var i = 0; i < 40; i++)
                  SizedBox(height: 50, child: Text('Row $i')),
              ],
            ),
          ),
        ),
      ),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
    await tester.settleMotion();
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    // At large, docked: the keyboard's top stands at 874 - 328.
    expect(tester.getBottomLeft(find.text('Row 39')).dy, 874 - 328);
  });

  testWidgets("a sheet's content reads where the keyboard comes to rest in "
      "the sheet's own points, as it reads where the keyboard stands: "
      'announced before the view insets move, at the detent the keyboard '
      'raises the sheet to', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    late GlassKeyboard keyboard;
    late double height;
    Widget reading(BuildContext context) => Builder(
      builder: (context) {
        keyboard = GlassKeyboard.of(context);
        height = GlassKeyboard.heightOf(context);
        return sheetContent(context);
      },
    );
    const showing = GlassKeyboard(
      phase: GlassKeyboardPhase.showing,
      restHeight: 328,
      duration: Duration(milliseconds: 250),
    );
    // A medium sheet floats 8 above the bottom at 386 / 402 of its size.
    const floating = 320 * 402 / 386;
    await _present(
      tester,
      reading,
      detents: const [GlassSheetDetent.medium],
      keyboardReader: reader,
    );
    reader.announce(showing);
    await tester.pump();
    expect(keyboard.phase, GlassKeyboardPhase.showing);
    expect(keyboard.restHeight, moreOrLessEquals(floating, epsilon: 1e-6));
    expect(height, 0);
    tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
    await tester.settleMotion();
    expect(height, moreOrLessEquals(floating, epsilon: 1e-6));
    expect(keyboard.restHeight, height);
    tester.view.resetViewInsets();
    reader.announce(GlassKeyboard.hidden);
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.settleMotion();

    // [medium, large] goes to large, docked, where the keyboard covers all
    // 328 points of it.
    await _present(tester, reading, keyboardReader: reader);
    reader.announce(showing);
    await tester.pump();
    expect(keyboard.restHeight, 328);
    expect(height, 0);
    tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
    await tester.settleMotion();
    expect(height, 328);
  });

  testWidgets('a sheet heads from the first frame to where a keyboard UIKit '
      'announces raises it, on the keyboard spring, while the view insets '
      'lag behind, and reports no detent', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    final reported = <GlassSheetDetent>[];
    await _present(
      tester,
      sheetContent,
      detents: const [GlassSheetDetent.medium],
      keyboardReader: reader,
      onDetentChanged: reported.add,
    );
    final rest = sheetRect(tester).top;
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
    await tester.settleMotion();
    final raised = sheetRect(tester).top;
    expect(raised, lessThan(rest - 100));
    tester.view.resetViewInsets();
    await tester.settleMotion();
    expect(sheetRect(tester).top, moreOrLessEquals(rest, epsilon: 0.01));

    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 336,
        duration: Duration(milliseconds: 250),
      ),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 40 * 3);
    await tester.pump();
    await tester.pump(glassPumpStep);
    final first = sheetRect(tester).top;
    expect(first, lessThan(rest - 1), reason: 'it heads up from the start');
    expect(first, greaterThan(raised + 1), reason: 'on a spring, not a jump');
    await tester.settleMotion();
    expect(sheetRect(tester).top, moreOrLessEquals(raised, epsilon: 0.01));
    expect(reported, isEmpty);
    tester.view.resetViewInsets();
    reader.announce(GlassKeyboard.hidden);
    await tester.settleMotion();
  });

  testWidgets('a keyboard bar in a sheet stands 8 sheet points above the '
      "keyboard, and the sheet's content keeps clear of it", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard();
    late double padding;
    Widget bar(BuildContext context) => SizedBox.expand(
      key: sheetContentKey,
      child: GlassKeyboardBar(
        bar: const SizedBox(key: Key('bar'), height: 50),
        child: Builder(
          builder: (context) {
            padding = MediaQuery.paddingOf(context).bottom;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    Rect barRect() => tester.getRect(find.byKey(const Key('bar')));
    for (final (detents, scale) in [
      (const [GlassSheetDetent.medium], 386 / 402),
      (const [GlassSheetDetent.medium, GlassSheetDetent.large], 1.0),
    ]) {
      await _present(tester, bar, detents: detents, keyboardReader: reader);
      reader.announce(
        const GlassKeyboard(
          phase: GlassKeyboardPhase.showing,
          restHeight: 328,
          duration: Duration(milliseconds: 250),
        ),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
      await tester.settleMotion();
      // The keyboard's top stands at 874 - 328 = 546 on the screen.
      expect(
        barRect().bottom,
        moreOrLessEquals(546 - 8 * scale, epsilon: 0.01),
        reason: '$detents',
      );
      expect(
        padding,
        moreOrLessEquals(
          (sheetRect(tester).bottom - barRect().top) / scale,
          epsilon: 0.01,
        ),
        reason: '$detents',
      );
      tester.view.resetViewInsets();
      reader.announce(GlassKeyboard.hidden);
      Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
      await tester.settleMotion();
    }
  });

  testWidgets("a form sheet's card heads from the first frame to where a "
      'keyboard UIKit announces raises it, on the keyboard spring, and is '
      'at once where the keyboard comes frame by frame; a sheet shown from '
      'it leaves it drawn', (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    final reader = GlassTestKeyboard();
    await presentSheet(
      tester,
      (context) => showGlassSheet<void>(
        context: context,
        builder: sheetContent,
        sizing: GlassSheetSizing.form,
      ),
      keyboardReader: reader,
    );
    final rest = sheetRect(tester).top;
    tester.view.viewInsets = const FakeViewPadding(bottom: 600 * 2);
    await tester.pump();
    final raised = sheetRect(tester).top;
    expect(raised, lessThan(rest - 100), reason: 'at once, unannounced');
    tester.view.resetViewInsets();
    await tester.pump();
    expect(sheetRect(tester).top, rest);

    reader.announce(
      const GlassKeyboard(
        phase: GlassKeyboardPhase.showing,
        restHeight: 600,
        duration: Duration(milliseconds: 250),
      ),
    );
    await tester.pump();
    await tester.pump(glassPumpStep);
    final first = sheetRect(tester).top;
    expect(first, lessThan(rest - 1), reason: 'it heads up from the start');
    expect(first, greaterThan(raised + 1), reason: 'on a spring, not a jump');
    await tester.settleMotion();
    expect(sheetRect(tester).top, moreOrLessEquals(raised, epsilon: 0.01));
    reader.announce(GlassKeyboard.hidden);
    await tester.settleMotion();

    unawaited(
      showGlassSheet<void>(
        context: tester.element(find.byKey(sheetContentKey)),
        builder: (context) => const SizedBox.expand(key: Key('over')),
      ),
    );
    await tester.settleMotion();
    expect(find.byKey(const Key('over')), findsOneWidget);
    expect(
      tester.layers.whereType<ClipRSuperellipseLayer>().where(
        (layer) => layer.clipRSuperellipse!.width == 580,
      ),
      hasLength(1),
      reason: 'the card still paints under the sheet over it',
    );
    expect(sheetRect(tester).top, moreOrLessEquals(rest, epsilon: 0.01));
  });

  for (final (window, page) in const [
    (Size(1024, 1366), 936.0),
    (Size(834, 1210), 818.0),
  ]) {
    testWidgets('a form sheet shown from a page sheet on an iPad '
        '${window.width.round()} wide leaves the page sheet drawn under its '
        'card, and dims it as a first sheet', (tester) async {
      iPadWindow(window).apply(tester);
      await _present(
        tester,
        (context) => SizedBox.expand(
          key: sheetContentKey,
          child: Center(
            child: GestureDetector(
              onTap: () => unawaited(
                showGlassSheet<void>(
                  context: context,
                  sizing: GlassSheetSizing.form,
                  builder: (context) => const SizedBox.expand(key: Key('card')),
                ),
              ),
              child: const Text('open the card'),
            ),
          ),
        ),
      );
      expect(sheetRect(tester).width, moreOrLessEquals(page, epsilon: 0.05));
      List<double> clips() => [
        for (final layer in tester.layers.whereType<ClipRSuperellipseLayer>())
          layer.clipRSuperellipse!.width,
      ];
      final pageClips = clips();
      expect(pageClips, hasLength(1));
      await tester.tap(find.text('open the card'));
      await tester.settleMotion();
      expect(
        tester.getSize(find.byKey(const Key('card'))),
        const Size(580, 660),
      );
      expect(
        clips(),
        [...pageClips, 580],
        reason: 'the page sheet still paints under the card',
      );
      expect(pageDimOpacities(tester), [
        moreOrLessEquals(0.2, epsilon: 1e-6),
        moreOrLessEquals(0.2, epsilon: 1e-6),
      ]);
    });
  }

  testWidgets('a finger dragging the keyboard down lowers the sheet frame '
      "by frame, while the platform's insets stay at the open height", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final reader = GlassTestKeyboard(
      keyboard: const GlassKeyboard(
        phase: GlassKeyboardPhase.shown,
        restHeight: 328,
      ),
    )..move([const GlassKeyboardReading(height: 328)]);
    late EdgeInsets padding;
    late double viewInsets;
    await _present(
      tester,
      (context) => Builder(
        builder: (context) {
          padding = MediaQuery.paddingOf(context);
          viewInsets = MediaQuery.viewInsetsOf(context).bottom;
          return GlassKeyboardDismissRegion(child: sheetContent(context));
        },
      ),
      detents: const [GlassSheetDetent.medium],
      keyboardReader: reader,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 328 * 3);
    await tester.settleMotion();
    expect(sheetRect(tester).top, closeTo(100.1, 0.5));
    // The part of the floating sheet the keyboard covers, 8 above the
    // screen's bottom at 386 / 402 of its size.
    double covered(double keyboard) => (keyboard - 8) * 402 / 386;
    expect(viewInsets, moreOrLessEquals(covered(328), epsilon: 1e-6));
    expect(padding.bottom, 0);

    reader.move([
      const GlassKeyboardReading(
        height: 200,
        velocity: -600,
        moving: true,
        interactive: true,
      ),
      const GlassKeyboardReading(height: 200, interactive: true),
    ]);
    await tester.settleMotion();
    expect(viewInsets, moreOrLessEquals(covered(200), epsilon: 1e-6));
    expect(sheetRect(tester).top, greaterThan(100.1 + 100));

    reader.move([
      const GlassKeyboardReading(height: 0, velocity: -3000, moving: true),
      const GlassKeyboardReading(height: 0),
    ], keyboard: GlassKeyboard.hidden);
    await tester.settleMotion();
    expect(sheetRect(tester).top, closeTo(415.0, 0.5));
    expect(viewInsets, 0);
    expect(padding.bottom, 34);
    tester.view.resetViewInsets();
    await tester.settleMotion();
    expect(sheetRect(tester).top, closeTo(415.0, 0.5));
  });

  testWidgets("a custom detent's sheet is as tall as its resolver says of "
      'the maximum height above the home indicator, drawn at 386 / 402 as a '
      'floating sheet', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    late double maximum;
    await _present(
      tester,
      sheetContent,
      detents: [
        GlassSheetDetent.custom((context) {
          maximum = context.maximum;
          return maximum * 0.25;
        }, identifier: 'quarter'),
      ],
    );
    // The height a detent resolves leaves out the bottom safe area, which
    // the content runs under, as sheet_detents_test's custom detents hold.
    final bottom = GlassTestWindows.iPhone.padding.bottom;
    expect(
      sheetRect(tester).height,
      moreOrLessEquals((maximum * 0.25 + bottom) * 386 / 402, epsilon: 0.01),
    );
  });

  testWidgets('a fitted sheet is as tall as its content, drawn at 386 / 402, '
      'above the home indicator', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await _present(
      tester,
      (context) => const SizedBox(
        key: sheetContentKey,
        height: 200,
        child: Text('fitted'),
      ),
      detents: const [GlassSheetDetent.fitted],
    );
    expect(sheetRect(tester).height, moreOrLessEquals(200 * 386 / 402));
    expect(sheetRect(tester).bottom, lessThan(874 - 34));
  });

  for (final direction in TextDirection.values) {
    testWidgets('fitted content spans the sheet as other content does '
        '(${direction.name})', (tester) async {
      GlassTestWindows.iPhone.apply(tester);
      await presentSheet(
        tester,
        (context) => showGlassSheet<void>(
          context: context,
          detents: const [GlassSheetDetent.fitted],
          builder: (context) =>
              const SizedBox(key: sheetContentKey, height: 200),
        ),
        textDirection: direction,
      );
      expect(sheetRect(tester).left, moreOrLessEquals(8));
      expect(sheetRect(tester).width, moreOrLessEquals(386));
    });
  }

  testWidgets('a fitted sheet follows content that changes its height', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    var height = 200.0;
    late StateSetter grow;
    await _present(
      tester,
      (context) => StatefulBuilder(
        builder: (context, setState) {
          grow = setState;
          return SizedBox(key: sheetContentKey, height: height);
        },
      ),
      detents: const [GlassSheetDetent.fitted],
    );
    final scale = sheetRect(tester).height / 200;
    grow(() => height = 300);
    await tester.settleMotion();
    expect(
      sheetRect(tester).height,
      moreOrLessEquals(300 * scale, epsilon: 0.5),
    );
  });

  testWidgets('fitted content that grows past the sheet lays out at its new '
      'height in the frame it grows', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    var tall = false;
    late StateSetter grow;
    await _present(
      tester,
      (context) => StatefulBuilder(
        builder: (context, setState) {
          grow = setState;
          return Column(
            key: sheetContentKey,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 100),
              if (tall) const SizedBox(height: 400),
            ],
          );
        },
      ),
      detents: const [GlassSheetDetent.fitted],
    );
    final short = sheetRect(tester).height;
    grow(() => tall = true);
    await tester.pump(glassPumpStep);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(sheetContentKey)).height, 500);
    await tester.settleMotion();
    expect(sheetRect(tester).height, greaterThan(short * 4));
  });

  testWidgets('a sheet style sets the content text; a popover adapted to a '
      'sheet keeps its own text style', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Color? color() =>
        DefaultTextStyle.of(tester.element(find.text('sheet'))).style.color;
    var popover = false;
    await presentSheet(
      tester,
      (context) => popover
          ? showGlassPopover<void>(
              context: context,
              anchor: const GlassAnchor.rect(Rect.fromLTWH(0, 0, 10, 10)),
              builder: sheetContent,
              style: const GlassPopoverStyle(
                textStyle: TextStyle(color: Color(0xFF0000AA)),
              ),
            )
          : showGlassSheet<void>(
              context: context,
              builder: sheetContent,
              style: const GlassSheetStyle(
                textStyle: TextStyle(color: Color(0xFF00AA00)),
              ),
            ),
    );
    expect(color(), const Color(0xFF00AA00));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('sheet'), findsNothing);

    popover = true;
    await tester.tap(find.text('present'));
    await tester.settleMotion();
    expect(color(), const Color(0xFF0000AA));
  });

  testWidgets('the drag handle a screen reader reads stands where the sheet '
      'stands, after the sheet slid in and after it changed detent', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final controller = GlassSheetController();
    addTearDown(controller.dispose);
    await _present(tester, sheetContent, controller: controller);

    Rect dragHandle() {
      final node = tester.getSemantics(find.bySemanticsLabel('Sheet grabber'));
      var rect = node.rect;
      for (SemanticsNode? at = node; at != null; at = at.parent) {
        if (at.transform case final transform?) {
          rect = MatrixUtils.transformRect(transform, rect);
        }
      }
      return Rect.fromLTRB(
        rect.left / 3,
        rect.top / 3,
        rect.right / 3,
        rect.bottom / 3,
      );
    }

    expect(
      dragHandle().top,
      moreOrLessEquals(sheetRect(tester).top, epsilon: 0.5),
    );
    controller.animateTo(GlassSheetDetent.large);
    await tester.settleMotion();
    expect(sheetOf(tester).detent, GlassSheetDetent.large);
    expect(
      dragHandle().top,
      moreOrLessEquals(sheetRect(tester).top, epsilon: 0.5),
    );
    handle.dispose();
  });

  testWidgets('a second finger on the list leaves the sheet to the first', (
    tester,
  ) async {
    await _present(
      tester,
      (context) => Column(
        children: [
          const SizedBox(height: 80, child: Center(child: Text('Header'))),
          Expanded(child: _list(context)),
        ],
      ),
    );
    double top() => tester.getTopLeft(find.text('Header')).dy;
    Future<void> move(TestGesture finger, double dy, {int times = 1}) async {
      for (var i = 0; i < times; i++) {
        await finger.moveBy(Offset(0, dy));
        await tester.pump(glassPumpStep);
      }
    }

    // A pull by the list, back to rest, leaves nothing to the next drag.
    final rest = top();
    final pull = await tester.startGesture(
      tester.getCenter(find.text('row 2')),
    );
    await move(pull, 6, times: 20);
    await move(pull, 0, times: 8);
    await pull.up();
    await tester.settleMotion();
    expect(top(), rest);

    final first = await tester.startGesture(
      tester.getCenter(find.text('Header')),
      pointer: 5,
    );
    await move(first, 5, times: 12);
    await _hold(tester);
    final held = top();
    expect(held, greaterThan(rest + 30));
    final second = await tester.startGesture(
      tester.getCenter(find.text('row 2')),
      pointer: 6,
    );
    await move(second, 5, times: 10);
    expect(top(), moreOrLessEquals(held, epsilon: 1));
    await second.up();
    await _hold(tester);
    expect(top(), moreOrLessEquals(held, epsilon: 1));
    await move(first, 5, times: 6);
    expect(top(), greaterThan(held + 15));
    await first.up();
    await tester.settleMotion();
    expect(top(), rest);
  });

  testWidgets('a second finger on the header takes the sheet over once the '
      'first lets go', (tester) async {
    await _present(
      tester,
      (context) => Column(
        children: [
          const SizedBox(height: 80, child: Center(child: Text('Header'))),
          Expanded(child: _list(context)),
        ],
      ),
    );
    double top() => tester.getTopLeft(find.text('Header')).dy;
    Future<void> move(TestGesture finger, double dy, {int times = 1}) async {
      for (var i = 0; i < times; i++) {
        await finger.moveBy(Offset(0, dy));
        await tester.pump(glassPumpStep);
      }
    }

    final rest = top();
    final first = await tester.startGesture(
      tester.getCenter(find.text('row 2')),
      pointer: 5,
    );
    await move(first, 5, times: 14);
    await _hold(tester);
    final held = top();
    expect(held, greaterThan(rest + 30));
    final second = await tester.startGesture(
      tester.getCenter(find.text('Header')),
      pointer: 6,
    );
    await move(second, 5, times: 8);
    expect(top(), moreOrLessEquals(held, epsilon: 1));
    await first.up();
    await tester.pump(glassPumpStep);
    await move(second, 0.5, times: 20);
    final taken = top();
    await _hold(tester);
    expect(top(), moreOrLessEquals(taken, epsilon: 1));
    await move(second, 5, times: 6);
    expect(top(), greaterThan(taken + 15));
    await second.up();
    await tester.settleMotion();
    expect(top(), rest);
  });
}
