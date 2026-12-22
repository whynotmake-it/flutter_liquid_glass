// An island's glass is pressed through one door, its controller's press,
// which any region may feed: the body it draws follows one pointer at a
// time, whichever region the pointer came through, and the controller
// reads where that body stands.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenarios/scenario_support.dart';

const _item = Size(44, 48);
const _origin = Offset(20, 30);

Widget _app(Widget child) => scenarioApp(
  Padding(
    padding: EdgeInsets.only(left: _origin.dx, top: _origin.dy),
    child: child,
  ),
);

/// Two islands of one union, 'a' and 'b', side by side, each showing
/// content keyed 'content-<id>'; [controller] drives 'a' and [partner] 'b'.
Widget _union({
  bool interactive = true,
  GlassIslandController? controller,
  GlassIslandController? partner,
}) => GlassContainer(
  spacing: 12,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final id in ['a', 'b'])
        GlassIsland(
          key: ValueKey(id),
          union: 'u',
          interactive: interactive,
          controller: id == 'a' ? controller : partner,
          child: SizedBox.fromSize(key: ValueKey('content-$id'), size: _item),
        ),
    ],
  ),
);

/// The union's body as it draws now, in the container's coordinates.
GlassFrame _unionBody(WidgetTester tester) => tester
    .widget<GlassSurface>(
      find.descendant(
        of: find.byType(GlassContainer),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is GlassSurface &&
              widget.frame is! MotionSelection<GlassFrame> &&
              widget.frame!.value.opacity > 0,
        ),
      ),
    )
    .frame!
    .value;

/// The island's own body as it draws now.
GlassFrame _islandBody(WidgetTester tester) => tester
    .widget<GlassSurface>(
      find.descendant(
        of: find.byType(GlassIsland),
        matching: find.byType(GlassSurface),
      ),
    )
    .frame!
    .value;

bool _lifted(GlassFrame frame) => frame.scaleX > 1 || frame.scaleY > 1;

