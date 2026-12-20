import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show ClipPathLayer;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show isShown, sheetContentKey, sheetMotion;

/// A 44 point glass button in a bottom toolbar of an iPhone 17 Pro.
const _button = Rect.fromLTWH(320, 790, 44, 44);
const _label = Key('label');
const _labelColor = Color(0xFF34C759);

// Each case runs on flat glass and on the liquid renderer.
GlassRenderer _renderer = const FlatGlassRenderer();

Widget _app(
  Widget Function(BuildContext context) source, {
  Rect at = _button,
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassScope(renderer: _renderer, child: child!),
  home: Builder(
    builder: (context) => ColoredBox(
      color: const Color(0xFFF2F2F7),
      child: Stack(
        children: [Positioned.fromRect(rect: at, child: source(context))],
      ),
    ),
  ),
);

void _show(
  BuildContext context,
  MotionSource link, {
  GlassSheetStyle? style,
  WidgetBuilder? content,
  List<GlassSheetDetent> detents = const [GlassSheetDetent.medium],
  GlassSheetDetent? initialDetent,
}) => showGlassSheet<void>(
  context: context,
  source: link,
  style: style,
  detents: detents,
  initialDetent: initialDetent,
  builder: (context) =>
      SizedBox.expand(key: sheetContentKey, child: content?.call(context)),
);

Widget _glassButton(
  BuildContext context,
  MotionSource link, {
  GlassSheetStyle? style,
  WidgetBuilder? content,
  List<GlassSheetDetent> detents = const [GlassSheetDetent.medium],
  GlassSheetDetent? initialDetent,
}) => GlassZoomSource(
  source: link,
  child: GlassButton(
    onPressed: () => _show(
      context,
      link,
      style: style,
      content: content,
      detents: detents,
      initialDetent: initialDetent,
    ),
    child: const ColoredBox(
      key: _label,
      color: _labelColor,
      child: SizedBox(width: 20, height: 20),
    ),
  ),
);

// Whether the sheet's own glass and the glass of the liquid zoom show:
// whether any of their panels shows under every visibility above it and in
// its own frame.
({bool own, bool liquid}) _glass(WidgetTester tester) {
  bool draws(Element e) =>
      isShown(e) && (e.widget as GlassSurface).frame!.value.opacity > 0;
  final liquid = find
      .descendant(
        of: find.byKey(const ValueKey('liquid')),
        matching: find.byType(GlassSurface),
      )
      .evaluate()
      .toSet();
  final sheet = find
      .descendant(
        of: find.byType(RawGlassSheet),
        matching: find.byType(GlassSurface),
      )
      .evaluate()
      .where(
        (e) =>
            !liquid.contains(e) &&
            (e.widget as GlassSurface).role == GlassRole.panel,
      );
  expect(liquid, isNotEmpty);
  expect(sheet, isNotEmpty);
  return (own: sheet.any(draws), liquid: liquid.any(draws));
}

void main() {
  for (final renderer in const [FlatGlassRenderer(), LiquidGlassRenderer()]) {
    group('${renderer.runtimeType}', () {
      setUp(() => _renderer = renderer);
      _cases();
    });
  }
}

void _cases() {
  testWidgets('a glass button as a zoom source lifts under a finger as it '
      'does anywhere else', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    ValueListenable<GlassFrame>? body;
    await tester.pumpWidget(
      _app(
        (context) => GlassZoomSource(
          source: MotionSource(),
          child: RawGlassButton(
            onPressed: () {},
            builder: (context, details) {
              body = details.body;
              return GlassSurface.live(
                frame: details.body,
                child: details.label,
              );
            },
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(_button.center);
    await tester.pumpMotionFrames(12);
    expect(body!.value.scaleX, greaterThan(1.01));
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets("a sheet shown from a glass button grows its glass out of the "
      "button's: the drop starts as the button's capsule, its label drawn on "
      'it, and only one glass shows at a time', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app((context) => _glassButton(context, link)));
    await tester.tapAt(_button.center);
    await tester.pump();
    final liquid = sheetMotion(tester).liquid!;
    expect(
      liquid.drop,
      RRect.fromRectAndRadius(_button, const Radius.circular(22)),
    );
    expect(liquid.source, _button);
    expect(link.isHidden, isTrue);
    expect(_glass(tester), (own: false, liquid: true));
    final content = find.byKey(const ValueKey('source content'));
    expect(tester.renderObject(content), paints..rect(color: _labelColor));
    final settled = await tester.settleMotion();
    expect(sheetMotion(tester).liquid, isNull);
    expect(_glass(tester), (own: true, liquid: false));
    expect(tester.renderObject(content), paintsNothing);
    expect(
      tester.renderObject(find.byKey(const ValueKey('liquid'))),
      paintsNothing,
    );
    expect(settled, lessThan(90), reason: 'rests within 90 frames');

    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.pump();
    expect(sheetMotion(tester).liquid, isNotNull);
    expect(_glass(tester), (own: false, liquid: true));
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('a sheet dragged down from its large detent shrinks into the '
      "button's glass: one glass shows in every frame, and the sheet's fill "
      'is gone before it lands', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        (context) => _glassButton(
          context,
          link,
          detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
          initialDetent: GlassSheetDetent.large,
        ),
      ),
    );
    await tester.tapAt(_button.center);
    await tester.settleMotion();
    final motion = sheetMotion(tester);
    expect(motion.fill, 1);
    expect(_glass(tester), (own: false, liquid: false));

    final finger = await tester.startGesture(const Offset(201, 75));
    for (var i = 0; i < 24; i++) {
      await finger.moveBy(const Offset(0, 22));
      await tester.pump(glassPumpStep);
    }
    await finger.up();
    await tester.pump();
    expect(motion.isDismissing, isTrue);
    for (var i = 0; link.isHidden; i++) {
      expect(i, lessThan(240));
      expect(_glass(tester), (own: false, liquid: true), reason: '$i');
      if (motion.zoom!.rect.width < 60) {
        expect(motion.fill, lessThan(0.02), reason: '$i');
      }
      await tester.pump(glassPumpStep);
    }
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsNothing);
  });

  testWidgets('a sheet going back into its button draws nothing past its '
      'fused glass, whose corners are rounder than its own', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    const photo = Key('photo');
    await tester.pumpWidget(
      _app(
        (context) => _glassButton(
          context,
          link,
          detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
          initialDetent: GlassSheetDetent.large,
          content: (context) => const RepaintBoundary(
            key: photo,
            child: ColoredBox(color: Color(0xFFFF9500)),
          ),
        ),
      ),
    );
    await tester.tapAt(_button.center);
    await tester.settleMotion();
    final motion = sheetMotion(tester);
    ClipPathLayer? clip() {
      final box = tester.renderObject(find.byKey(photo));
      for (var l = box.debugLayer?.parent; l != null; l = l.parent) {
        if (l is ClipPathLayer) return l;
      }
      return null;
    }

    expect(clip(), isNull);
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.pump();
    var rounder = 0;
    for (var i = 0; i < 8; i++) {
      await tester.pump(glassPumpStep);
      final liquid = motion.liquid!;
      final glass = tester
          .widget<GlassSurface>(
            find.descendant(
              of: find.byKey(const ValueKey('liquid')),
              matching: find.byType(GlassSurface),
            ),
          )
          .frame!
          .value
          .outline!;
      final edge = clip()!.clipPath!;
      expect(edge.getBounds(), glass.bounds, reason: '$i');
      final radius = liquid.radiusFor(motion.bottomRadius);
      final corner =
          liquid.rect.bottomLeft +
          Offset(radius, -radius) * (1 - math.sqrt1_2) +
          const Offset(0.5, -0.5);
      expect(edge.contains(corner), glass.path.contains(corner));
      if (!edge.contains(corner)) rounder++;
    }
    expect(rounder, greaterThan(0));
    await tester.settleMotion();
  });

  testWidgets('a docked sheet a finger shrinks draws no glass under its '
      'whole fill', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        (context) => _glassButton(
          context,
          link,
          detents: const [GlassSheetDetent.large],
        ),
      ),
    );
    await tester.tapAt(_button.center);
    await tester.settleMotion();
    final motion = sheetMotion(tester);
    final finger = await tester.startGesture(const Offset(201, 75));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, 8));
      await tester.pump(glassPumpStep);
    }
    expect(motion.liquid, isNotNull);
    expect(motion.fill, 1);
    expect(_glass(tester), (own: false, liquid: false));
    await finger.up();
    await tester.settleMotion();
    expect(motion.isDismissing, isFalse);
  });

  testWidgets("a sheet of a background of the app's own lands in the "
      "corners of the button's glass", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        (context) => _glassButton(
          context,
          link,
          style: GlassSheetStyle(
            backgroundBuilder: (context, details) =>
                const ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
    await tester.tapAt(_button.center);
    await tester.settleMotion();
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.pump();
    expect(sheetMotion(tester).liquid, isNull);
    expect(sheetMotion(tester).zoom!.sourceRadius, 22);
    await tester.settleMotion();
  });

  testWidgets("the button draws its label again once its sheet has gone: "
      'the label the sheet drew on its drop is back in the scene', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(_app((context) => _glassButton(context, link)));
    final boundary = tester.renderObject(
      find
          .ancestor(
            of: find.byKey(_label),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    await tester.tapAt(_button.center);
    await tester.settleMotion();
    Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
    await tester.pump();
    expect(tester.layers, isNot(contains(boundary.debugLayer)));
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsNothing);
    expect(link.isHidden, isFalse);
    expect(tester.layers, contains(boundary.debugLayer));
  });

  testWidgets('a sheet dismissed from a build of its content shrinks back '
      "into the button's glass", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    final close = ValueNotifier(false);
    addTearDown(close.dispose);
    await tester.pumpWidget(
      _app(
        (context) => _glassButton(
          context,
          link,
          content: (context) => ValueListenableBuilder(
            valueListenable: close,
            builder: (context, closing, child) {
              if (closing) {
                PresentationHandle.of(
                  context,
                ).dismiss(DismissTrigger.programmatic);
              }
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    await tester.tapAt(_button.center);
    await tester.settleMotion();
    expect(sheetMotion(tester).liquid, isNull);
    close.value = true;
    await tester.pump();
    expect(sheetMotion(tester).liquid, isNotNull);
    await tester.settleMotion();
    expect(find.byKey(sheetContentKey), findsNothing);
    expect(link.isHidden, isFalse);
  });

  testWidgets('a glass button on a larger source, as on a card, leaves the '
      'source a card', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final link = MotionSource();
    await tester.pumpWidget(
      _app(
        at: const Rect.fromLTWH(121, 300, 160, 100),
        (context) => GlassZoomSource(
          source: link,
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: Color(0xFF3478F6)),
              ),
              Positioned(
                right: 8,
                top: 8,
                width: 44,
                height: 44,
                child: GlassButton(
                  onPressed: () => _show(context, link),
                  child: const SizedBox(key: _label, width: 20, height: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(281 - 8 - 22, 300 + 8 + 22));
    await tester.pump();
    expect(sheetMotion(tester).liquid, isNull);
    expect(sheetMotion(tester).zoom, isNotNull);
    expect(find.byKey(const ValueKey('liquid')), findsNothing);
    await tester.settleMotion();
  });

  testWidgets('a flat source, a plain button and a sheet of a background of '
      "the app's own zoom as a card", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    Future<void> expectCard(Widget Function(BuildContext) source) async {
      await tester.pumpWidget(_app(source));
      await tester.tapAt(_button.center);
      await tester.pump();
      expect(sheetMotion(tester).liquid, isNull);
      expect(sheetMotion(tester).zoom, isNotNull);
      if (find.byKey(const ValueKey('liquid')).evaluate().isNotEmpty) {
        expect(_glass(tester), (own: true, liquid: false));
      }
      await tester.settleMotion();
      Navigator.of(tester.element(find.byKey(sheetContentKey))).pop();
      await tester.settleMotion();
      await tester.pumpWidget(const SizedBox());
      MotionClock.debugReset();
    }

    final link = MotionSource();
    await expectCard(
      (context) => GlassZoomSource(
        source: link,
        child: GestureDetector(
          onTap: () => _show(context, link),
          child: const ColoredBox(
            key: _label,
            color: Color(0xFF3478F6),
          ),
        ),
      ),
    );
    await expectCard(
      (context) => GlassZoomSource(
        source: link,
        child: GlassButton.plain(
          onPressed: () => _show(context, link),
          child: const SizedBox(key: _label, width: 20, height: 20),
        ),
      ),
    );
    await expectCard(
      (context) => _glassButton(
        context,
        link,
        style: GlassSheetStyle(
          backgroundBuilder: (context, details) =>
              const ColoredBox(color: Color(0xFFFFFFFF)),
        ),
      ),
    );
  });
}
