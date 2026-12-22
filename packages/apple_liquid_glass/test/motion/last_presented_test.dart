import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class const _Spot({super.child}) extends SingleChildRenderObjectWidget {
  @override
  _RenderSpot createRenderObject(BuildContext context) => _RenderSpot();
}

class _RenderSpot() extends RenderProxyBox with RenderLastPresented {
  Rect? leftAt;
  Rect? cameFrom;
  int paints = 0;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (hasSize) cameFrom = lastPresented();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    paints++;
    super.paint(context, offset);
  }

  @override
  void detach() {
    leftAt = lastPresented();
    super.detach();
  }
}

class _Header() extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 60;

  @override
  double get maxExtent => 60;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) =>
      _Spot(child: _box(const Size.fromHeight(60)));

  @override
  bool shouldRebuild(_Header oldDelegate) => false;
}

_RenderSpot _spot(WidgetTester tester) =>
    tester.renderObject<_RenderSpot>(find.byType(_Spot, skipOffstage: false));

Widget _box(Size size) => SizedBox.fromSize(
  size: size,
  child: const ColoredBox(color: Color(0xFF2060FF)),
);

Widget _ltr(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

Widget _list(ScrollController controller, {required bool rowBoundaries}) =>
    _ltr(
      ListView(
        controller: controller,
        addRepaintBoundaries: rowBoundaries,
        children: [
          for (var i = 0; i < 30; i++)
            if (i == 6)
              _Spot(child: _box(const Size.fromHeight(50)))
            else
              const SizedBox(height: 50),
        ],
      ),
    );

Widget _placed(Offset at, Size size, {bool offstage = false}) => _ltr(
  Stack(
    children: [
      Positioned(
        left: at.dx,
        top: at.dy,
        child: Offstage(
          offstage: offstage,
          child: Transform.scale(
            scale: 2,
            alignment: Alignment.topLeft,
            child: _Spot(child: _box(size)),
          ),
        ),
      ),
    ],
  ),
);

void main() {
  testWidgets('a box laid out but not painted answers null, and once it '
      'paints, where it painted in global coordinates', (tester) async {
    await tester.pumpWidget(
      _placed(const Offset(30, 40), const Size(50, 20), offstage: true),
    );
    expect(_spot(tester).hasSize, isTrue);
    expect(_spot(tester).lastPresented(), isNull);

    await tester.pumpWidget(_placed(const Offset(30, 40), const Size(50, 20)));
    expect(
      _spot(tester).lastPresented(),
      const Rect.fromLTWH(30, 40, 100, 40),
    );
    expect(
      _spot(tester).lastPresented(),
      tester.getRect(find.byType(_Spot)),
    );
  });

  testWidgets('a box whose boundary the build moves under parents not laid '
      'out yet answers where it stood in the last frame', (tester) async {
    final boundary = GlobalKey();
    Widget at(Offset place, {required bool deeper}) {
      final child = RepaintBoundary(
        key: boundary,
        child: _Spot(child: _box(const Size(50, 20))),
      );
      return _ltr(
        Stack(
          children: [
            Positioned(
              left: place.dx,
              top: place.dy,
              child: deeper
                  ? Padding(
                      padding: const EdgeInsets.all(8),
                      child: Center(child: child),
                    )
                  : child,
            ),
          ],
        ),
      );
    }

    await tester.pumpWidget(at(const Offset(30, 40), deeper: false));
    final spot = _spot(tester)..cameFrom = null;
    await tester.pumpWidget(at(const Offset(200, 300), deeper: true));
    expect(_spot(tester), same(spot));
    expect(spot.cameFrom, const Rect.fromLTWH(30, 40, 50, 20));
    expect(spot.lastPresented(), tester.getRect(find.byType(_Spot)));
  });

  testWidgets('a box moved and resized by layout answers where and how '
      'large it last painted until it paints again', (tester) async {
    await tester.pumpWidget(_placed(const Offset(30, 40), const Size(50, 20)));
    await tester.pumpWidget(
      _placed(const Offset(100, 200), const Size(80, 60)),
      phase: EnginePhase.layout,
    );
    expect(
      tester.getRect(find.byType(_Spot)),
      const Rect.fromLTWH(100, 200, 160, 120),
    );
    expect(
      _spot(tester).lastPresented(),
      const Rect.fromLTWH(30, 40, 100, 40),
    );

    await tester.pumpWidget(
      _placed(const Offset(100, 200), const Size(80, 60)),
    );
    expect(
      _spot(tester).lastPresented(),
      const Rect.fromLTWH(100, 200, 160, 120),
    );
  });

  testWidgets('a box whose repaint boundary is a scroll view follows its '
      'scroll before it paints again', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller, rowBoundaries: false));
    expect(_spot(tester).lastPresented(), const Rect.fromLTWH(0, 300, 800, 50));

    controller.jumpTo(120);
    expect(_spot(tester).lastPresented(), const Rect.fromLTWH(0, 180, 800, 50));

    await tester.pump();
    expect(
      _spot(tester).lastPresented(),
      tester.getRect(find.byType(_Spot)),
    );
  });

  testWidgets('a box in a row that is its own repaint boundary follows the '
      "row's move without painting again", (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_list(controller, rowBoundaries: true));
    final spot = _spot(tester);
    final paints = spot.paints;

    controller.jumpTo(120);
    await tester.pump();
    expect(spot.paints, paints);
    expect(spot.lastPresented(), const Rect.fromLTWH(0, 180, 800, 50));
    expect(spot.lastPresented(), tester.getRect(find.byType(_Spot)));
  });

  testWidgets('a box its scroll view pins stays where it painted when the '
      'view scrolls', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _ltr(
        CustomScrollView(
          controller: controller,
          slivers: [
            SliverPersistentHeader(pinned: true, delegate: _Header()),
            const SliverToBoxAdapter(child: SizedBox(height: 3000)),
          ],
        ),
      ),
    );
    controller.jumpTo(50);
    await tester.pump();
    expect(_spot(tester).lastPresented(), const Rect.fromLTWH(0, 0, 800, 60));

    controller.jumpTo(100);
    expect(_spot(tester).lastPresented(), const Rect.fromLTWH(0, 0, 800, 60));
  });

  testWidgets('a box that left the tree with its repaint boundary answers '
      "from the boundary's layer", (tester) async {
    Widget tree({required bool shown}) => _ltr(
      Stack(
        children: [
          if (shown)
            Positioned(
              left: 30,
              top: 40,
              child: RepaintBoundary(
                child: Padding(
                  padding: const EdgeInsets.only(left: 5, top: 7),
                  child: _Spot(child: _box(const Size(50, 20))),
                ),
              ),
            ),
        ],
      ),
    );
    await tester.pumpWidget(tree(shown: true));
    final spot = _spot(tester);
    expect(spot.lastPresented(), const Rect.fromLTWH(35, 47, 50, 20));

    await tester.pumpWidget(tree(shown: false));
    expect(spot.attached, isFalse);
    expect(spot.leftAt, const Rect.fromLTWH(35, 47, 50, 20));
  });
}