void main() {
  testWidgets("two fingers on two members of a union: the union's body "
      'follows the first, a second lifting leaves it lifted and the first '
      'lifting releases it', (tester) async {
    await tester.pumpWidget(_app(_union()));
    await tester.pump();
    expect(_lifted(_unionBody(tester)), isFalse);

    final first = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('a'))),
      pointer: 1,
    );
    await tester.pumpMotionFrames(20);
    expect(_lifted(_unionBody(tester)), isTrue);
    final held = _unionBody(tester);

    final second = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('b'))),
      pointer: 2,
    );
    await second.moveBy(const Offset(30, 20));
    await tester.pumpMotionFrames(20);
    expect(
      _unionBody(tester).glow!.center,
      within(distance: 0.5, from: held.glow!.center),
      reason: 'the second finger is not heard',
    );

    await second.up();
    await tester.pumpMotionFrames(20);
    expect(_lifted(_unionBody(tester)), isTrue, reason: 'the second lifted');

    await first.up();
    await tester.pumpAndSettle(glassPumpStep);
    expect(_lifted(_unionBody(tester)), isFalse);
  });

  testWidgets("a region outside an island feeds its controller's press: it "
      "lifts the island's own body, or a member's union body", (tester) async {
    for (final member in [false, true]) {
      MotionClock.debugReset();
      final controller = GlassIslandController();
      final island = member
          ? _union(interactive: false, controller: controller)
          : GlassContainer(
              child: GlassIsland(
                controller: controller,
                child: SizedBox.fromSize(size: _item),
              ),
            );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _app(
          Stack(
            children: [
              island,
              Positioned.fill(
                child: InputRegion(
                  interactions: [FollowInteraction(controller.press)],
                  child: const SizedBox.expand(key: ValueKey('pad')),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      GlassFrame body() => member ? _unionBody(tester) : _islandBody(tester);
      expect(_lifted(body()), isFalse, reason: 'member: $member');

      final finger = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('pad'))),
      );
      await tester.pumpMotionFrames(20);
      expect(_lifted(body()), isTrue, reason: 'member: $member');
      await finger.up();
      await tester.pumpAndSettle(glassPumpStep);
      expect(_lifted(body()), isFalse, reason: 'member: $member');
    }
  });

  testWidgets('the controller reads where the body stands: a lone '
      "island's own, as pressed, and a member's union body", (tester) async {
    final controller = GlassIslandController();
    expect(controller.bodyRect(), isNull);
    await tester.pumpWidget(
      _app(
        GlassContainer(
          child: GlassIsland(
            interactive: true,
            controller: controller,
            child: SizedBox.fromSize(size: _item),
          ),
        ),
      ),
    );
    await tester.pump();
    final box = tester.getRect(find.byType(GlassIsland));
    expect(controller.bodyRect(), box);

    final finger = await tester.startGesture(box.center);
    await tester.pumpMotionFrames(20);
    final pressed = controller.bodyRect()!;
    expect(pressed.width, greaterThan(box.width));
    await finger.up();
    await tester.pumpAndSettle(glassPumpStep);

    final memberController = GlassIslandController();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(_union(controller: memberController)));
    await tester.pump();
    final container = tester.getTopLeft(find.byType(GlassContainer));
    expect(
      memberController.bodyRect(),
      _unionBody(tester).rect!.shift(container),
    );
    expect(
      memberController.bodyRect()!.width,
      greaterThan(2 * _item.width - 1),
    );
  });

  testWidgets("the controller's frame is the glass the island draws, frame by "
      'frame: content over the island follows it, and none shows without an '
      'island', (tester) async {
    final controller = GlassIslandController();
    final heard = <GlassFrame>[];
    void hear() => heard.add(controller.frame.value);
    controller.frame.addListener(hear);
    addTearDown(() => controller.frame.removeListener(hear));
    final foot = MotionSelection(
      () => controller.frame.value.rect?.bottom ?? 0,
    );
    var feet = 0;
    void hearFoot() => feet++;
    foot.addListener(hearFoot);
    addTearDown(() => foot.removeListener(hearFoot));
    expect(controller.frame.value.opacity, 0);

    Widget app({required double height, bool island = true}) => _app(
      GlassContainer(
        child: SizedBox(
          width: 200,
          height: height,
          child: island
              ? GlassIsland(
                  id: 'field',
                  controller: controller,
                  child: const SizedBox.expand(),
                )
              : null,
        ),
      ),
    );
    await tester.pumpWidget(app(height: 40));
    await tester.pump();
    expect(controller.frame.value.opacity, 1);

    await tester.pumpWidget(app(height: 120));
    heard.clear();
    final heights = <double>[];
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      expect(controller.frame.value, _islandBody(tester), reason: 'frame $i');
      heights.add(controller.bodyRect()!.height);
    }
    expect(heights.first, lessThan(120));
    expect(heights.last, greaterThan(heights.first));
    expect(heard, isNotEmpty);
    expect(feet, greaterThan(6), reason: 'a value derived from it follows');

    await tester.pumpWidget(app(height: 120, island: false));
    expect(controller.frame.value.opacity, 0);
    await tester.pump();
    expect(heard.last.opacity, 0);
    await tester.pumpAndSettle(glassPumpStep);
  });

  testWidgets("a press on a union lifts each member's controller: its map "
      "carries the member's box as the member's content rides the pressed "
      'body, null at rest and for an island in no union; the listeners move '
      'with the controller to the island it drives next', (tester) async {
    final a = GlassIslandController();
    final b = GlassIslandController();
    var heard = 0;
    void hear() => heard++;
    a.lift.addListener(hear);
    addTearDown(() => a.lift.removeListener(hear));
    await tester.pumpWidget(_app(_union(controller: a, partner: b)));
    await tester.pump();
    expect(a.lift.value, isNull);
    expect(b.lift.value, isNull);

    // Where [controller]'s lift carries [id]'s box, on the screen.
    Rect lifted(GlassIslandController controller, String id) {
      final box = tester.getRect(find.byKey(ValueKey(id)));
      return MatrixUtils.transformRect(
        controller.lift.value!,
        Offset.zero & box.size,
      ).shift(box.topLeft);
    }

    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('b'))),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(glassPumpStep);
      for (final (controller, id) in [(a, 'a'), (b, 'b')]) {
        expect(
          lifted(controller, id),
          rectMoreOrLessEquals(
            tester.getRect(find.byKey(ValueKey('content-$id'))),
            epsilon: 1e-6,
          ),
          reason: '$id, frame $i',
        );
      }
    }
    expect(heard, greaterThan(0));
    final content = tester.getRect(find.byKey(const ValueKey('content-a')));
    expect(content.width, greaterThan(_item.width), reason: 'lifted');
    await finger.up();
    await tester.pumpAndSettle(glassPumpStep);
    expect(a.lift.value, isNull);
    expect(b.lift.value, isNull);

    await tester.pumpWidget(_app(_union(partner: a)));
    heard = 0;
    final second = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('a'))),
    );
    await tester.pumpMotionFrames(6);
    expect(heard, greaterThan(0), reason: 'the listener moved to b');
    expect(
      lifted(a, 'b'),
      rectMoreOrLessEquals(
        tester.getRect(find.byKey(const ValueKey('content-b'))),
        epsilon: 1e-6,
      ),
    );
    await second.up();
    await tester.pumpAndSettle(glassPumpStep);

    final lone = GlassIslandController();
    await tester.pumpWidget(
      _app(
        GlassContainer(
          child: GlassIsland(
            interactive: true,
            controller: lone,
            child: SizedBox.fromSize(size: _item),
          ),
        ),
      ),
    );
    final third = await tester.startGesture(
      tester.getCenter(find.byType(GlassIsland)),
    );
    await tester.pumpMotionFrames(6);
    expect(lone.bodyRect()!.width, greaterThan(_item.width));
    expect(lone.lift.value, isNull, reason: 'its content rides its own body');
    await third.up();
    await tester.pumpAndSettle(glassPumpStep);
  });

  testWidgets('a press fed from a region beside the island measures its '
      "stretch from the island's edge: a drag along the region away from "
      'the island neither narrows its body nor moves it away from the '
      'finger', (tester) async {
    final controller = GlassIslandController();
    await tester.pumpWidget(
      _app(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassContainer(
              child: GlassIsland(
                controller: controller,
                child: SizedBox.fromSize(size: _item),
              ),
            ),
            const SizedBox(width: 40),
            InputRegion(
              interactions: [FollowInteraction(controller.press)],
              child: const SizedBox(
                key: ValueKey('pad'),
                width: 160,
                height: 48,
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('pad'))),
    );
    await tester.pumpMotionFrames(30);
    final held = controller.bodyRect()!;
    await finger.moveBy(const Offset(10, 0));
    await tester.pumpMotionFrames(30);
    final moved = controller.bodyRect()!;
    expect(moved.width, greaterThanOrEqualTo(held.width - 0.01));
    expect(moved.center.dx, greaterThanOrEqualTo(held.center.dx - 0.01));
    await finger.up();
    await tester.pumpAndSettle(glassPumpStep);
  });
}
