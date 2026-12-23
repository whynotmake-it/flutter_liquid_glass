// The child of an island that does not carry it stands where it is laid out:
// the island's glass uncovers it as it comes and covers it as it goes, and
// it never moves on the screen.

import 'dart:ui' as ui;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenarios/scenario_support.dart';
import 'support/capturing_view.dart';

/// Where the red square in the line stands, in pixels, which are points.
const _mark = Rect.fromLTWH(112, 115, 20, 20);

/// A button, and beside it, when [open], a line with a mark near its start.
class const _Bar({
  required final ValueNotifier<bool> open,
  required final bool carriesChild,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => scenarioApp(
    GlassContainer(
      spacing: 12,
      child: SizedBox.expand(
        child: ValueListenableBuilder(
          valueListenable: open,
          builder: (context, open, _) => Stack(
            children: [
              const Positioned(
                left: 40,
                top: 100,
                child: GlassIsland(
                  id: 'button',
                  child: SizedBox.square(dimension: 50),
                ),
              ),
              if (open)
                Positioned.fromRect(
                  rect: const Rect.fromLTWH(98, 100, 120, 50),
                  child: GlassIsland(
                    id: 'line',
                    carriesChild: carriesChild,
                    child: Stack(
                      children: [
                        Positioned.fromRect(
                          rect: _mark.shift(const Offset(-98, -100)),
                          child: const ColoredBox(color: Color(0xFFFF0000)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    prefersCrossFade: false,
  );
}

void main() {
  /// How far the mark is from its place in each frame the line's glass shows
  /// it whole, where the line grows out of the button when [matched].
  Future<List<double>> strays(
    WidgetTester tester, {
    required bool carriesChild,
    required bool matched,
    required List<(bool open, int frames)> states,
  }) async {
    final view = CapturingView(
      tester,
      logicalSize: const Size(360, 240),
      pixelRatio: 1,
    );
    final open = ValueNotifier(states.first.$1);
    addTearDown(open.dispose);
    await view.empty();
    await tester.pumpWidget(
      wrapWithView: false,
      View(
        view: view,
        child: _Bar(open: open, carriesChild: carriesChild),
      ),
    );
    await tester.settleMotion();
    final found = <double>[];
    for (final (value, frames) in states) {
      withGlassContainerAnimation(
        () => open.value = value,
        change: GlassContainerChange(matches: matched),
      );
      for (var i = 0; i < frames; i++) {
        await pacedFrame(tester, glassPumpStep);
        final glass = tester
            .probeGlassContainer(find.byType(GlassContainer))
            .bodies
            .where((body) => body.isShown && body.rect.left > 60);
        if (!glass.any((body) => _covers(body.rect, _mark))) continue;
        if (await _redIn(tester, view.last) case final center?) {
          found.add((center - _mark.center).distance);
        }
      }
    }
    return found;
  }

  for (final (name, states) in [
    ('comes', [(false, 1), (true, 40)]),
    ('goes', [(true, 60), (false, 40)]),
    ('turns back on its way in', [(false, 1), (true, 9), (false, 40)]),
    ('turns back on its way out', [(true, 60), (false, 6), (true, 40)]),
  ]) {
    for (final matched in [false, true]) {
      testWidgets('content its island does not carry stands as the island '
          '$name, ${matched ? 'grown from the button' : 'alone'}', (
        tester,
      ) async {
        Future<List<double>> run({required bool carriesChild}) => strays(
          tester,
          carriesChild: carriesChild,
          matched: matched,
          states: states,
        );
        final standing = await run(carriesChild: false);
        expect(standing, hasLength(greaterThan(5)));
        expect(standing, everyElement(lessThan(2)));
        if (matched) {
          expect(await run(carriesChild: true), contains(greaterThan(4)));
        }
      });
    }
  }
}

bool _covers(Rect glass, Rect mark) =>
    glass.contains(mark.topLeft - const Offset(6, 6)) &&
    glass.contains(mark.bottomRight + const Offset(6, 6));

/// The middle of the red in [image], or null where it shows less than half a
/// square's worth of it.
Future<Offset?> _redIn(WidgetTester tester, ui.Image image) async {
  final data = await tester.runAsync(image.toByteData);
  final bytes = data!.buffer.asUint8List();
  var weight = 0.0;
  var at = Offset.zero;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final i = (y * image.width + x) * 4;
      final red = (bytes[i] - bytes[i + 1]) / 255;
      if (red < 0.02) continue;
      weight += red;
      at += Offset(x + 0.5, y + 0.5) * red;
    }
  }
  return weight < 40 ? null : at / weight;
}
