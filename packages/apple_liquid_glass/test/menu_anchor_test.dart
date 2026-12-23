import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'menu/menu_stage.dart';
import 'motion/fixtures/resolve_rounds.dart';
import 'paint_probe.dart';

const _titles = ['Copy', 'Share', 'Rename', 'Move', 'Delete'];

Widget _app(
  Widget anchor, {
  Alignment alignment = const Alignment(0, -0.6),
  VoidCallback? onPage,
  GlassRenderer renderer = const FlatGlassRenderer(),
}) => WidgetsApp(
  color: const Color(0xFF000000),
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(builder: builder, settings: settings),
  builder: (context, child) => GlassScope(renderer: renderer, child: child!),
  home: Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPage,
          child: const ColoredBox(color: Color(0xFFF2F2F7)),
        ),
      ),
      Align(alignment: alignment, child: anchor),
    ],
  ),
);

List<GlassMenuEntry> _entries(List<String> log, {int count = 2}) => [
  for (final title in _titles.take(count))
    GlassMenuItem(title: title, onPressed: () => log.add(title)),
];

Widget _button(
  List<String> log, {
  int count = 3,
  GlassMenuController? controller,
}) => GlassMenuAnchor(
  controller: controller,
  menuChildren: _entries(log, count: count),
  builder: (context, controller, child) => GlassButton(
    key: const Key('button'),
    onPressed: controller.open,
    semanticLabel: 'More',
    child: const Text('More'),
  ),
);

final _source = find.byKey(const Key('button'));

// The layer the anchor puts its control on.
RenderBox _controlLayer(WidgetTester tester) => tester.renderObject(
  find
      .ancestor(
        of: find.byType(GlassSourceScope),
        matching: find.byType(RepaintBoundary),
      )
      .first,
);

// The nearest layer around what [finder] finds.
RenderBox _layerAround(WidgetTester tester, Finder finder) =>
    tester.renderObject(
      find.ancestor(of: finder, matching: find.byType(RepaintBoundary)).first,
    );

// Where the composited layers put [box]'s own layer on screen, in logical
// pixels, or null while that layer is on no screen.
Rect? _drawn(WidgetTester tester, RenderBox box) {
  final layer = box.debugLayer;
  if (layer is! OffsetLayer || !layer.attached) return null;
  final chain = <Layer>[];
  for (Layer? at = layer; at != null; at = at.parent) {
    chain.add(at);
  }
  final transform = Matrix4.identity();
  for (var i = chain.length - 1; i > 0; i--) {
    (chain[i] as ContainerLayer).applyTransform(chain[i - 1], transform);
  }
  transform.translateByDouble(layer.offset.dx, layer.offset.dy, 0, 1);
  final physical = MatrixUtils.transformRect(
    transform,
    Offset.zero & box.size,
  );
  final ratio = tester.view.devicePixelRatio;
  return Rect.fromLTRB(
    physical.left / ratio,
    physical.top / ratio,
    physical.right / ratio,
    physical.bottom / ratio,
  );
}

// Whether [drawn] stands off [rest] by more than half a point: drawn by the
// menu's morph, not in place.
bool _moved(Rect drawn, Rect rest) =>
    (drawn.left - rest.left).abs() > 0.5 ||
    (drawn.top - rest.top).abs() > 0.5 ||
    (drawn.right - rest.right).abs() > 0.5 ||
    (drawn.bottom - rest.bottom).abs() > 0.5;

// The opacity of the menu's glass, or null once the menu has gone.
double? _menuOpacity(WidgetTester tester) {
  final panels = menuPanels(tester);
  return panels.isEmpty ? null : panels.single.opacity;
}

