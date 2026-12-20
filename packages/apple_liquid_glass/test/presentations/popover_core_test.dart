import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/popover.dart'
    show PopoverGlass;
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../motion/fixtures/resolve_rounds.dart';
import 'support.dart' show screenWindow;

const _source = Key('source');

Widget _app({
  required void Function(BuildContext context) onPresent,
  ValueNotifier<Offset>? shift,
  ValueNotifier<bool>? shown,
  ScrollController? scroll,
  ValueNotifier<int>? tick,
}) {
  Widget anchor = Builder(
    builder: (context) => GestureDetector(
      key: _source,
      behavior: HitTestBehavior.opaque,
      onTap: () => onPresent(context),
      child: const SizedBox(width: 120, height: 48),
    ),
  );
  if (shift != null) {
    anchor = ValueListenableBuilder(
      valueListenable: shift,
      builder: (context, offset, child) =>
          Transform.translate(offset: offset, child: child),
      child: anchor,
    );
  }
  if (shown != null) {
    anchor = ValueListenableBuilder(
      valueListenable: shown,
      builder: (context, shown, child) =>
          shown ? child! : const SizedBox(width: 120, height: 48),
      child: anchor,
    );
  }
  Widget page = ColoredBox(
    color: const Color(0xFFF2F2F7),
    child: scroll == null
        ? Center(child: anchor)
        : ListView(
            controller: scroll,
            children: [
              const SizedBox(height: 300),
              Center(child: anchor),
              const SizedBox(height: 2000),
            ],
          ),
  );
  if (tick != null) page = withRepaintTick(tick, page);
  return GlassTestApp(home: page);
}

bool _near(Rect a, Rect b) =>
    (a.topLeft - b.topLeft).distance < 1e-6 &&
    (a.bottomRight - b.bottomRight).distance < 1e-6;

void _popover(BuildContext context, {WidgetBuilder? builder}) => unawaited(
  showGlassPopover<void>(
    context: context,
    anchor: GlassAnchor.context(context),
    adaptation: GlassPopoverAdaptation.none,
    builder:
        builder ??
        (context) => const SizedBox(width: 200, height: 100, child: Text('In')),
  ),
);

PopoverShape _shapeOf(WidgetTester tester) =>
    tester.widget<PopoverGlass>(find.byType(PopoverGlass)).details.shape;

