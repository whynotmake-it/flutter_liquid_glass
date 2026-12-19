// Run with `flutter test --enable-impeller --enable-flutter-gpu`: glass over a
// copy is drawn by a runtime effect, which only Impeller draws. Without them
// the drawing test returns early.
//
// Scenes drawn from seeds: a page of stripes, text and a line by the edge of
// a clip, under glass or a frost under that clip, at times over glass of its
// own. Each is drawn three times: every read from an image of its copy,
// every read from its copy in the frame, and from the backdrop. The table
// holds how far apart they lie; any change, up or down, fails until it is
// written again with UPDATE_READ_SOURCE_FUZZ=1, so a change in what images
// and copies draw is a visible diff in its commit.
@Tags(['composer', 'macos_pixels'])
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:liquid_glass_renderer/src/composer/glass_composer.dart';
import 'package:liquid_glass_renderer/src/painting/glass_optics.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass.dart';
import 'package:liquid_glass_renderer/src/widgets/raw_glass_layer.dart';

import 'shared.dart';
import 'submitted_scene_binding.dart';

const _physicalSize = Size(780, 1082);

// One scene of a page under glass or a frost under a clip, drawn from what
// [seed] picks.
final class _Case {
  _Case(this.seed) {
    final random = Random(seed);
    double between(double low, double high) =>
        low + random.nextDouble() * (high - low);
    T pick<T>(List<T> of) => of[random.nextInt(of.length)];
    Color color() => Color(0xFF000000 | random.nextInt(0xFFFFFF));

    devicePixelRatio = pick([2.0, 2.625, 3.0]);
    final width = _physicalSize.width / devicePixelRatio;
    final height = _physicalSize.height / devicePixelRatio;
    final left = between(2, width / 3);
    final top = between(40, height / 2);
    clip = Rect.fromLTWH(
      left,
      top,
      between(60, width - left - 2),
      between(40, min(220, height - top - 2)),
    );
    glass = switch (random.nextInt(3)) {
      0 => clip,
      1 => clip.inflate(between(1, 30)),
      _ => clip.deflate(between(1, 12)),
    };
    frost = random.nextBool() ? pick([2.0, 4.0, 8.0, 12.0]) : null;
    blur = pick([0.0, 4.0, 12.0, 20.0]);
    maxCopyShare = pick([1, 2, 4, 8]);
    background = color();
    stripes = [
      for (var i = 0; i < 6; i++)
        (
          random.nextBool()
              ? Rect.fromLTWH(
                  between(-20, width),
                  between(0, height),
                  between(20, width),
                  between(0.5, 30),
                )
              : Rect.fromLTWH(
                  between(0, width),
                  between(-20, height),
                  between(0.5, 30),
                  between(20, height),
                ),
          color(),
        ),
    ];
    texts = [
      for (var i = 0; i < 4; i++)
        (
          Offset(between(-10, width - 40), between(clip.top - 30, clip.bottom)),
          between(9, 24),
        ),
    ];
    final edge = pick([clip.top, clip.bottom, clip.left, clip.right]);
    final near = between(-3, 5);
    line = edge == clip.top || edge == clip.bottom
        ? Rect.fromLTWH(
            clip.left + between(-10, 10),
            edge + near,
            between(20, clip.width + 20),
            between(0.5, 2),
          )
        : Rect.fromLTWH(
            edge + near,
            clip.top + between(-10, 10),
            between(0.5, 2),
            between(20, clip.height + 20),
          );
    glassUnder = random.nextInt(3) == 0
        ? Rect.fromCenter(
            center: Offset(
              between(clip.left, clip.right),
              between(clip.top, clip.bottom),
            ),
            width: between(30, 90),
            height: between(30, 50),
          )
        : null;
  }

  final int seed;
  late final double devicePixelRatio;
  late final Rect clip;
  late final Rect glass;
  late final double? frost;
  late final double blur;
  late final int maxCopyShare;
  late final Color background;
  late final List<(Rect, Color)> stripes;
  late final List<(Offset, double)> texts;
  late final Rect line;
  late final Rect? glassUnder;

