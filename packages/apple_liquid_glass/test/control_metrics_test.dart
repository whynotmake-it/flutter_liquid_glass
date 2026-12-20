import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  GlassThemeData theme = const GlassThemeData(),
  double width = 300,
}) => MediaQuery(
  data: const MediaQueryData(),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: GlassTestScope(
      theme: theme,
      child: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

const _bigSwitch = GlassSwitchMetrics(
  trackSize: Size(126, 56),
  inset: 4,
  thumbSize: Size(74, 48),
  liftedThumbSize: Size(116, 76.66),
);

const _bigSlider = GlassSliderMetrics(
  height: 68,
  trackHeight: 12,
  thumblessTrackHeight: 14,
  pressedThumblessTrackHeight: 33.6,
  thumbSize: Size(74, 48),
  liftedThumbSize: Size(114.7, 74.4),
  tickSize: 6,
  tickOffset: 17,
);

class const _SwitchHost({final GlassSwitchStyle? style})
    extends StatefulWidget {
  @override
  State<_SwitchHost> createState() => _SwitchHostState();
}

class _SwitchHostState() extends State<_SwitchHost> {
  bool value = false;

  @override
  Widget build(BuildContext context) => GlassSwitch(
    value: value,
    style: widget.style,
    onChanged: (next) => setState(() => value = next),
  );
}

class const _SliderHost({final GlassSliderStyle? style, super.key})
    extends StatefulWidget {
  @override
  State<_SliderHost> createState() => _SliderHostState();
}

class _SliderHostState() extends State<_SliderHost> {
  double value = 0;

  @override
  Widget build(BuildContext context) => GlassSlider(
    value: value,
    ticks: 3,
    style: widget.style,
    onChanged: (next) => setState(() => value = next),
  );
}

void main() {
  test("a slider's thumb rests half a thumb in, then along its travel", () {
    const metrics = GlassSliderMetrics.ios;
    final half = metrics.thumbSize.width / 2;
    expect(metrics.travelIn(300), 300 - metrics.thumbSize.width);
    expect(metrics.travelIn(10), 0);
    expect(metrics.thumbCenterAt(300, 0), half);
    expect(metrics.thumbCenterAt(300, 1), 300 - half);
    expect(metrics.thumbCenterAt(300, 0.5), 150);
  });

  testWidgets("a switch takes the theme's metrics under its own style: its "
      'box, its thumb, and a drag that flips it at twice the distance', (
    tester,
  ) async {
    final haptics = MotionHapticRecorder();
    MotionSelection<GlassFrame>? thumb;
    await tester.pumpWidget(
      MotionHapticScope(
        player: haptics,
        child: _app(
          _SwitchHost(
            style: GlassSwitchStyle(
              builder: (context, details) {
                thumb = details.thumb;
                return GlassSwitchThumb(details: details);
              },
            ),
          ),
          theme: const GlassThemeData(
            styles: [GlassSwitchStyle(metrics: _bigSwitch)],
          ),
          width: 126,
        ),
      ),
    );
    final box = find.byType(RawGlassSwitch);
    expect(tester.getSize(box), const Size(126, 56));
    expect(thumb!.value.rect, const Rect.fromLTWH(4, 4, 74, 48));

    final start = tester.getTopLeft(box) + const Offset(41, 28);
    final gesture = await tester.startGesture(start);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(start + Offset(4.0 * i, 0));
      await tester.pump(glassPumpStep);
    }
    expect(
      haptics.played,
      isEmpty,
      reason: '40 points is past 25 but short of 50',
    );
    for (var i = 11; i <= 14; i++) {
      await gesture.moveTo(start + Offset(4.0 * i, 0));
      await tester.pump(glassPumpStep);
    }
    expect(haptics.played, [MotionHaptic.lightImpact]);
    await gesture.up();
    await tester.settleMotion();
    expect(thumb!.value.rect, const Rect.fromLTWH(48, 4, 74, 48));
  });

  testWidgets("a slider's own style sets its metrics: the box, the thumb's "
      'travel, the ticks, and a rubber band twice as long', (tester) async {
    Future<double> stretchPast(GlassSliderMetrics metrics) async {
      MotionSelection<GlassFrame>? thumb;
      MotionSelection<GlassFrame>? track;
      var ticks = const <Offset>[];
      await tester.pumpWidget(
        _app(
          _SliderHost(
            key: ValueKey(metrics),
            style: GlassSliderStyle(
              metrics: metrics,
              builder: (context, details) {
                thumb = details.thumb;
                track = details.track;
                ticks = details.ticks;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      final box = find.byType(RawGlassSlider);
      expect(tester.getSize(box), Size(300, metrics.height));
      final rest = thumb!.value.rect!;
      expect(rest.size, metrics.thumbSize);
      expect(ticks.first.dx, metrics.tickInset);
      expect(ticks.last.dx, metrics.tickInset + 300 - metrics.thumbSize.width);
      final start = tester.getTopLeft(box) + rest.center;
      final gesture = await tester.startGesture(start);
      for (var i = 1; i <= 20; i++) {
        await gesture.moveTo(start - Offset(100.0 * i, 0));
        await tester.pump(glassPumpStep);
      }
      final stretched = track!.value.rect!.width - 300;
      await gesture.up();
      await tester.settleMotion();
      return stretched;
    }

    final ios = await stretchPast(GlassSliderMetrics.ios);
    expect(ios, greaterThan(5));
    final big = await stretchPast(_bigSlider);
    expect(big, moreOrLessEquals(2 * ios, epsilon: 1));
  });

  testWidgets('a segmented control of another size from its style lays out '
      'and moves its lens by those metrics', (tester) async {
    const big = GlassSegmentedMetrics(height: 44, inset: 4, padding: 12);
    MotionSelection<GlassFrame>? lens;
    var selected = 1;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => GlassSegmentedControl<int>(
            segments: const [
              GlassSegment(value: 0, label: Text('A')),
              GlassSegment(value: 1, label: Text('B')),
              GlassSegment(value: 2, label: Text('C')),
            ],
            groupValue: selected,
            onChanged: (value) => setState(() => selected = value),
            style: GlassSegmentedControl.styleFrom(metrics: big),
          ),
        ),
        theme: GlassThemeData(
          styles: [
            GlassSegmentedStyle(
              builder: (context, details) {
                lens = details.lens;
                return details.items();
              },
            ),
          ],
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(RawGlassSelector)),
      const Size(300, 44),
    );
    expect(lens!.value.rect, const Rect.fromLTWH(104, 4, 92, 36));
    await tester.tap(find.text('C'));
    await tester.settleMotion();
    expect(selected, 2);
    expect(lens!.value.rect, const Rect.fromLTWH(204, 4, 92, 36));
  });

  testWidgets("a stepper's style sets its box, its halves and its signs", (
    tester,
  ) async {
    const big = GlassStepperMetrics(
      size: Size(160, 44),
      dividerHeight: 32,
      signLength: 26.66,
      signThickness: 4,
      iconSize: 34,
    );
    final values = <double>[];
    await tester.pumpWidget(
      _app(
        GlassStepper(
          value: 5,
          onChanged: values.add,
          style: GlassStepper.styleFrom(metrics: big),
        ),
        width: 160,
      ),
    );
    final box = tester.getRect(find.byType(RawGlassStepper));
    expect(box.size, const Size(160, 44));
    final sign = find.descendant(
      of: find.byType(GlassStepperSign).first,
      matching: find.byType(CustomPaint),
    );
    expect(tester.getSize(sign), const Size.square(30));
    await tester.tapAt(Offset(box.right - 20, box.center.dy));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tapAt(Offset(box.left + 20, box.center.dy));
    await tester.pump(const Duration(milliseconds: 600));
    expect(values, [6, 4]);
  });

  testWidgets('the default looks draw at the size of their metrics', (
    tester,
  ) async {
    Iterable<Rect> surfaces() => [
      for (final surface in tester.widgetList<GlassSurface>(
        find.byType(GlassSurface),
      ))
        if (surface.frame?.value.rect case final rect?) rect,
    ];

    await tester.pumpWidget(
      _app(
        GlassSwitch(
          value: true,
          onChanged: (_) {},
          style: GlassSwitch.styleFrom(metrics: _bigSwitch),
        ),
        width: 126,
      ),
    );
    expect(tester.getSize(find.byType(RawGlassSwitch)), const Size(126, 56));
    expect(surfaces(), contains(const Rect.fromLTWH(48, 4, 74, 48)));

    await tester.pumpWidget(
      _app(
        GlassSlider(
          value: 0.5,
          onChanged: (_) {},
          style: GlassSlider.styleFrom(metrics: _bigSlider),
        ),
      ),
    );
    expect(tester.getSize(find.byType(RawGlassSlider)), const Size(300, 68));
    expect(surfaces(), contains(const Rect.fromLTWH(113, 10, 74, 48)));

    await tester.pumpWidget(
      _app(
        GlassSegmentedControl<int>(
          segments: const [
            GlassSegment(value: 0, label: Text('A')),
            GlassSegment(value: 1, label: Text('B')),
          ],
          groupValue: 0,
          onChanged: (_) {},
          style: GlassSegmentedControl.styleFrom(
            metrics: const GlassSegmentedMetrics(
              height: 44,
              inset: 4,
              padding: 12,
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(RawGlassSelector)), const Size(300, 44));
    expect(tester.takeException(), isNull);
  });

  test('control styles lerp their metrics and merge them as one value', () {
    const a = GlassSwitchStyle(metrics: GlassSwitchMetrics.ios);
    const b = GlassSwitchStyle(metrics: _bigSwitch);
    final half = a.lerp(b, 0.5).metrics!;
    expect(half.trackSize, const Size(94.5, 42));
    expect(half.inset, 3);
    expect(const GlassSwitchStyle().merge(b).metrics, _bigSwitch);
    expect(a.merge(b).metrics, GlassSwitchMetrics.ios);
    expect(
      GlassSliderMetrics.lerp(GlassSliderMetrics.ios, _bigSlider, 1),
      _bigSlider,
    );
    expect(
      GlassStepperMetrics.ios.copyWith(size: const Size(120, 40)).size,
      const Size(120, 40),
    );
    expect(
      GlassSegmentedMetrics.ios.copyWith(height: 40),
      const GlassSegmentedMetrics(height: 40, inset: 2, padding: 9.15),
    );
    expect(listEquals([a], [a]), isTrue);
  });
}