void main() {
  group('GlassAnchor', () {
    test('a rect anchor is where it was given, and equal to one of the same '
        'rect', () {
      const rect = Rect.fromLTWH(10, 20, 30, 40);
      expect(const GlassAnchor.rect(rect).locate(), rect);
      expect(const GlassAnchor.rect(rect), const GlassAnchor.rect(rect));
      expect(
        const GlassAnchor.rect(rect).hashCode,
        const GlassAnchor.rect(rect).hashCode,
      );
    });

    test('a source anchor is nowhere until a view lays its source out, and '
        'equal only to one of the same source', () {
      final source = MotionSource();
      expect(GlassAnchor.source(source).locate(), isNull);
      expect(GlassAnchor.source(source), GlassAnchor.source(source));
      expect(
        GlassAnchor.source(source),
        isNot(GlassAnchor.source(MotionSource())),
      );
    });

    testWidgets('a context anchor is its box in global coordinates, or a rect '
        'in it, and nowhere once its widget has gone', (tester) async {
      screenWindow(const Size(1024, 768)).apply(tester);
      late BuildContext anchor;
      await tester.pumpWidget(_app(onPresent: (context) => anchor = context));
      await tester.tap(find.byKey(_source));
      final box = tester.getRect(find.byKey(_source));
      expect(GlassAnchor.context(anchor).locate(), box);
      expect(
        GlassAnchor.context(
          anchor,
          rect: const Rect.fromLTWH(10, 10, 20, 20),
        ).locate(),
        const Rect.fromLTWH(10, 10, 20, 20).shift(box.topLeft),
      );
      await tester.pumpWidget(const SizedBox());
      expect(GlassAnchor.context(anchor).locate(), isNull);
    });
  });

  group('RawGlassPopover', () {
    testWidgets('follows its anchor in the frame the anchor moves without a '
        'layout of its own, and keeps its shape while it only moves', (
      tester,
    ) async {
      screenWindow(const Size(1024, 768)).apply(tester);
      final shift = ValueNotifier(Offset.zero);
      addTearDown(shift.dispose);
      await tester.pumpWidget(_app(shift: shift, onPresent: _popover));
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      final before = tester.getRect(find.text('In'));
      final shape = _shapeOf(tester);
      final outline = shape.outline;

      // A paint transform alone moves the anchor, as a page sliding under
      // a nested navigator's or a dragged sheet's motion does.
      const moved = Offset(37.3, -21.7);
      shift.value = moved;
      await tester.pump();
      final after = tester.getRect(find.text('In'));
      expect(after.left - before.left, closeTo(moved.dx, 1e-6));
      expect(after.top - before.top, closeTo(moved.dy, 1e-6));
      expect(_shapeOf(tester), same(shape));
      expect(_shapeOf(tester).outline, same(outline));
    });

    testWidgets('follows its anchor scrolled under it in the frame of the '
        'scroll', (tester) async {
      screenWindow(const Size(1024, 768)).apply(tester);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(_app(scroll: scroll, onPresent: _popover));
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      final before = tester.getRect(find.text('In'));

      for (var i = 1; i <= 3; i++) {
        scroll.jumpTo(i * 30.0);
        await tester.pump();
        final after = tester.getRect(find.text('In'));
        expect(after.left, closeTo(before.left, 1e-6), reason: 'scroll $i');
        expect(after.top - before.top, closeTo(-i * 30.0, 1e-6));
      }
    });

    testWidgets('at rest runs no resolve round in frames drawn for something '
        'else, and one in the frame its anchor moves', (tester) async {
      screenWindow(const Size(1024, 768)).apply(tester);
      final shift = ValueNotifier(Offset.zero);
      addTearDown(shift.dispose);
      final tick = ValueNotifier(0);
      addTearDown(tick.dispose);
      await tester.pumpWidget(
        _app(shift: shift, tick: tick, onPresent: _popover),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(find.text('In'), findsOneWidget);

      expect(
        await viewFlushesPerFrame(
          tester,
          frames: 4,
          frame: () => frameDrivenElsewhere(tester),
        ),
        [1, 1, 1, 1],
        reason: 'frames driven elsewhere',
      );
      expect(
        await viewFlushesPerFrame(
          tester,
          frames: 4,
          frame: () {
            tick.value++;
            return tester.pump(const Duration(milliseconds: 16));
          },
        ),
        [1, 1, 1, 1],
        reason: 'another repaint boundary repaints',
      );
      final before = tester.getRect(find.text('In'));
      expect(
        await viewFlushesPerFrame(
          tester,
          frames: 2,
          frame: () {
            shift.value += const Offset(10, 0);
            return tester.pump(const Duration(milliseconds: 16));
          },
        ),
        [2, 2],
        reason: 'the anchor moves',
      );
      expect(tester.getRect(find.text('In')).left - before.left, 20);
    });

    testWidgets('stays where it pointed when its anchor leaves', (
      tester,
    ) async {
      screenWindow(const Size(1024, 768)).apply(tester);
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await tester.pumpWidget(_app(shown: shown, onPresent: _popover));
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      final before = tester.getRect(find.text('In'));

      shown.value = false;
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(_source), findsNothing);
      expect(tester.getRect(find.text('In')), before);
      await tester.settleMotion();
      expect(tester.getRect(find.text('In')), before);
    });

    for (final (name, present) in <(String, void Function(BuildContext))>[
      ('a popover', _popover),
      (
        'an action sheet with an anchor',
        (context) => unawaited(
          showGlassActionSheet(
            context: context,
            anchor: GlassAnchor.context(context),
            actions: const [GlassAlertAction(child: Text('In'))],
          ),
        ),
      ),
    ]) {
      testWidgets('$name stands on the core and clips its content to the '
          "popover's body, arrow included", (tester) async {
        screenWindow(const Size(1024, 768)).apply(tester);
        await tester.pumpWidget(_app(onPresent: present));
        await tester.tap(find.byKey(_source));
        await tester.settleMotion();
        expect(find.byType(RawGlassPopover), findsOneWidget);
        final shape = _shapeOf(tester);
        final body = shape.path.getBounds().shift(-shape.content.topLeft);
        final clips = tester.layers.whereType<ClipPathLayer>().where(
          (layer) => _near(layer.clipPath!.getBounds(), body),
        );
        expect(clips, hasLength(1));
        expect(body.size, isNot(shape.content.size));
      });
    }
  });

  group('showGlassPopover', () {
    testWidgets('gives its content no safe area and no keyboard: the popover '
        'keeps clear of both', (tester) async {
      screenWindow(const Size(1024, 768)).apply(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      late EdgeInsets padding;
      late EdgeInsets insets;
      await tester.pumpWidget(
        _app(
          onPresent: (context) => _popover(
            context,
            builder: (context) {
              padding = MediaQuery.paddingOf(context);
              insets = MediaQuery.viewInsetsOf(context);
              return const SizedBox(width: 200, height: 100, child: Text('In'));
            },
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(padding, EdgeInsets.zero);
      expect(insets, EdgeInsets.zero);
    });

    testWidgets('throws where its anchor is not laid out', (tester) async {
      screenWindow(const Size(1024, 768)).apply(tester);
      await tester.pumpWidget(
        _app(
          onPresent: (context) => unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: GlassAnchor.source(MotionSource()),
              builder: (context) => const SizedBox(),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      expect(tester.takeException(), isFlutterError);
    });

    testWidgets('where the window is compact in height presents a sheet when '
        'told to, and the popover by default', (tester) async {
      // A phone regular across in landscape, as the Pro Max is.
      screenWindow(const Size(956, 440)).apply(tester);
      var adaptation = const GlassPopoverAdaptation();
      await tester.pumpWidget(
        _app(
          onPresent: (context) => unawaited(
            showGlassPopover<void>(
              context: context,
              anchor: GlassAnchor.context(context),
              adaptation: adaptation,
              builder: (context) =>
                  const SizedBox(width: 200, height: 100, child: Text('In')),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(GlassSheet.maybeOf(tester.element(find.text('In'))), isNull);
      Navigator.of(tester.element(find.text('In'))).pop();
      await tester.settleMotion();
      adaptation = const GlassPopoverAdaptation(
        compactHeight: GlassPopoverAdaptsTo.sheet,
      );
      await tester.tap(find.byKey(_source));
      await tester.settleMotion();
      expect(GlassSheet.maybeOf(tester.element(find.text('In'))), isNotNull);
    });
  });

  group('GlassPopoverAdaptation', () {
    const regular = GlassSizeClass.regular;
    const compact = GlassSizeClass.compact;
    GlassPopoverAdaptsTo adapts(
      GlassPopoverAdaptation adaptation, {
      required GlassSizeClass across,
      required GlassSizeClass upright,
    }) => adaptation.adaptsTo(
      GlassEnvironment(
        horizontalSizeClass: across,
        verticalSizeClass: upright,
      ),
    );
    const popover = GlassPopoverAdaptsTo.popover;
    const sheet = GlassPopoverAdaptsTo.sheet;

    test('a window regular both ways keeps the popover', () {
      for (final adaptation in const [
        GlassPopoverAdaptation(),
        GlassPopoverAdaptation(compactHeight: sheet),
      ]) {
        expect(adapts(adaptation, across: regular, upright: regular), popover);
      }
    });

    test('a compact axis presents what it asks for: by default a sheet '
        'across and the popover in height', () {
      const byDefault = GlassPopoverAdaptation();
      expect(adapts(byDefault, across: compact, upright: regular), sheet);
      expect(adapts(byDefault, across: regular, upright: compact), popover);
      expect(
        adapts(
          const GlassPopoverAdaptation(compactHeight: sheet),
          across: regular,
          upright: compact,
        ),
        sheet,
      );
      expect(
        adapts(GlassPopoverAdaptation.none, across: compact, upright: regular),
        popover,
      );
    });

    test(
      'where both axes are compact it is a sheet if either asks for one',
      () {
        for (final (width, height, expected) in const [
          (sheet, popover, sheet),
          (popover, sheet, sheet),
          (sheet, sheet, sheet),
          (popover, popover, popover),
        ]) {
          expect(
            adapts(
              GlassPopoverAdaptation(
                compactWidth: width,
                compactHeight: height,
              ),
              across: compact,
              upright: compact,
            ),
            expected,
          );
        }
      },
    );

    test('is equal to an adaptation of the same choices', () {
      expect(
        const GlassPopoverAdaptation(compactHeight: sheet),
        const GlassPopoverAdaptation(compactHeight: sheet),
      );
      expect(
        const GlassPopoverAdaptation(),
        isNot(const GlassPopoverAdaptation(compactHeight: sheet)),
      );
    });
  });

  test('a popover shape is equal to one of the same content, arrow and '
      'corners', () {
    PopoverShape shape({double arrow = 120}) => PopoverShape(
      content: const Rect.fromLTWH(0, 13, 240, 120),
      arrowDirection: GlassPopoverArrowDirection.up,
      arrowCenter: arrow,
      cornerRadius: 34,
    );
    expect(shape(), shape());
    expect(shape().hashCode, shape().hashCode);
    expect(shape(), isNot(shape(arrow: 121)));
  });
}
