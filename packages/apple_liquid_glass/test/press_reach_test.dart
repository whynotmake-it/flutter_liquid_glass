import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _wide = 300.0;
const _narrow = 100.0;

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      child: Center(child: child),
    ),
  ),
);

Widget _plain(BuildContext context, GlassButtonDetails details) =>
    GlassSurface.live(frame: details.body, child: details.label);

Future<void> _pressShrinkRelease(
  WidgetTester tester,
  Finder found,
  ValueNotifier<double> width,
  double past,
) async {
  final wide = tester.getRect(found);
  final gesture = await tester.startGesture(wide.center);
  await tester.pump(glassPumpStep);
  width.value = _narrow;
  await tester.pump(glassPumpStep);
  final narrow = tester.getRect(found);
  expect(narrow.center.dx, moreOrLessEquals(wide.center.dx, epsilon: 0.5));
  expect(narrow.width, lessThan(wide.width - 2 * (80 - 60)));
  final release = Offset(narrow.right + past, narrow.center.dy);
  expect(
    wide.inflate(glassButtonReach.holdMargin).contains(release),
    isTrue,
    reason: 'the body as it was at the touch would hold every release',
  );
  await gesture.moveTo(release);
  await tester.pump(glassPumpStep);
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  for (final (past, counts) in [(60.0, true), (80.0, false)]) {
    group('a release $past points past a body that shrank under the finger '
        '${counts ? 'counts' : 'does not count'}', () {
      testWidgets('on a glass button', (tester) async {
        var presses = 0;
        final width = ValueNotifier(_wide);
        addTearDown(width.dispose);
        await tester.pumpWidget(
          _app(
            ValueListenableBuilder(
              valueListenable: width,
              builder: (context, w, _) => RawGlassButton(
                onPressed: () => presses++,
                builder: _plain,
                child: SizedBox(width: w, height: 44),
              ),
            ),
          ),
        );
        await _pressShrinkRelease(
          tester,
          find.byType(RawGlassButton),
          width,
          past,
        );
        expect(presses, counts ? 1 : 0);
      });

      testWidgets('on a segment', (tester) async {
        final values = <String>[];
        final width = ValueNotifier(_wide);
        addTearDown(width.dispose);
        await tester.pumpWidget(
          _app(
            ValueListenableBuilder(
              valueListenable: width,
              builder: (context, w, _) => SizedBox(
                width: w,
                child: GlassSegmentedControl<String>(
                  segments: const [
                    GlassSegment(value: 'a', label: Text('One')),
                    GlassSegment(value: 'b', label: Text('Two')),
                    GlassSegment(value: 'c', label: Text('Three')),
                  ],
                  groupValue: 'a',
                  onChanged: values.add,
                ),
              ),
            ),
          ),
        );
        await _pressShrinkRelease(
          tester,
          find.byType(GlassSegmentedControl<String>),
          width,
          past,
        );
        expect(values, counts ? ['c'] : isEmpty);
      });

      testWidgets('on the button of a menu', (tester) async {
        final width = ValueNotifier(_wide);
        addTearDown(width.dispose);
        await tester.pumpWidget(
          _app(
            WidgetsApp(
              color: const Color(0xFF000000),
              pageRouteBuilder: <T>(settings, builder) =>
                  GlassPageRoute<T>(builder: builder, settings: settings),
              home: Center(
                child: GlassMenuAnchor(
                  menuChildren: const [GlassMenuItem(title: 'Copy')],
                  builder: (context, controller, child) =>
                      ValueListenableBuilder(
                        valueListenable: width,
                        builder: (context, w, _) => RawGlassButton(
                          key: const Key('button'),
                          onPressed: controller.open,
                          builder: _plain,
                          child: SizedBox(width: w, height: 44),
                        ),
                      ),
                ),
              ),
            ),
          ),
        );
        await _pressShrinkRelease(
          tester,
          find.byKey(const Key('button')),
          width,
          past,
        );
        expect(find.text('Copy'), counts ? findsOneWidget : findsNothing);
      });
    });
  }
}
