import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: Center(child: SizedBox(width: 300, child: child)),
    ),
  ),
);

class const _Shade({
  required final int value,
  required super.child,
}) extends InheritedWidget {
  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Shade>()!.value;

  @override
  bool updateShouldNotify(_Shade oldWidget) => value != oldWidget.value;
}

class _Look() {
  int runs = 0;
  final drawn = <int>[];

  Widget draw(BuildContext context) {
    runs++;
    final shade = _Shade.of(context);
    drawn.add(shade);
    return SizedBox.expand(key: ValueKey('shade $shade'));
  }

  Widget slider(BuildContext context, GlassSliderDetails details) =>
      draw(context);

  Widget switcher(BuildContext context, GlassSwitchDetails details) =>
      draw(context);

  Widget selector(BuildContext context, GlassSelectorDetails details) =>
      Stack(children: [details.items(), draw(context)]);
}

Widget _shaded(ValueNotifier<int> shade, Widget control) => _app(
  ValueListenableBuilder(
    valueListenable: shade,
    builder: (context, value, child) => _Shade(value: value, child: child!),
    child: control,
  ),
);

Widget _item(BuildContext context, GlassSelectorItemDetails item) =>
    const SizedBox(width: 40, height: 20);

Future<void> _redrawsAfterShadeChange(
  WidgetTester tester,
  Widget Function(_Look look) control,
) async {
  final look = _Look();
  final shade = ValueNotifier(1);
  addTearDown(shade.dispose);
  await tester.pumpWidget(_shaded(shade, control(look)));
  expect(find.byKey(const ValueKey('shade 1')), findsOne);
  shade.value = 2;
  await tester.pump();
  expect(find.byKey(const ValueKey('shade 1')), findsNothing);
  expect(find.byKey(const ValueKey('shade 2')), findsOne);
  expect(look.drawn.last, 2);
}

Offset _thumbStart(WidgetTester tester) =>
    tester.getTopLeft(find.byType(RawGlassSlider)) +
    Offset(37 / 2, GlassSliderMetrics.ios.height / 2);

Future<void> _ownsTooltip(
  WidgetTester tester, {
  required Widget control,
  required Finder core,
}) async {
  final semantics = tester.ensureSemantics();
  await tester.pumpWidget(
    _app(
      Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (context) =>
                GlassTooltip(message: 'Turns it on', child: control),
          ),
        ],
      ),
    ),
  );
  final named = find.semantics.byPredicate(
    (node) => node.tooltip == 'Turns it on',
  );
  expect(named, findsOne);
  expect(named.evaluate().single.label, 'Control');
  expect(core, findsOne);
  semantics.dispose();
}

void main() {
  testWidgets('a slider builder that reads an inherited value draws the new '
      'value after it changes, while the states and inputs stay', (
    tester,
  ) async {
    final states = <Set<WidgetState>>[];
    await _redrawsAfterShadeChange(
      tester,
      (look) => RawGlassSlider(
        value: 0.5,
        onChanged: (_) {},
        builder: (context, details) {
          states.add(details.states);
          return look.slider(context, details);
        },
      ),
    );
    expect(states.toSet().length, 1);
  });

  testWidgets("under a tooltip the switch's own node carries the message and "
      "the tooltip's node none", (tester) async {
    await _ownsTooltip(
      tester,
      control: GlassSwitch(
        value: true,
        onChanged: (_) {},
        semanticLabel: 'Control',
      ),
      core: find.byType(RawGlassSwitch),
    );
  });

  testWidgets("under a tooltip the slider's own node carries the message and "
      "the tooltip's node none", (tester) async {
    await _ownsTooltip(
      tester,
      control: GlassSlider(
        value: 0.5,
        onChanged: (_) {},
        semanticLabel: 'Control',
      ),
      core: find.byType(RawGlassSlider),
    );
  });

  testWidgets("guard: during a 20-move drag the slider's builder runs 0 times "
      'after the first frame', (tester) async {
    final look = _Look();
    final values = <double>[];
    var value = 0.0;
    final shade = ValueNotifier(1);
    addTearDown(shade.dispose);
    await tester.pumpWidget(
      _shaded(
        shade,
        StatefulBuilder(
          builder: (context, set) => RawGlassSlider(
            value: value,
            onChanged: (next) => set(() => values.add(value = next)),
            builder: look.slider,
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(_thumbStart(tester));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump(glassPumpStep);
    final runs = look.runs;
    final moved = values.length;
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(4, 0));
      await tester.pump(glassPumpStep);
    }
    expect(values.length - moved, greaterThanOrEqualTo(15));
    expect(look.runs, runs);
    await gesture.up();
  });

  testWidgets('guard: the switch and selector builders rerun on an inherited '
      'change', (tester) async {
    await _redrawsAfterShadeChange(
      tester,
      (look) => RawGlassSwitch(
        value: false,
        onChanged: (_) {},
        builder: look.switcher,
      ),
    );
    await _redrawsAfterShadeChange(
      tester,
      (look) => RawGlassSelector(
        itemCount: 3,
        selectedIndex: 0,
        onChanged: (_) {},
        itemBuilder: _item,
        builder: look.selector,
      ),
    );
  });
}
