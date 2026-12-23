import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  GlassRenderer renderer = const FlatGlassRenderer(),
  TextDirection direction = TextDirection.ltr,
  double width = 300,
}) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: direction,
    child: GlassScope(
      renderer: renderer,
      child: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

Widget _item(BuildContext context, GlassSelectorItemDetails item) => SizedBox(
  key: ValueKey('item ${item.index}'),
  width: 40,
  height: 20,
);

RawGlassSelector _selector({
  SelectorLayout layout = const SegmentedSelectorLayout(),
  int? selectedIndex = 0,
  GlassSelectorBuilder? builder,
  GlassSelectorCollapse? collapse,
}) => RawGlassSelector(
  layout: layout,
  collapse: collapse,
  itemCount: 3,
  selectedIndex: selectedIndex,
  onChanged: (_) {},
  itemBuilder: _item,
  builder: builder ?? (context, details) => details.items(),
);

class _NoCollapse() implements GlassSelectorCollapse {
  @override
  MotionSelection<double> get morph => throw UnimplementedError();

  @override
  MotionSelection<double>? get press => null;

  @override
  Rect circleIn(Size size) => Rect.zero;

  @override
  bool get takesFinger => false;

  @override
  final Listenable takesFingerChanges = MotionSelection(() => false);

  @override
  void pressDown(double t, double x) {}

  @override
  bool pressMove(double t, double x) => false;

  @override
  void pressUp(double t) {}

  @override
  void pressCancel(double t) {}

  @override
  void activate() {}
}

// A bar already collapsed into a circle [_circle] gives it, held down by
// a finger when [pressed].
class _Collapsed(
  final Rect Function(Size size) _circle, {
  final bool pressed = false,
}) implements GlassSelectorCollapse {
  @override
  final MotionSelection<double> morph = MotionSelection(() => 1.0);

  @override
  MotionSelection<double>? get press =>
      pressed ? MotionSelection(() => 1.0) : null;

  @override
  Rect circleIn(Size size) => _circle(size);

  @override
  bool get takesFinger => false;

  @override
  final Listenable takesFingerChanges = MotionSelection(() => false);

  @override
  void pressDown(double t, double x) {}

  @override
  bool pressMove(double t, double x) => false;

  @override
  void pressUp(double t) {}

  @override
  void pressCancel(double t) {}

  @override
  void activate() {}
}

class _RecordingContent() implements GlassLensContent {
  int painted = 0;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required GlassFrame frame,
    required Size size,
    required PaintingContextCallback content,
  }) {
    content(context, offset);
    painted++;
  }
}

// What the glass of a selector draws: each surface's role, glass and rect.
List<(GlassRole, Glass, Rect?)> _glass(WidgetTester tester) => [
  for (final surface in tester.widgetList<GlassSurface>(
    find.descendant(
      of: find.byType(RawGlassSelector),
      matching: find.byType(GlassSurface),
    ),
  ))
    (surface.role, surface.glass, surface.frame?.value.rect),
];

// How many of the row's item looks are repaint boundaries.
int _boundaries(WidgetTester tester) {
  var count = 0;
  _row(tester).visitChildren((child) {
    if (child.isRepaintBoundary) count++;
  });
  return count;
}

class _Counting(final VoidCallback _painted) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => _painted();

  @override
  bool shouldRepaint(_Counting oldDelegate) => false;
}

// Where [finder]'s box is painted, read from the layers its repaint
// boundary hangs under, not from its render objects' paint transforms.
Rect _painted(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  RenderObject boundary = box;
  while (!boundary.isRepaintBoundary) {
    boundary = boundary.parent!;
  }
  final chain = <Layer>[];
  for (
    Layer? layer = boundary.debugLayer;
    layer != null;
    layer = layer.parent
  ) {
    chain.add(layer);
  }
  final transform = Matrix4.identity();
  for (var i = chain.length - 2; i > 0; i--) {
    (chain[i] as ContainerLayer).applyTransform(chain[i - 1], transform);
  }
  final offset = (chain.first as OffsetLayer).offset;
  transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  transform.multiply(box.getTransformTo(boundary));
  return MatrixUtils.transformRect(transform, Offset.zero & box.size);
}