  Widget get scene => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: ColoredBox(color: background)),
        ),
        for (final (rect, color) in stripes)
          Positioned.fromRect(
            rect: rect,
            child: RepaintBoundary(child: ColoredBox(color: color)),
          ),
        for (final (at, size) in texts)
          Positioned(
            left: at.dx,
            top: at.dy,
            child: Text(
              'WWW iii MMM',
              style: TextStyle(fontSize: size, color: const Color(0xFF111111)),
            ),
          ),
        if (!const bool.fromEnvironment('FUZZ_NO_LINE'))
          Positioned.fromRect(
            rect: line,
            child: const RepaintBoundary(
              child: ColoredBox(color: Color(0xFFFF2000)),
            ),
          ),
        if (glassUnder case final under?)
          Positioned.fill(
            child: RepaintBoundary(
              child: RawGlassLayer(
                settings: const GlassOptics.ios27Regular(),
                child: Stack(
                  children: [
                    Positioned.fromRect(
                      rect: under,
                      child: const RawGlass(
                        shape: LiquidRoundedSuperellipse(radius: 14),
                        child: SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned.fromRect(
          rect: clip,
          child: RepaintBoundary(
            child: ClipRect(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fromRect(
                    rect: glass.shift(-clip.topLeft),
                    child: switch (frost) {
                      final frost? => LiquidGlassBackdropFilter(
                        effect: LiquidGlassFilterEffect.frost(sigma: frost),
                        child: const SizedBox.expand(),
                      ),
                      null => RawGlassLayer(
                        settings: const GlassOptics.ios27Regular().copyWith(
                          blur: blur,
                        ),
                        child: const RawGlass(
                          shape: LiquidRoundedSuperellipse(radius: 24),
                          child: SizedBox.expand(),
                        ),
                      ),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  String toString() =>
      'seed $seed: dpr $devicePixelRatio, '
      '${frost == null ? 'glass blur $blur' : 'frost $frost'} '
      'clip $clip glass $glass line $line share <= $maxCopyShare'
      '${glassUnder == null ? '' : ' over glass $glassUnder'}';
}

const _seeds = 48;

const _tablePath = 'test/src/read_source_fuzz.txt';

void main() {
  final binding = SubmittedSceneBinding();
  final rows = <int, String>{};
  setUp(() => debugLiquidGlassReadsCopies = true);
  tearDown(() => debugGlassPolicy = const PlanPolicy());
  tearDownAll(() => _check(rows));

  for (var seed = 0; seed < _seeds; seed++) {
    final fuzz = _Case(seed);
    testWidgets('$fuzz draws as $_tablePath says from images of its copies, '
        'in the frame and from the backdrop', (tester) async {
      binding.captureView(
        tester,
        _physicalSize,
        devicePixelRatio: fuzz.devicePixelRatio,
      );

      Future<Uint8List> drawn(ReadForce? force) async {
        debugLiquidGlassReadsCopies = force != null;
        debugGlassPolicy = PlanPolicy(
          maxCopyShare: fuzz.maxCopyShare,
          forceSource: force == null ? null : (_, _) => force,
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(fuzz.scene);
        return binding.bytesOf(tester, () async {
          binding.scheduleFrame();
          await tester.pump();
        });
      }

      final image = await drawn(ReadForce.image);
      final inFrame = await drawn(ReadForce.scene);
      final backdrop = await drawn(null);
      rows[seed] =
          '${largestDifference(image, backdrop)} '
          '${largestDifference(inFrame, backdrop)} '
          '${largestDifference(image, inFrame)}';
    }, skip: skipProperGlassTests);
  }
}

// Compares [rows] with the table, or writes the table from a run of every
// seed under UPDATE_READ_SOURCE_FUZZ=1.
void _check(Map<int, String> rows) {
  if (rows.isEmpty) return;
  final file = File(_tablePath);
  final all = rows.length == _seeds;
  if (Platform.environment['UPDATE_READ_SOURCE_FUZZ'] == '1') {
    if (!all) fail('$_tablePath is written from a run of every seed.');
    file.writeAsStringSync(
      [
        '# For each seed: the largest channel difference of the frame drawn',
        '# from images of the copies against the backdrop, of the frame drawn',
        '# from the copies in it against the backdrop, and of the two.',
        '# Rewrite with UPDATE_READ_SOURCE_FUZZ=1 when a change is meant.',
        for (var seed = 0; seed < _seeds; seed++) 'seed $seed ${rows[seed]}',
        '',
      ].join('\n'),
    );
    return;
  }
  if (!file.existsSync()) {
    fail(
      '$_tablePath is missing; write it with UPDATE_READ_SOURCE_FUZZ=1 and '
      'commit it.',
    );
  }
  final table = file
      .readAsLinesSync()
      .where((line) => line.startsWith('seed '))
      .toSet();
  final measured = {
    for (final MapEntry(:key, :value) in rows.entries) 'seed $key $value',
  };
  final was = table
      .difference(measured)
      .where(
        (line) => all || rows.containsKey(int.parse(line.split(' ')[1])),
      );
  final now = measured.difference(table);
  if (was.isEmpty && now.isEmpty) return;
  fail(
    '$_tablePath changed; if that is meant, run every seed with '
    'UPDATE_READ_SOURCE_FUZZ=1 and commit it.\n'
    'was:\n  ${was.join('\n  ')}\n'
    'now:\n  ${now.join('\n  ')}',
  );
}