void main() {
  testWidgets("a menu keeps clear of the top padding, whatever window's "
      'buttons the first row holds', (tester) async {
    for (final controls in [
      GlassWindowControls.none,
      const GlassWindowControls(
        left: 62,
        lineCenter: 28,
      ),
    ]) {
      const GlassTestWindow(
        '402 x 874, 52 points of padding on top',
        size: Size(402, 874),
        padding: EdgeInsets.only(top: 52),
      ).apply(tester);
      final controller = GlassMenuController();
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFF000000),
          pageRouteBuilder: <T>(settings, builder) =>
              GlassPageRoute<T>(builder: builder, settings: settings),
          builder: (context, child) => GlassEnvironmentOverride(
            windowControls: controls,
            child: GlassTestScope(
              child: child!,
            ),
          ),
          home: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: GlassMenuAnchor(
                controller: controller,
                menuChildren: _entries(<String>[]),
                builder: (context, controller, child) =>
                    const SizedBox(width: 40, height: 40),
              ),
            ),
          ),
        ),
      );
      controller.open();
      await tester.settleMotion();
      expect(
        tester.getRect(find.text('Copy')).top,
        greaterThanOrEqualTo(52),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets("a menu lays out its inside by its style's metrics, grown "
      'with the text as the standard ones are', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    for (final (metrics, scale, width, pitch) in [
      (null, 1.0, 250.0, 42.0),
      (const GlassMenuMetrics(width: 300, rowHeight: 50), 1.0, 300.0, 50.0),
      (
        const GlassMenuMetrics(width: 300, rowHeight: 50),
        40 / 17,
        402 - 32.0,
        50 * 96.67 / 42,
      ),
    ]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      final controller = GlassMenuController();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        GlassTestApp(
          theme: GlassThemeData(styles: [GlassMenuStyle(metrics: metrics)]),
          home: Align(
            alignment: const Alignment(0, -0.6),
            child: GlassMenuAnchor(
              controller: controller,
              menuChildren: _entries(<String>[]),
              builder: (context, controller, child) =>
                  const SizedBox(width: 40, height: 40),
            ),
          ),
        ),
      );
      controller.open();
      await tester.settleMotion();
      final motion = menuLayerMotion(tester)!;
      expect(
        motion.menuRect.width,
        moreOrLessEquals(width),
        reason: '$metrics',
      );
      expect(
        tester.getTopLeft(find.text('Share')).dy -
            tester.getTopLeft(find.text('Copy')).dy,
        moreOrLessEquals(pitch, epsilon: 0.01),
        reason: '$metrics at $scale',
      );
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('what the menu grows out of leaves the screen while the menu '
      'is open and comes back when it closes, a button or not', (tester) async {
    for (final button in [true, false]) {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassMenuController();
      var paints = 0;
      final label = SizedBox(
        width: 60,
        height: 30,
        child: CustomPaint(
          key: const Key('probe'),
          painter: PaintProbe(() => paints++),
        ),
      );
      await tester.pumpWidget(
        _app(
          GlassMenuAnchor(
            controller: controller,
            menuChildren: _entries(<String>[]),
            child: button
                ? GlassButton(onPressed: controller.open, child: label)
                : label,
          ),
        ),
      );
      Future<bool> painted() async {
        paints = 0;
        await repaint(tester, find.byKey(const Key('probe')));
        return paints > 0;
      }

      expect(await painted(), isTrue, reason: 'button $button');
      controller.open();
      await tester.settleMotion();
      expect(find.text('Copy'), findsOneWidget);
      expect(await painted(), isFalse, reason: 'button $button');
      controller.close();
      await tester.settleMotion();
      expect(await painted(), isTrue, reason: 'button $button');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a title that takes the chosen item rides the closing menu '
      'live and lands where the control stands with it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    const long = 'Date of the last watering';
    var sort = 'Name';
    await tester.pumpWidget(
      _app(
        alignment: const Alignment(-0.9, -0.6),
        StatefulBuilder(
          builder: (context, setState) => GlassMenuAnchor(
            menuChildren: [
              for (final title in const ['Name', long])
                GlassMenuItem(
                  title: title,
                  onPressed: () => setState(() => sort = title),
                ),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: Text('Sort by $sort'),
            ),
          ),
        ),
      ),
    );
    final before = tester.getRect(find.byType(GlassButton));
    await tester.tap(find.byType(GlassButton));
    await tester.settleMotion();
    await tester.tap(find.text(long));
    final title = find.text('Sort by $long');
    for (var i = 0; i < 4 && title.evaluate().isEmpty; i++) {
      await tester.pump(glassPumpStep);
    }
    expect(title, findsOneWidget);
    Rect? last;
    var frames = 0;
    for (; frames < 120; frames++) {
      if (_drawn(tester, _controlLayer(tester)) != null) break;
      last = _drawn(tester, _layerAround(tester, title)) ?? last;
      await tester.pump(glassPumpStep);
    }
    expect(frames, lessThan(120), reason: 'the control shows again');
    expect(find.text('Name'), findsNothing);
    expect(
      tester.getRect(find.byType(GlassButton)).width,
      greaterThan(before.width + 40),
    );
    final rest = tester.getRect(title);
    expect(last, isNotNull, reason: 'the new title rode the morph');
    for (final (drawn, real) in [
      (last!.left, rest.left),
      (last.top, rest.top),
      (last.right, rest.right),
      (last.bottom, rest.bottom),
    ]) {
      expect(drawn, moreOrLessEquals(real, epsilon: 0.5));
    }
  });

  testWidgets('a control without glass rides the morph whole as the menu '
      'glass appears over it, and comes back as the glass goes; glass in the '
      "control keeps the menu's glass whole, and a glass button's label "
      'rides it', (tester) async {
    for (final kind in ['text', 'raw', 'glass', 'undescribed']) {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassMenuController();
      await tester.pumpWidget(
        _app(
          GlassMenuAnchor(
            controller: controller,
            menuChildren: _entries(<String>[]),
            builder: (context, controller, child) => switch (kind) {
              'text' => const Text('More'),
              'raw' => RawGlassButton(
                onPressed: controller.open,
                builder: (context, details) => ColoredBox(
                  color: const Color(0xFF3060F0),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: details.label,
                  ),
                ),
                child: const Text('More'),
              ),
              'glass' => GlassButton(
                onPressed: controller.open,
                child: const Text('More'),
              ),
              _ => const GlassSurface(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('More'),
                ),
              ),
            },
          ),
        ),
      );
      final control = _controlLayer(tester);
      final controlRest = _drawn(tester, control)!;
      final labelRest = tester.getRect(find.text('More'));
      controller.open();
      await tester.pump();
      final opening = <double>[];
      var controlRode = false;
      var controlShown = false;
      var labelRode = false;
      for (var i = 0; i < 40; i++) {
        await tester.pump(glassPumpStep);
        opening.add(_menuOpacity(tester)!);
        final drawn = _drawn(tester, control);
        if (drawn != null) {
          controlShown = true;
          if (_moved(drawn, controlRest)) controlRode = true;
        }
        final label = _drawn(tester, _layerAround(tester, find.text('More')));
        if (label != null && _moved(label, labelRest)) labelRode = true;
      }
      await tester.settleMotion();
      expect(_menuOpacity(tester), 1, reason: kind);
      expect(_drawn(tester, control), isNull, reason: kind);
      controller.close();
      final closing = <double>[];
      for (var i = 0; i < 120; i++) {
        await tester.pump(glassPumpStep);
        final glass = _menuOpacity(tester);
        if (glass == null) break;
        closing.add(glass);
      }
      expect(_menuOpacity(tester), isNull, reason: kind);
      expect(_drawn(tester, control), controlRest, reason: kind);
      if (kind == 'glass' || kind == 'undescribed') {
        expect(controlShown, isFalse, reason: 'its glass is drawn once');
        if (kind == 'glass') expect(labelRode, isTrue, reason: kind);
        expect(opening.every((glass) => glass == 1), isTrue, reason: kind);
        expect(closing.every((glass) => glass == 1), isTrue, reason: kind);
      } else {
        expect(controlRode, isTrue, reason: kind);
        expect(opening.first, lessThan(0.25), reason: kind);
        expect(closing.last, lessThan(0.05), reason: kind);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('on the liquid renderer the control rides the morph from its '
      'own layer, glass or not', (tester) async {
    for (final glass in [false, true]) {
      GlassTestWindows.iPhone.apply(tester);
      final controller = GlassMenuController();
      await tester.pumpWidget(
        _app(
          renderer: const LiquidGlassRenderer(),
          GlassMenuAnchor(
            controller: controller,
            menuChildren: _entries(<String>[]),
            builder: (context, controller, child) => glass
                ? GlassButton(
                    onPressed: controller.open,
                    child: const Text('More'),
                  )
                : const Text('More'),
          ),
        ),
      );
      final rides = glass
          ? _layerAround(tester, find.text('More'))
          : _controlLayer(tester);
      final rest = tester.getRect(find.text('More'));
      final at = rides.localToGlobal(Offset.zero);
      final restOfRides = at & rides.size;
      controller.open();
      await tester.pump();
      var rode = false;
      for (var i = 0; i < 12; i++) {
        await tester.pump(glassPumpStep);
        final drawn = _drawn(tester, rides);
        if (drawn != null && _moved(drawn, restOfRides)) rode = true;
      }
      expect(rode, isTrue, reason: 'glass $glass');
      await tester.settleMotion();
      controller.close();
      await tester.settleMotion();
      expect(_menuOpacity(tester), isNull, reason: 'glass $glass');
      expect(tester.getRect(find.text('More')), rest, reason: 'glass $glass');
      expect(
        _drawn(tester, rides),
        rectMoreOrLessEquals(restOfRides),
        reason: 'glass $glass',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a button whose action opens the menu opens it on a tap after '
      'the measured delay, and the builder sees it open; it comes to rest '
      "with its first row no higher than the button's top", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final open = <bool>[];
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: _entries(<String>[]),
          builder: (context, controller, child) {
            open.add(controller.isOpen);
            return GlassButton(
              key: const Key('button'),
              onPressed: controller.open,
              child: child!,
            );
          },
          child: const Text('More'),
        ),
      ),
    );
    await tester.tap(_source);
    await tester.pump();
    expect(find.text('Copy'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Copy'), findsOneWidget);
    expect(await tester.settleMotion(), lessThan(120));
    expect(open.last, isTrue);
    expect(find.text('Share'), findsOneWidget);
    expect(
      tester.getRect(find.text('Copy')).top,
      greaterThan(tester.getRect(_source).top - 1),
    );
  });

  testWidgets('onOpen and onClose bracket the menu, and a menu that goes '
      'with its anchor reports it closed', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final calls = <String>[];
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          controller: controller,
          onOpen: () => calls.add('open'),
          onClose: () => calls.add('close'),
          menuChildren: _entries(<String>[]),
          builder: (context, controller, child) => GlassButton(
            onPressed: controller.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    controller.open();
    await tester.settleMotion();
    expect(calls, ['open']);
    controller.close();
    await tester.settleMotion();
    expect(calls, ['open', 'close']);
    controller.open();
    await tester.settleMotion();
    await tester.pumpWidget(const SizedBox());
    expect(calls, ['open', 'close', 'open', 'close']);
  });

  testWidgets('plain text in a raw button is a source: a tap opens the menu '
      'and a row closes it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: _entries(log),
          builder: (context, controller, child) => RawGlassButton(
            onPressed: controller.open,
            builder: (context, details) => details.label,
            child: child!,
          ),
          child: const SizedBox(
            width: 100,
            height: 44,
            child: Center(child: Text('Sort')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Sort'));
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Share'));
    await tester.settleMotion();
    expect(log, ['Share']);
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('a menu inside a presentation context stays inside it, and its '
      'rows take a tap there', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    const titles = ['Copy', 'Share', 'Rename', 'Move'];
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        Padding(
          padding: const EdgeInsets.fromLTRB(40, 100, 40, 474),
          child: PresentationContext(
            child: Navigator(
              onGenerateInitialRoutes: (navigator, name) => [
                PageRouteBuilder<void>(
                  pageBuilder: (context, animation, secondary) => Align(
                    alignment: const Alignment(0, 0.6),
                    child: GlassMenuAnchor(
                      controller: controller,
                      menuChildren: [
                        for (final title in titles)
                          GlassMenuItem(
                            title: title,
                            onPressed: () => log.add(title),
                          ),
                      ],
                      builder: (context, controller, child) =>
                          const SizedBox(width: 40, height: 40),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        alignment: Alignment.topLeft,
      ),
    );
    final frame = tester.getRect(find.byType(PresentationContext));
    controller.open();
    await tester.settleMotion();
    for (final title in titles) {
      final row = tester.getRect(find.text(title));
      expect(frame.contains(row.topLeft), isTrue, reason: '$title at $row');
      expect(frame.contains(row.bottomRight), isTrue, reason: '$title at $row');
    }
    await tester.tap(find.text('Share'));
    await tester.settleMotion();
    expect(log, ['Share']);
  });

  testWidgets('a button with an action of its own runs it on a tap, Space '
      'and Enter, and a hold opens the menu, which stays open when the finger '
      'lifts on the button', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: _entries(log),
          builder: (context, controller, child) => GlassButton(
            key: const Key('button'),
            focusNode: focus,
            onPressed: () => log.add('pressed'),
            child: const Text('Share'),
          ),
        ),
      ),
    );
    await tester.tap(_source);
    await tester.settleMotion();
    expect(log, ['pressed']);
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.settleMotion();
    expect(log, ['pressed', 'pressed']);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settleMotion();
    expect(log, ['pressed', 'pressed', 'pressed']);
    expect(find.text('Copy'), findsNothing);
    final gesture = await tester.startGesture(
      tester.getCenter(_source),
    );
    await tester.pumpMotionFrames(30);
    expect(find.text('Copy'), findsOneWidget);
    await gesture.up();
    await tester.settleMotion();
    expect(log, ['pressed', 'pressed', 'pressed']);
    expect(find.text('Copy'), findsOneWidget, reason: 'released on the button');
  });

  testWidgets('typed letters move the focus to the row they start, one '
      'letter again to the next such row', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: [
            for (final title in ['Copy', 'Save', 'Share', 'Sort', 'Delete'])
              GlassMenuItem(title: title, onPressed: () => log.add(title)),
          ],
          builder: (context, controller, child) => GlassButton(
            focusNode: focus,
            onPressed: controller.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settleMotion();
    Future<String> choose(List<LogicalKeyboardKey> keys) async {
      for (final key in keys) {
        await tester.sendKeyEvent(key);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.settleMotion();
      return log.last;
    }

    expect(
      await choose([LogicalKeyboardKey.keyS, LogicalKeyboardKey.keyH]),
      'Share',
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settleMotion();
    expect(
      await choose([LogicalKeyboardKey.keyS, LogicalKeyboardKey.keyS]),
      'Share',
    );
  });

  testWidgets('the control reads as an expandable button named by its label, '
      'and the focus comes back to it when the menu closes', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: _entries(<String>[]),
          builder: (context, controller, child) => GlassButton(
            focusNode: focus,
            onPressed: controller.open,
            semanticLabel: 'More',
            child: const Text('...'),
          ),
        ),
      ),
    );
    final node = tester
        .getSemantics(find.bySemanticsLabel('More'))
        .getSemanticsData();
    expect(node.flagsCollection.isExpanded, Tristate.isFalse);
    expect(node.flagsCollection.isButton, isTrue);
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
    expect(focus.hasFocus, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);
    expect(focus.hasFocus, isTrue);
    handle.dispose();
  });

  testWidgets('a menu its source does not name reads "Menu" over a barrier '
      'read as "Dismiss menu"', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: _entries(<String>[]),
          builder: (context, controller, child) => RawGlassButton(
            onPressed: controller.open,
            builder: (context, details) => details.label,
            child: child!,
          ),
          child: const SizedBox(width: 100, height: 44, child: Text('Sort')),
        ),
      ),
    );
    await tester.tap(find.text('Sort'));
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Menu'), findsOneWidget);
    expect(find.bySemanticsLabel('Dismiss menu'), findsOneWidget);
    handle.dispose();
  });

  testWidgets("an open submenu's bold title keeps the menu's own text size", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          controller: controller,
          style: const GlassMenuStyle(textStyle: TextStyle(fontSize: 15)),
          menuChildren: [
            GlassSubmenu(
              title: 'More',
              children: [GlassMenuItem(title: 'Inner', onPressed: () {})],
            ),
          ],
          builder: (context, controller, child) =>
              const SizedBox(width: 40, height: 40),
        ),
      ),
    );
    controller.open();
    await tester.settleMotion();
    await tester.tap(find.text('More'));
    await tester.settleMotion();
    final titles = tester.widgetList<Text>(find.text('More')).toList();
    expect(titles.length, greaterThanOrEqualTo(2));
    expect(
      titles.map((title) => title.style?.fontSize),
      everyElement(15),
    );
    expect(
      titles.map((title) => title.style?.fontWeight),
      contains(FontWeight.w600),
    );
  });

  testWidgets('the root list of a menu takes no scroll while a submenu card '
      'covers it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          controller: controller,
          menuChildren: [
            GlassSubmenu(
              title: 'More',
              children: [GlassMenuItem(title: 'Inner', onPressed: () {})],
            ),
            for (var i = 0; i < 30; i++)
              GlassMenuItem(title: 'Row $i', onPressed: () {}),
          ],
          builder: (context, controller, child) =>
              const SizedBox(width: 40, height: 40),
        ),
      ),
    );
    controller.open();
    await tester.settleMotion();
    double offset() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;
    await tester.drag(find.text('Row 3'), const Offset(0, -80));
    await tester.settleMotion();
    expect(offset(), greaterThan(0));
    await tester.drag(find.text('Row 3'), const Offset(0, 400));
    await tester.settleMotion();
    expect(offset(), 0);
    await tester.tap(find.text('More'));
    await tester.settleMotion();
    expect(find.text('Inner'), findsOneWidget);
    await tester.drag(find.text('Row 5'), const Offset(0, -80));
    await tester.settleMotion();
    expect(offset(), 0);
  });

  testWidgets("an app's anchor scales its control under a finger only with "
      'scalesOnPress', (tester) async {
    for (final scales in [true, false]) {
      GlassTestWindows.iPhone.apply(tester);
      await tester.pumpWidget(
        _app(
          GlassMenuAnchor(
            menuChildren: _entries(<String>[]),
            scalesOnPress: scales,
            child: const SizedBox(key: Key('item'), width: 60, height: 44),
          ),
        ),
      );
      final item = find.byKey(const Key('item'));
      final rest = tester.getRect(item);
      final finger = await tester.startGesture(rest.center);
      await tester.pump(const Duration(milliseconds: 100));
      final pressed = tester.getRect(item);
      if (scales) {
        expect(pressed.width, greaterThan(rest.width + 0.5));
      } else {
        expect(pressed, rest);
      }
      await finger.cancel();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets("an app's anchor grows its menu out of the source it names, in "
      'the look it gives, and hides its held source while the menu shows, '
      "as a bar item's menu", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassMenuController();
    final held = MotionSource(debugLabel: 'capsule');
    const capsule = Rect.fromLTWH(140, 200, 120, 44);
    const item = Rect.fromLTWH(200, 200, 60, 44);
    var paints = 0;
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: true,
        child: _app(
          Stack(
            children: [
              Positioned.fromRect(
                rect: capsule,
                child: MotionSourceBox(
                  source: held,
                  child: CustomPaint(
                    key: const Key('capsule'),
                    painter: PaintProbe(() => paints++),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: item,
                child: GlassMenuAnchor(
                  controller: controller,
                  menuChildren: _entries(<String>[]),
                  sourceOf: (overlay) => MenuCapsuleSource(
                    capsule: capsule,
                    item: item,
                    height: 44,
                    alone: false,
                  ),
                  sourceLook: const SizedBox.expand(key: Key('look')),
                  heldSource: held,
                  scalesOnPress: false,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    Future<bool> painted() async {
      paints = 0;
      await repaint(tester, find.byKey(const Key('capsule')));
      return paints > 0;
    }

    expect(held.isHidden, isFalse);
    controller.open();
    await tester.pump();
    await tester.pump(glassPumpStep);
    final source = [
      for (final element in find.byType(GlassSurface).evaluate())
        if ((element.widget as GlassSurface).role == GlassRole.panel)
          (element.widget as GlassSurface).frame!.value.rect!,
    ].first;
    for (final (drawn, given) in [
      (source.left, capsule.left),
      (source.top, capsule.top),
      (source.right, capsule.right),
      (source.bottom, capsule.bottom),
    ]) {
      expect(drawn, moreOrLessEquals(given, epsilon: 0.5));
    }
    expect(find.byKey(const Key('look')), findsOneWidget);
    await tester.settleMotion();
    expect(find.text('Copy'), findsOneWidget);
    expect(held.isHidden, isTrue);
    expect(await painted(), isFalse);
    controller.close();
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);
    expect(held.isHidden, isFalse);
    expect(await painted(), isTrue);
  });

  testWidgets('under Reduce Motion a first open from code fades the menu in '
      'at its frame while the button fades out on glass of its own, and the '
      'close runs the other way', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassMenuController();
    await tester.pumpWidget(
      MotionTraitsOverride(
        reduceMotion: true,
        child: _app(
          GlassMenuAnchor(
            controller: controller,
            menuChildren: _entries(<String>[]),
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    final button = tester.getRect(find.byType(GlassButton));
    controller.open();
    final menus = <GlassFrame>[];
    final sources = <GlassFrame>[];
    Future<void> record(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(glassPumpStep);
        final panels = menuPanels(tester);
        if (panels.isEmpty) return;
        expect(panels, hasLength(2));
        sources.add(panels.first);
        menus.add(panels.last);
      }
    }

    await record(60);
    final rest = menus.last.rect!;
    expect(rest.left, closeTo(button.center.dx - 125, 0.01));
    expect(rest.top, closeTo(button.top, 0.01));
    for (final menu in menus) {
      expect(menu.rect, rest);
    }
    for (final source in sources) {
      expect(source.rect, button);
    }
    for (var i = 1; i < menus.length; i++) {
      expect(menus[i].opacity, greaterThanOrEqualTo(menus[i - 1].opacity));
      expect(
        sources[i].opacity,
        closeTo(1 - menus[i].opacity.clamp(0.0, 1.0), 1e-9),
      );
    }
    expect(menus.first.opacity, lessThan(0.5));
    expect(menus.last.opacity, closeTo(1, 0.01));
    menus.clear();
    sources.clear();
    controller.close();
    await record(120);
    expect(menuPanels(tester), isEmpty);
    expect(menus.length, greaterThan(10));
    for (final menu in menus) {
      expect(menu.rect, rest);
    }
    for (var i = 1; i < menus.length; i++) {
      expect(menus[i].opacity, lessThanOrEqualTo(menus[i - 1].opacity));
      expect(sources[i].rect, button);
    }
  });

  testWidgets('a row fires its action before the menu closes', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(_button(log)));
    await tester.tap(_source);
    await tester.settleMotion();
    await tester.tapAt(tester.getCenter(find.text('Share')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(log, ['Share']);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Share'), findsOneWidget, reason: 'still closing');
    expect(await tester.settleMotion(), lessThan(120));
    expect(find.text('Share'), findsNothing);
    expect(log, ['Share']);
  });

  testWidgets('a hold opens the menu under the finger, and the finger slides '
      'to a row and chooses it on release', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(_app(_button(log, count: 5)));
    final gesture = await tester.startGesture(tester.getCenter(_source));
    await tester.pumpMotionFrames(30);
    expect(find.text('Rename'), findsOneWidget);
    await gesture.moveTo(tester.getCenter(find.text('Rename')));
    await tester.pump(glassPumpStep);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 20));
    expect(log, ['Rename']);
    await tester.settleMotion();
    expect(find.text('Rename'), findsNothing);
  });

  testWidgets('a tap outside closes the menu without an action and without '
      'reaching the page', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    var page = 0;
    await tester.pumpWidget(_app(_button(log), onPage: () => page++));
    await tester.tap(_source);
    await tester.settleMotion();
    await tester.tapAt(const Offset(20, 800));
    expect(await tester.settleMotion(), lessThan(120));
    expect(find.text('Copy'), findsNothing);
    expect(log, isEmpty);
    expect(page, 0);
    await tester.tapAt(const Offset(20, 800));
    expect(page, 1, reason: 'a closed menu leaves the page its taps');
  });

  testWidgets('Escape and a pop close the menu, not the page', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(_app(_button(<String>[])));
    await tester.tap(_source);
    await tester.settleMotion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);

    await tester.tap(_source);
    await tester.settleMotion();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(await navigator.maybePop(), isTrue);
    await tester.settleMotion();
    expect(find.text('Copy'), findsNothing);
    expect(_source, findsOneWidget);
  });

  testWidgets('a controller opens and closes the menu', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final controller = GlassMenuController();
    await tester.pumpWidget(_app(_button(<String>[], controller: controller)));
    expect(controller.isOpen, isFalse);
    controller.open();
    await tester.settleMotion();
    expect(controller.isOpen, isTrue);
    expect(find.text('Copy'), findsOneWidget);
    controller.close();
    await tester.settleMotion();
    expect(controller.isOpen, isFalse);
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets('a menu below the middle opens up with its rows reversed', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(_button(<String>[]), alignment: const Alignment(0, 0.7)),
    );
    await tester.tap(_source);
    await tester.settleMotion();
    final copy = tester.getRect(find.text('Copy'));
    final share = tester.getRect(find.text('Share'));
    expect(copy.top, greaterThan(share.top));
    expect(copy.bottom, lessThan(tester.getRect(_source).bottom + 1));
  });

  testWidgets('screen readers see an expandable button, then a menu of '
      'items in its place', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(_button(<String>[])));
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('More'))
          .flagsCollection
          .isExpanded,
      Tristate.isFalse,
    );
    await tester.tap(_source);
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Copy'), findsOneWidget);
    final menu = tester.getSemantics(find.bySemanticsLabel('More').last);
    expect(menu.flagsCollection.scopesRoute, isTrue);
    expect(menu.getSemanticsData().hasAction(SemanticsAction.dismiss), isTrue);
    menu.owner!.performAction(menu.id, SemanticsAction.dismiss);
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Copy'), findsNothing);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('More'))
          .flagsCollection
          .isExpanded,
      Tristate.isFalse,
    );
    handle.dispose();
  });

  testWidgets("a screen reader's long press on the button opens its menu", (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(_button(<String>[])));
    final button = tester.getSemantics(find.bySemanticsLabel('More'));
    expect(
      button.getSemanticsData().hasAction(SemanticsAction.longPress),
      isTrue,
    );
    button.owner!.performAction(button.id, SemanticsAction.longPress);
    await tester.settleMotion();
    expect(find.bySemanticsLabel('Copy'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('on the liquid renderer the menu and the button are one glass '
      'body while they part', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(_button(<String>[]), renderer: const LiquidGlassRenderer()),
    );
    await tester.tap(_source);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final fields = <LiquidGlassField?>[];
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      final layers = tester.widgetList<LiquidGlassLayer>(
        find.byType(LiquidGlassLayer),
      );
      fields.addAll([for (final layer in layers) layer.frame?.value.field]);
    }
    expect(fields.whereType<LiquidGlassField>(), isNotEmpty);
    await tester.settleMotion();
    final layers = tester.widgetList<LiquidGlassLayer>(
      find.byType(LiquidGlassLayer),
    );
    expect(
      [for (final layer in layers) layer.frame?.value.field],
      everyElement(isNull),
      reason: 'at rest the menu is a rounded box',
    );
  });

  testWidgets('a submenu row opens its card over the menu; a card row acts '
      'and the header goes back', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final log = <String>[];
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: [
            GlassMenuItem(title: 'Copy', onPressed: () => log.add('Copy')),
            GlassSubmenu(
              title: 'Sort By',
              children: [
                GlassMenuItem(title: 'Name', onPressed: () => log.add('Name')),
                GlassMenuItem(title: 'Date', onPressed: () => log.add('Date')),
              ],
            ),
          ],
          builder: (context, controller, child) => GlassButton(
            key: const Key('button'),
            onPressed: controller.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    await tester.tap(_source);
    await tester.settleMotion();
    expect(find.text('Name'), findsNothing);
    await tester.tapAt(tester.getCenter(find.text('Sort By')));
    await tester.settleMotion();
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settleMotion();
    expect(find.text('Name'), findsNothing, reason: 'Escape goes back first');
    expect(find.text('Copy'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.text('Sort By')));
    await tester.settleMotion();
    await tester.tapAt(tester.getCenter(find.text('Date')));
    await tester.settleMotion();
    expect(log, ['Date']);
    expect(find.text('Copy'), findsNothing);
  });

  testWidgets("the highlight on a card's chosen row fades with the card's "
      'rows as the menu closes', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: [
            GlassSubmenu(
              title: 'Sort By',
              children: [
                GlassMenuItem(title: 'Name', onPressed: () {}),
                GlassMenuItem(title: 'Date', onPressed: () {}),
              ],
            ),
          ],
          builder: (context, controller, child) => GlassButton(
            key: const Key('button'),
            onPressed: controller.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    await tester.tap(_source);
    await tester.settleMotion();
    await tester.tapAt(tester.getCenter(find.text('Sort By')));
    await tester.settleMotion();
    double opacityOf(Finder finder) {
      var opacity = 1.0;
      for (
        RenderObject? at = tester.renderObject(finder);
        at != null;
        at = at.parent
      ) {
        if (at is RenderOpacity) opacity *= at.opacity;
      }
      return opacity;
    }

    final row = find.text('Date');
    final highlight = find.byType(GlassMenuHighlight).last;
    await tester.tapAt(tester.getCenter(row));
    final fades = <double>[];
    while (row.evaluate().isNotEmpty) {
      final rrect = tester
          .widget<GlassMenuHighlight>(highlight)
          .details
          .rrect
          .value;
      if (rrect != null) {
        expect(opacityOf(highlight), opacityOf(row));
        fades.add(opacityOf(highlight));
      }
      await tester.pump(glassPumpStep);
    }
    expect(fades.first, 1);
    expect(fades.last, 0);
  });

  testWidgets('a prominent button keeps its color on the glass at both '
      'hand-offs and crosses it into the menu glass as its label fades', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          menuChildren: _entries(<String>[]),
          builder: (context, controller, child) => GlassButton.prominent(
            key: const Key('button'),
            onPressed: controller.open,
            child: const Text('Add'),
          ),
        ),
      ),
    );
    await tester.tap(_source);
    final opening = <double>[];
    for (var i = 0; i < 30; i++) {
      await tester.pump(glassPumpStep);
      if (menuPanels(tester).firstOrNull case final frame?) {
        expect(frame.tint, isNotNull);
        opening.add(frame.tintAmount);
      }
    }
    expect(opening.first, greaterThan(0.95));
    await tester.settleMotion();
    expect(menuPanels(tester).firstOrNull!.tintAmount, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    double? last;
    for (var i = 0; i < 120; i++) {
      await tester.pump(glassPumpStep);
      final frame = menuPanels(tester).firstOrNull;
      if (frame == null) break;
      last = frame.tintAmount;
    }
    expect(menuPanels(tester).firstOrNull, isNull);
    expect(last, greaterThan(0.95));
  });

  testWidgets('a shown menu takes its source where a scroll under it moves '
      'it, in the frame of the scroll', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _app(
        ListView(
          controller: scroll,
          children: [
            const SizedBox(height: 200),
            Center(child: _button(<String>[])),
            const SizedBox(height: 2000),
          ],
        ),
        alignment: Alignment.topCenter,
      ),
    );
    await tester.tap(find.byKey(const Key('button')));
    await tester.settleMotion();
    final before = menuLayerMotion(tester)!.source.body;
    expect(before, tester.getRect(find.byKey(const Key('button'))));

    for (var i = 1; i <= 3; i++) {
      scroll.jumpTo(i * 30.0);
      await tester.pump();
      expect(
        menuLayerMotion(tester)!.source.body,
        before.shift(Offset(0, -i * 30.0)),
        reason: 'scroll $i',
      );
    }
  });

  for (final glass in [true, false]) {
    testWidgets('a menu opened by a held press on '
        '${glass ? 'a glass button' : 'a control without glass'} grows out '
        'of the control at rest, without the press it gave it', (
      tester,
    ) async {
      GlassTestWindows.iPhone.apply(tester);
      const control = Key('control');
      await tester.pumpWidget(
        _app(
          GlassMenuAnchor(
            menuChildren: _entries(<String>[]),
            builder: (context, controller, child) => glass
                ? GlassButton(
                    key: control,
                    onPressed: controller.open,
                    child: const Text('More'),
                  )
                : GestureDetector(
                    key: control,
                    behavior: HitTestBehavior.opaque,
                    onTap: controller.open,
                    child: const SizedBox(width: 90, height: 40),
                  ),
          ),
        ),
      );
      final rest = tester.getRect(find.byKey(control));
      final press = await tester.startGesture(rest.center);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await press.up();
      await tester.settleMotion();
      expect(
        menuLayerMotion(tester)!.source.shape,
        rectMoreOrLessEquals(rest, epsilon: 1e-6),
      );
    });
  }

  testWidgets('a menu tapped open grows out of its control where a scroll '
      'moved it while the menu waited to show', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    const control = Key('control');
    await tester.pumpWidget(
      _app(
        ListView(
          controller: scroll,
          children: [
            const SizedBox(height: 300),
            Center(
              child: GlassMenuAnchor(
                menuChildren: _entries(<String>[]),
                builder: (context, controller, child) => GestureDetector(
                  key: control,
                  behavior: HitTestBehavior.opaque,
                  onTap: controller.open,
                  child: const SizedBox(width: 90, height: 40),
                ),
              ),
            ),
            const SizedBox(height: 3000),
          ],
        ),
        alignment: Alignment.topCenter,
      ),
    );
    await tester.tap(find.byKey(control));
    expect(menuLayerMotion(tester), isNull);
    scroll.jumpTo(40);
    await tester.settleMotion();
    expect(
      menuLayerMotion(tester)!.source.shape,
      rectMoreOrLessEquals(tester.getRect(find.byKey(control)), epsilon: 1e-6),
    );
  });

  testWidgets("an app's anchor that grows its menu out of a source it holds "
      'closes into it where a scroll under it moves it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final controller = GlassMenuController();
    final held = MotionSource(debugLabel: 'capsule');
    final capsule = GlobalKey();
    final item = GlobalKey();
    Rect rectOf(GlobalKey key, RenderBox overlay) {
      final box = key.currentContext!.findRenderObject()! as RenderBox;
      return MatrixUtils.transformRect(
        box.getTransformTo(overlay),
        Offset.zero & box.size,
      );
    }

    await tester.pumpWidget(
      _app(
        ListView(
          controller: scroll,
          children: [
            const SizedBox(height: 300),
            Center(
              child: MotionSourceBox(
                key: capsule,
                source: held,
                child: SizedBox(
                  width: 120,
                  height: 44,
                  child: Row(
                    children: [
                      const SizedBox(width: 60),
                      SizedBox(
                        key: item,
                        width: 60,
                        height: 44,
                        child: GlassMenuAnchor(
                          controller: controller,
                          menuChildren: _entries(<String>[]),
                          sourceOf: (overlay) => MenuCapsuleSource(
                            capsule: rectOf(capsule, overlay),
                            item: rectOf(item, overlay),
                            height: 36,
                            alone: false,
                          ),
                          heldSource: held,
                          scalesOnPress: false,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3000),
          ],
        ),
        alignment: Alignment.topCenter,
      ),
    );
    controller.open();
    await tester.settleMotion();
    controller.close();
    Rect? landed;
    Rect? under;
    for (var i = 1; i <= 60; i++) {
      scroll.jumpTo(i * 6.0);
      await tester.pump(const Duration(milliseconds: 16));
      final motion = menuLayerMotion(tester);
      if (motion == null) break;
      under = tester.getRect(find.byKey(capsule));
      expect(
        motion.source.shape,
        rectMoreOrLessEquals(under, epsilon: 1e-6),
        reason: 'frame $i',
      );
      landed = motion.buttonBlob.rect;
    }
    expect(landed, rectMoreOrLessEquals(under!, epsilon: 1));
  });

  testWidgets('a shown menu at rest runs no resolve round in frames drawn for '
      'something else', (tester) async {
    final tick = ValueNotifier(0);
    addTearDown(tick.dispose);
    await tester.pumpWidget(_app(withRepaintTick(tick, _button(<String>[]))));
    await tester.tap(find.byKey(const Key('button')));
    await tester.settleMotion();
    expect(menuLayerMotion(tester)!.isOpen, isTrue);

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
  });

  testWidgets("a row's focus node and states controller are the app's: the "
      'node takes the focus, the states show pressed, hovered, focused and '
      'disabled while the menu shows, and lose them when it closes', (
    tester,
  ) async {
    GlassTestWindows.iPhone.apply(tester);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final states = WidgetStatesController({WidgetState.error});
    addTearDown(states.dispose);
    final off = WidgetStatesController();
    addTearDown(off.dispose);
    final controller = GlassMenuController();
    await tester.pumpWidget(
      _app(
        GlassMenuAnchor(
          controller: controller,
          menuChildren: [
            GlassMenuItem(
              title: 'Copy',
              focusNode: focus,
              statesController: states,
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Paste',
              enabled: false,
              statesController: off,
            ),
            GlassMenuItem(title: 'Delete', onPressed: () {}),
          ],
          builder: (context, controller, child) => GlassButton(
            onPressed: controller.open,
            child: const Text('More'),
          ),
        ),
      ),
    );
    expect(states.value, {WidgetState.error});
    controller.open();
    await tester.settleMotion();
    expect(states.value, {WidgetState.error});
    expect(off.value, {WidgetState.disabled});

    final finger = await tester.startGesture(
      tester.getCenter(find.text('Copy')),
    );
    await tester.pump();
    expect(states.value, {WidgetState.error, WidgetState.pressed});
    await finger.cancel();
    await tester.pump();
    expect(states.value, {WidgetState.error});

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Copy')));
    await tester.pump();
    expect(states.value, contains(WidgetState.hovered));
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(states.value, isNot(contains(WidgetState.hovered)));

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
    expect(states.value, {WidgetState.error, WidgetState.focused});
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(focus.hasFocus, isFalse);
    expect(states.value, {WidgetState.error});

    controller.close();
    await tester.settleMotion();
    expect(states.value, {WidgetState.error});
    expect(off.value, isEmpty);
  });

  testWidgets('a row that swaps its states controller while the menu shows '
      'shows its states on the new one and leaves the old one as it was; a '
      'swapped focus node takes the focus', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final first = WidgetStatesController({WidgetState.selected});
    addTearDown(first.dispose);
    final second = WidgetStatesController();
    addTearDown(second.dispose);
    final firstFocus = FocusNode();
    addTearDown(firstFocus.dispose);
    final secondFocus = FocusNode();
    addTearDown(secondFocus.dispose);
    final controller = GlassMenuController();
    late StateSetter swap;
    var swapped = false;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            swap = setState;
            return GlassMenuAnchor(
              controller: controller,
              menuChildren: [
                GlassMenuItem(
                  title: 'Copy',
                  statesController: swapped ? second : first,
                  focusNode: swapped ? secondFocus : firstFocus,
                  onPressed: () {},
                ),
                GlassMenuItem(title: 'Delete', onPressed: () {}),
              ],
              builder: (context, controller, child) => GlassButton(
                onPressed: controller.open,
                child: const Text('More'),
              ),
            );
          },
        ),
      ),
    );
    controller.open();
    await tester.settleMotion();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Copy')));
    await tester.pump();
    expect(first.value, {WidgetState.selected, WidgetState.hovered});
    expect(second.value, isEmpty);

    swap(() => swapped = true);
    await tester.settleMotion();
    expect(first.value, {WidgetState.selected, WidgetState.hovered});
    expect(second.value, {WidgetState.hovered});
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(first.value, {WidgetState.selected, WidgetState.hovered});
    expect(second.value, isEmpty);

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    secondFocus.requestFocus();
    await tester.pump();
    expect(secondFocus.hasPrimaryFocus, isTrue);
    expect(second.value, {WidgetState.focused});
    expect(firstFocus.hasFocus, isFalse);
  });

  Future<NavigatorState> pushMenuPage(WidgetTester tester) async {
    await tester.pumpWidget(_app(const SizedBox()));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      navigator.push(
        GlassPageRoute<void>(
          builder: (context) => ColoredBox(
            color: const Color(0xFFF2F2F7),
            child: Center(
              child: GlassMenuAnchor(
                menuChildren: [
                  GlassMenuItem(
                    title: 'Leave',
                    onPressed: () => unawaited(Navigator.maybePop(context)),
                  ),
                ],
                builder: (context, controller, child) => GlassButton(
                  onPressed: controller.open,
                  child: const Text('More'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.settleMotion();
    await tester.tap(find.text('More'));
    await tester.settleMotion();
    return navigator;
  }

  testWidgets('a row that asks its page to pop pops it', (tester) async {
    await pushMenuPage(tester);
    await tester.tap(find.text('Leave'));
    await tester.settleMotion();
    expect(find.text('More'), findsNothing);
  });

  testWidgets('Back goes to the page once the menu closes', (tester) async {
    final navigator = await pushMenuPage(tester);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpMotionFrames(8);
    expect(find.text('Leave'), findsOneWidget);
    await navigator.maybePop();
    await tester.settleMotion();
    expect(find.text('More'), findsNothing);
  });
}