RenderBox _row(WidgetTester tester) {
  RenderObject? node = tester.renderObject(
    find.byKey(const ValueKey('item 0')),
  );
  while (node != null && '${node.runtimeType}' != '_RenderSelectorRow') {
    node = node.parent;
  }
  return node! as RenderBox;
}

void main() {
  testWidgets("an app's tab bar layout lays the items out where its geometry "
      'says, and GlassTabBar goes through the same door', (tester) async {
    const layout = TabBarSelectorLayout(
      spans: true,
      host: TabBarHost.circle,
      metrics: GlassTabBarMetrics.wide,
    );
    await tester.pumpWidget(
      _app(_selector(layout: layout), width: 600),
    );
    final box = tester.getRect(find.byType(RawGlassSelector));
    final geometry = layout.geometry(
      600,
      const BoxConstraints(
        minWidth: 600,
        maxWidth: 600,
        maxHeight: 600,
      ).constrain,
      [40, 40, 40],
    );
    expect(box.size, geometry.size);
    expect(box.width, 600);
    for (var i = 0; i < 3; i++) {
      expect(
        tester.getRect(find.byKey(ValueKey('item $i')).first),
        Rect.fromCenter(
          center: geometry.slots[i].center + box.topLeft,
          width: 40,
          height: 20,
        ),
      );
    }

    await tester.pumpWidget(
      _app(
        GlassTabBar(
          destinations: [
            for (var i = 0; i < 3; i++)
              GlassTabDestination(
                icon: const SizedBox.square(dimension: 24),
                label: Text('$i'),
              ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          style: const GlassTabBarStyle(metrics: GlassTabBarMetrics.wide),
          trailing: GlassTabBarAction(
            icon: const SizedBox.square(dimension: 24),
            semanticLabel: 'New',
            onPressed: () {},
          ),
        ),
        width: 600,
      ),
    );
    expect(
      tester.widget<RawGlassSelector>(find.byType(RawGlassSelector)).layout,
      const TabBarSelectorLayout(
        host: TabBarHost.circle,
        metrics: GlassTabBarMetrics.wide,
      ),
    );
  });

  testWidgets('a spanning tab bar layout without a collapse draws its bar '
      'and takes touches where the bar stands; what is beside it stays '
      'free', (tester) async {
    final changed = <int>[];
    var beside = 0;
    late GlassSelectorDetails details;
    Widget bar(TextDirection direction) => _app(
      Stack(
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => beside++,
            ),
          ),
          RawGlassSelector(
            layout: const TabBarSelectorLayout(spans: true),
            itemCount: 3,
            selectedIndex: 1,
            onChanged: changed.add,
            itemBuilder: _item,
            builder: (context, given) {
              details = given;
              return Stack(
                children: [
                  Positioned.fill(
                    child: GlassSelectorBody(
                      details: given,
                      role: GlassRole.bar,
                    ),
                  ),
                  given.items(),
                ],
              );
            },
          ),
        ],
      ),
      direction: direction,
      width: 390,
    );
    for (final direction in TextDirection.values) {
      changed.clear();
      beside = 0;
      await tester.pumpWidget(bar(direction));
      await tester.settleMotion();
      final box = tester.getRect(find.byType(RawGlassSelector));
      expect(box.width, 390);
      final drawn = details.body.value.rect;
      expect(drawn, isNotNull, reason: '$direction');
      expect(drawn!.width, lessThan(300), reason: '$direction');
      expect(drawn.center.dx, closeTo(195, 0.01), reason: '$direction');
      for (final x in [4.0, 386.0]) {
        await tester.tapAt(box.topLeft + Offset(x, box.height / 2));
        await tester.settleMotion();
      }
      expect(changed, isEmpty, reason: '$direction');
      expect(beside, 2, reason: '$direction');
    }
  });

  test('a collapse given with a segmented layout asserts', () {
    expect(() => _selector(collapse: _NoCollapse()), throwsAssertionError);
    expect(
      () => _selector(
        layout: const TabBarSelectorLayout(),
        collapse: _NoCollapse(),
      ),
      returnsNormally,
    );
  });

  testWidgets("an app's lens hands the details' lens content to its surface; "
      'on liquid glass a lifted lens paints the selected copies through it', (
    tester,
  ) async {
    late GlassSelectorDetails details;
    final shown = _RecordingContent();
    await tester.pumpWidget(
      _app(
        _selector(
          selectedIndex: 1,
          builder: (context, d) {
            details = d;
            return d.items(
              lens: GlassSurface.live(
                role: GlassRole.lens,
                frame: d.lens,
                lensContent: d.lensContent,
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
        renderer: const LiquidGlassRenderer(),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('item 1')).first),
    );
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(1, 0));
      await tester.pump(glassPumpStep);
    }
    expect(details.lens.value.lift, greaterThan(GlassFrame.restingLift));
    final content = details.lensContent!.value;
    expect(content, isNotNull);
    details.lensContent!.value = shown;
    tester.renderObject(find.byType(RawGlassSelector)).markNeedsPaint();
    await tester.pump(glassPumpStep);
    expect(shown.painted, greaterThan(0));
    details.lensContent!.value = content;
    await gesture.up();
    await tester.settleMotion();
  });

  testWidgets('a segmented selector with nothing selected shows no lens, '
      "whatever its builder passes; a tab bar's keeps it", (tester) async {
    Widget lensed(SelectorLayout layout, int? selected) => _app(
      _selector(
        layout: layout,
        selectedIndex: selected,
        builder: (context, details) =>
            details.items(lens: const SizedBox.expand(key: Key('lens'))),
      ),
    );
    await tester.pumpWidget(lensed(const SegmentedSelectorLayout(), null));
    expect(find.byKey(const Key('lens')), findsNothing);
    await tester.pumpWidget(lensed(const SegmentedSelectorLayout(), 0));
    expect(find.byKey(const Key('lens')), findsOneWidget);
    await tester.pumpWidget(lensed(const TabBarSelectorLayout(), null));
    expect(find.byKey(const Key('lens')), findsOneWidget);
  });

  testWidgets("an app's builder of GlassSelectorBody and GlassSelectorLens "
      "in the stock colors draws the glass GlassSegmentedControl draws", (
    tester,
  ) async {
    const segments = [
      GlassSegment(value: 0, label: Text('One')),
      GlassSegment(value: 1, label: Text('Two')),
      GlassSegment(value: 2, label: Text('Three')),
    ];
    await tester.pumpWidget(
      _app(
        GlassSegmentedControl<int>(
          segments: segments,
          groupValue: 1,
          onChanged: (_) {},
        ),
      ),
    );
    final stock = _glass(tester);
    expect(stock, hasLength(2));
    expect(stock.first.$1, GlassRole.track);
    expect(
      stock.first.$2,
      const Glass.regular(tint: GlassColors.tertiarySystemFill),
    );

    await tester.pumpWidget(
      _app(
        GlassSegmentedControl<int>(
          segments: segments,
          groupValue: 1,
          onChanged: (_) {},
          style: GlassSegmentedStyle(
            builder: (context, details) => Stack(
              children: [
                Positioned.fill(
                  child: GlassSelectorBody(
                    details: details,
                    color: GlassColors.tertiarySystemFill,
                  ),
                ),
                details.items(
                  lens: GlassSelectorLens(
                    details: details,
                    color: GlassSegmentedControl.defaultThumbColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(_glass(tester), stock);
  });

  testWidgets("under a tooltip the selector's own node carries the message "
      "and no other node does", (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (context) => GlassTooltip(
                message: 'Sort order',
                child: GlassSegmentedControl<int>(
                  segments: const [
                    GlassSegment(value: 0, label: Text('Name')),
                    GlassSegment(value: 1, label: Text('Date')),
                  ],
                  groupValue: 0,
                  onChanged: (_) {},
                  semanticLabel: 'Sort',
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final named = find.semantics.byPredicate(
      (node) => node.tooltip == 'Sort order',
    );
    expect(named, findsOne);
    expect(
      named.evaluate().single.id,
      tester.getSemantics(find.byType(RawGlassSelector)).id,
    );
    semantics.dispose();
  });

  testWidgets('guard: a parent that builds an equal layout anew lays the row '
      'out again only when the layout changes', (tester) async {
    Widget app(List<double?> fixed, GlassSegmentedMetrics metrics) => _app(
      _selector(
        layout: SegmentedSelectorLayout(
          fixed: fixed,
          metrics: metrics,
        ),
      ),
    );
    final widths = [80.0, null, null];
    await tester.pumpWidget(app(widths, GlassSegmentedMetrics.ios));
    await tester.pumpWidget(
      app(List.of(widths), GlassSegmentedMetrics.ios.copyWith()),
      phase: EnginePhase.build,
    );
    expect(_row(tester).debugNeedsLayout, isFalse);
    await tester.pump();
    await tester.pumpWidget(
      app([90.0, null, null], GlassSegmentedMetrics.ios),
      phase: EnginePhase.build,
    );
    expect(_row(tester).debugNeedsLayout, isTrue);
    await tester.pump();
  });

  testWidgets('the item looks stay repaint boundaries while a tab bar swells '
      'under a finger, so the swell paints each look at most once', (
    tester,
  ) async {
    final painted = <String, int>{};
    await tester.pumpWidget(
      _app(
        RawGlassSelector(
          layout: const TabBarSelectorLayout(),
          itemCount: 3,
          selectedIndex: 0,
          onChanged: (_) {},
          itemBuilder: (context, item) {
            final look =
                '${item.index} ${item.states.contains(WidgetState.selected)}';
            return CustomPaint(
              key: ValueKey('item ${item.index}'),
              size: const Size(40, 20),
              painter: _Counting(
                () => painted.update(look, (n) => n + 1, ifAbsent: () => 1),
              ),
            );
          },
          builder: (context, details) => details.items(),
        ),
        width: 400,
      ),
    );
    await tester.settleMotion();
    expect(_boundaries(tester), 6);
    final item = find.byKey(const ValueKey('item 0')).first;
    final resting = _painted(tester, item).size;
    painted.clear();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('item 2')).first),
    );
    for (var frame = 0; frame < 10; frame++) {
      await tester.pumpMotionFrames(1);
      expect(_boundaries(tester), 6, reason: 'frame $frame');
    }
    expect(_painted(tester, item).size.width, greaterThan(resting.width));
    expect(painted, isNotEmpty);
    expect(painted.values, everyElement(1));
    await gesture.up();
    await tester.settleMotion();
    expect(_boundaries(tester), 6);
  });

  testWidgets('the item looks stay repaint boundaries under a lifted lens, '
      'whether or not it bends the copies through its content', (
    tester,
  ) async {
    for (final (renderer, bends) in [
      (const LiquidGlassRenderer(), true),
      (const FlatGlassRenderer(), false),
    ]) {
      late GlassSelectorDetails details;
      await tester.pumpWidget(
        _app(
          _selector(
            selectedIndex: 1,
            builder: (context, d) {
              details = d;
              return d.items(
                lens: GlassSurface.live(
                  role: GlassRole.lens,
                  frame: d.lens,
                  lensContent: d.lensContent,
                  child: const SizedBox.expand(),
                ),
              );
            },
          ),
          renderer: renderer,
        ),
      );
      expect(_boundaries(tester), 6);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('item 1')).first),
      );
      for (var i = 0; i < 30; i++) {
        await gesture.moveBy(const Offset(1, 0));
        await tester.pump(glassPumpStep);
        expect(_boundaries(tester), 6, reason: '$renderer, frame $i');
      }
      expect(details.lens.value.lift, greaterThan(GlassFrame.restingLift));
      expect(
        details.lensContent!.value,
        bends ? isNotNull : isNull,
        reason: '$renderer',
      );
      await gesture.up();
      await tester.settleMotion();
      expect(_boundaries(tester), 6, reason: '$renderer');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a selection made from code at rest paints each item look at '
      'most once as the lens slides', (tester) async {
    final painted = <String, int>{};
    Widget app(int selected) => _app(
      RawGlassSelector(
        itemCount: 3,
        selectedIndex: selected,
        onChanged: (_) {},
        itemBuilder: (context, item) {
          final look =
              '${item.index} ${item.states.contains(WidgetState.selected)}';
          return CustomPaint(
            key: ValueKey('item ${item.index}'),
            size: const Size(40, 20),
            painter: _Counting(
              () => painted.update(look, (n) => n + 1, ifAbsent: () => 1),
            ),
          );
        },
        builder: (context, details) => details.items(),
      ),
    );
    await tester.pumpWidget(app(0));
    await tester.settleMotion();
    painted.clear();
    await tester.pumpWidget(app(2));
    await tester.settleMotion();
    expect(painted, isNotEmpty);
    expect(painted.values, everyElement(1));
  });

  testWidgets('a segmented selector with nothing selected paints every item '
      'in its regular look only, from the first frame and after a selection '
      'is taken away', (tester) async {
    final painted = <String>{};
    Widget app(int? selected, {bool momentary = false}) => _app(
      RawGlassSelector(
        key: ValueKey(momentary),
        layout: SegmentedSelectorLayout(momentary: momentary),
        itemCount: 3,
        selectedIndex: selected,
        onChanged: (_) {},
        itemBuilder: (context, item) {
          final look =
              '${item.index} ${item.states.contains(WidgetState.selected)}';
          return CustomPaint(
            key: ValueKey('item ${item.index}'),
            size: const Size(40, 20),
            painter: _Counting(() => painted.add(look)),
          );
        },
        builder: (context, details) => details.items(),
      ),
    );
    await tester.pumpWidget(app(null));
    await tester.settleMotion();
    expect(painted, {'0 false', '1 false', '2 false'});

    await tester.pumpWidget(app(1));
    await tester.settleMotion();
    expect(painted, contains('1 true'));
    painted.clear();
    await tester.pumpWidget(app(null));
    await tester.settleMotion();
    void repaint(RenderObject node) {
      node.markNeedsPaint();
      node.visitChildren(repaint);
    }

    repaint(_row(tester));
    await tester.pump();
    expect(painted, isNotEmpty);
    expect(painted.where((look) => look.endsWith('true')), isEmpty);

    await tester.pumpWidget(app(null, momentary: true));
    await tester.settleMotion();
    painted.clear();
    await tester.tap(find.byKey(const ValueKey('item 2')).first);
    await tester.pump(glassPumpStep);
    await tester.pump(glassPumpStep);
    expect(painted, contains('2 true'), reason: 'a momentary flash');
  });

  testWidgets("a finger on the circle grows the selected glyph about its own "
      "center, which stays on the circle's, beside a title and under one, in "
      'both directions', (tester) async {
    for (final metrics in [
      GlassTabBarMetrics.wide,
      GlassTabBarMetrics.compact,
    ]) {
      for (final direction in TextDirection.values) {
        final glyph = SizedBox.square(
          key: const ValueKey('glyph'),
          dimension: metrics.glyphSize,
        );
        await tester.pumpWidget(
          _app(
            RawGlassSelector(
              layout: TabBarSelectorLayout(spans: true, metrics: metrics),
              collapse: _Collapsed(
                (size) => Rect.fromCenter(
                  center: Offset(
                    direction == TextDirection.ltr ? 30 : size.width - 30,
                    size.height / 2,
                  ),
                  width: 48,
                  height: 48,
                ),
                pressed: true,
              ),
              itemCount: 3,
              selectedIndex: 1,
              onChanged: (_) {},
              itemBuilder: (context, item) => item.index != 1
                  ? const SizedBox()
                  : metrics.titlesBeside
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        glyph,
                        SizedBox(width: metrics.besideGap),
                        const SizedBox(width: 50, height: 16),
                      ],
                    )
                  : Padding(
                      padding: EdgeInsets.only(
                        top: metrics.glyphCenter - metrics.glyphSize / 2,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: glyph,
                      ),
                    ),
              builder: (context, details) => details.items(),
            ),
            direction: direction,
            width: 600,
          ),
        );
        final box = tester.getRect(find.byType(RawGlassSelector));
        final copy = find.byKey(const ValueKey('glyph'), skipOffstage: false);
        expect(copy, findsNWidgets(2));
        final painted = _painted(tester, copy.at(1));
        final grown =
            metrics.glyphSize *
            (1 + TabBarMinimizeMotion.pressGrowth * 2 / metrics.minimizedSize);
        expect(painted.width, moreOrLessEquals(grown), reason: '$direction');
        expect(
          painted.center,
          offsetMoreOrLessEquals(
            Offset(
              direction == TextDirection.ltr ? box.left + 30 : box.right - 30,
              box.center.dy,
            ),
          ),
          reason: '${metrics.titlesBeside} $direction',
        );
        expect(
          tester.getRect(copy.at(1)),
          rectMoreOrLessEquals(painted),
          reason: 'hit and paint agree, $direction',
        );
      }
    }
  });

  testWidgets('on the wide bar, whose titles stand beside their glyphs, the '
      "selected glyph travels from where it stands onto the circle's center, "
      'in both directions', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        _app(
          RawGlassSelector(
            layout: const TabBarSelectorLayout(
              spans: true,
              metrics: GlassTabBarMetrics.wide,
            ),
            collapse: _Collapsed(
              (size) => Rect.fromCenter(
                center: Offset(
                  direction == TextDirection.ltr ? 30 : size.width - 30,
                  size.height / 2,
                ),
                width: 48,
                height: 48,
              ),
            ),
            itemCount: 3,
            selectedIndex: 1,
            onChanged: (_) {},
            itemBuilder: (context, item) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  key: ValueKey('glyph ${item.index}'),
                  dimension: GlassTabBarMetrics.wide.glyphSize,
                ),
                SizedBox(width: GlassTabBarMetrics.wide.besideGap),
                const SizedBox(width: 50, height: 16),
              ],
            ),
            builder: (context, details) => details.items(),
          ),
          direction: direction,
          width: 600,
        ),
      );
      final box = tester.getRect(find.byType(RawGlassSelector));
      final copy = find.byKey(const ValueKey('glyph 1'), skipOffstage: false);
      expect(copy, findsNWidgets(2));
      expect(
        tester.getCenter(copy.at(1)),
        offsetMoreOrLessEquals(
          Offset(
            direction == TextDirection.ltr ? box.left + 30 : box.right - 30,
            box.center.dy,
          ),
        ),
        reason: '$direction',
      );
    }
  });

  testWidgets('a pressed bar swells, and its glass rests at the size it was '
      'laid out at', (tester) async {
    late GlassSelectorDetails bar;
    const glass = Key('glass');
    await tester.pumpWidget(
      _app(
        _selector(
          layout: const TabBarSelectorLayout(),
          builder: (context, details) {
            bar = details;
            return KeyedSubtree(key: glass, child: details.items());
          },
        ),
      ),
    );
    expect(bar.body.value.restingSize, isNull);

    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('item 0'))),
    );
    await tester.pumpMotionFrames(30);
    final laidOut = tester.getSize(find.byKey(glass));
    final drawn = tester.getRect(find.byKey(glass)).size;
    expect(drawn.height, greaterThan(laidOut.height + 1));
    final resting = bar.body.value.restingSize!;
    expect(
      resting.height * drawn.height / laidOut.height,
      moreOrLessEquals(laidOut.height, epsilon: 1e-3),
    );
    expect(
      resting.width * drawn.width / laidOut.width,
      moreOrLessEquals(laidOut.width, epsilon: 1e-3),
    );
    await finger.up();
    await tester.pumpAndSettle();
  });
}
