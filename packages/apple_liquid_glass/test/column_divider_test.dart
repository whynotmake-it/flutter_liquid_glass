import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget divider, {List<GlassStyle<Object>> styles = const []}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, child) => GlassTestScope(
        child: GlassTheme(
          data: GlassThemeData(styles: styles),
          child: Center(
            child: SizedBox(
              width: GlassColumnDivider.width,
              height: 400,
              child: divider,
            ),
          ),
        ),
      ),
    );

GlassColumnDivider _divider({
  GlassColumnDividerStyle? style,
  WidgetStatesController? statesController,
  FocusNode? focusNode,
}) => GlassColumnDivider(
  range: AdjustRange.open,
  value: '50%',
  increasedValue: '55%',
  decreasedValue: '45%',
  onDragStart: () {},
  onDragUpdate: (_) {},
  onDragEnd: () {},
  onStep: (_) {},
  onReset: () {},
  style: style,
  statesController: statesController,
  focusNode: focusNode,
);

Future<void> _hover(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  addTearDown(mouse.removePointer);
  await mouse.addPointer(location: Offset.zero);
  await mouse.moveTo(tester.getCenter(find.byType(GlassColumnDivider)));
  await tester.settleMotion();
}

bool _near(Color a, Color b) =>
    (a.r - b.r).abs() < 0.01 &&
    (a.g - b.g).abs() < 0.01 &&
    (a.b - b.b).abs() < 0.01 &&
    (a.a - b.a).abs() < 0.01;

// The sizes of the paths the divider fills in [color].
List<Size> _grabbers(WidgetTester tester, Color color) {
  final found = <Size>[];
  expect(
    find.byType(GlassColumnDivider),
    paints..everything((method, arguments) {
      if (method != #drawPath) return true;
      final paint = arguments[1] as Paint;
      if (paint.style == PaintingStyle.fill && _near(paint.color, color)) {
        found.add((arguments[0] as Path).getBounds().size);
      }
      return true;
    }),
  );
  return found;
}

void main() {
  test('the step laws: an arrow key moves a twentieth of the view in whole '
      'points, at least one, a large step five of those, and an end the rest '
      'of the way', () {
    expect(GlassColumnDivider.keyStepOf(867), 43);
    expect(GlassColumnDivider.keyStepOf(5), 1);
    double step(ValueCommand command) => GlassColumnDivider.stepOf(
      command,
      width: 867,
      from: 300,
      min: 280,
      max: 400,
    );
    expect(step(ValueCommand.increase), 43);
    expect(step(ValueCommand.decrease), -43);
    expect(step(ValueCommand.increaseLarge), 215);
    expect(step(ValueCommand.decreaseLarge), -215);
    expect(step(ValueCommand.toMaximum), 100);
    expect(step(ValueCommand.toMinimum), -20);
  });

  testWidgets('a given states controller reads hovered over the divider and '
      'outlives it', (tester) async {
    final states = WidgetStatesController();
    addTearDown(states.dispose);
    await tester.pumpWidget(_app(_divider(statesController: states)));
    expect(states.value, isNot(contains(WidgetState.hovered)));
    await _hover(tester);
    expect(states.value, contains(WidgetState.hovered));

    await tester.pumpWidget(_app(const SizedBox()));
    var heard = 0;
    void listener() => heard++;
    states.addListener(listener);
    states.update(WidgetState.selected, true);
    expect(heard, 1);
    states.removeListener(listener);
  });

  testWidgets('a given focus node takes the divider focus, and outlives it', (
    tester,
  ) async {
    final node = FocusNode(debugLabel: 'divider');
    addTearDown(node.dispose);
    await tester.pumpWidget(_app(_divider(focusNode: node)));
    final grabber = find.descendant(
      of: find.byType(GlassColumnDivider),
      matching: find.byType(SizedBox),
    );
    Focus.of(tester.element(grabber)).requestFocus();
    await tester.pump();
    expect(node.hasPrimaryFocus, isTrue);
    expect(
      find.descendant(
        of: find.byType(GlassColumnDivider),
        matching: find.byWidgetPredicate(
          (widget) => widget is Focus && widget.focusNode == node,
        ),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(_app(const SizedBox()));
    expect(() => node.addListener(() {}), returnsNormally);
  });

  testWidgets('a mouse over the divider shows the grabber 5 by 36 in '
      'tertiaryLabel by default, and in the color and size of a style: the '
      "theme's, then the divider's own", (tester) async {
    await tester.pumpWidget(_app(_divider()));
    await _hover(tester);
    final label = GlassDynamicColor.resolve(
      GlassColors.tertiaryLabel,
      tester.element(find.byType(GlassColumnDivider)),
    );
    expect(_grabbers(tester, label), [const Size(5, 36)]);

    const green = Color(0xFF00AA00);
    const red = Color(0xFFDD0000);
    const themed = GlassColumnDividerStyle(
      grabberColor: WidgetStatePropertyAll(green),
      grabberSize: Size(8, 50),
    );
    await tester.pumpWidget(_app(_divider(), styles: const [themed]));
    await tester.settleMotion();
    expect(_grabbers(tester, green), [const Size(8, 50)]);

    await tester.pumpWidget(
      _app(
        _divider(
          style: const GlassColumnDividerStyle(
            grabberColor: WidgetStateMapper({WidgetState.hovered: red}),
          ),
        ),
        styles: const [themed],
      ),
    );
    await tester.settleMotion();
    expect(_grabbers(tester, red), [const Size(8, 50)]);
    expect(_grabbers(tester, green), isEmpty);
  });
}
