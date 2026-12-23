import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/frames.dart';

/// Each motion widget that lays out a child, with text in it that shows
/// [label]: a test changes the label once, which runs the widget's motion.
/// Made afresh for each test, so no value outlives it.
Map<String, Widget Function(String label, Axis axis)> _subjects() {
  final opacity = ValueNotifier<double>(1);
  final visible = ValueNotifier(true);
  final style = ValueNotifier(const TextStyle(fontSize: 17));
  final source = MotionSource();
  final symbol = SymbolEffectMotion();
  Widget flex(Axis axis, List<Widget> children) => Flex(
    direction: axis,
    mainAxisSize: MainAxisSize.min,
    children: children,
  );
  return {
    'MotionLayout': (label, axis) => MotionLayout(
      layoutBuilder: (context, children) => flex(axis, children),
      children: [
        Text(label, key: const ValueKey(#label)),
        if (label.length > 3) const Text('Added', key: ValueKey(#added)),
      ],
    ),
    'Matched': (label, axis) => Matched(id: #edge, child: Text(label)),
    'SliverMotionList': (label, axis) => CustomScrollView(
      scrollDirection: axis,
      shrinkWrap: true,
      slivers: [
        SliverMotionList(
          ids: [for (var i = 0; i < label.length % 5 + 2; i++) i],
          itemBuilder: (context, id) => Text(id == 0 ? label : '$id'),
        ),
      ],
    ),
    'MotionContentTransition': (label, axis) =>
        MotionContentTransition(child: Text(label, key: ValueKey(label))),
    'MotionTransition': (label, axis) =>
        MotionTransition(opacity: opacity, child: Text(label)),
    'MotionMeasure': (label, axis) =>
        MotionMeasure(onSize: (t, size) {}, child: Text(label)),
    'MotionText': (label, axis) => MotionText(label, style: style),
    'MotionNumericText': (label, axis) =>
        MotionNumericText('${label.length * 37}'),
    'MotionSymbol': (label, axis) =>
        MotionSymbol(motion: symbol, child: Text(label)),
    'MotionVisibility': (label, axis) =>
        MotionVisibility(visible: visible, child: Text(label)),
    'MotionSourceBox': (label, axis) =>
        MotionSourceBox(source: source, child: Text(label)),
    'InputRegion': (label, axis) => InputRegion(
      interactions: const [],
      child: Text(label),
    ),
  };
}

/// [subject] unbounded along [axis] and held to the window along the
/// other, at three times the text size in bold. The window is wide enough
/// for what it lays out, so an overflow is the subject's own.
Widget _app(Widget subject, Axis axis) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: const TextScaler.linear(3), boldText: true),
    child: Center(
      child: UnconstrainedBox(
        constrainedAxis: flipAxis(axis),
        child: subject,
      ),
    ),
  ),
);

void main() {
  for (final name in _subjects().keys) {
    for (final axis in Axis.values) {
      testWidgets('$name lays out unbounded along ${axis.name} at three '
          'times the text size in bold, and through a change', (tester) async {
        tester.view
          ..physicalSize = const Size(3000, 3000)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final subject = _subjects()[name]!;
        await tester.pumpWidget(_app(subject('One', axis), axis));
        await pumpFrames(tester, 2);
        await tester.pumpWidget(
          _app(subject('Two hundred and twelve', axis), axis),
        );
        await untilRest(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
