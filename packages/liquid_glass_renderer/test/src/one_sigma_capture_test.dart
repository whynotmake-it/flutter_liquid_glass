/// Captures, for the audit notes, what one-sigma glass draws against glass
/// over its copy. Each test writes its files only when its define is set,
/// and asserts nothing: `--dart-define=ONE_SIGMA_TABLE=<file>` sweeps every
/// look, size, slider and display and writes the difference per cell to
/// <file>; `--dart-define=ONE_SIGMA_CROPS=<dir>` saves a light and a dark
/// control at slider 0 over strokes, drawn both ways.
@Tags(['macos_pixels', 'composer'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/src/plan/plan_policy.dart';

import 'one_sigma_glass.dart';
import 'shared.dart';

const _table = String.fromEnvironment('ONE_SIGMA_TABLE');
const _crops = String.fromEnvironment('ONE_SIGMA_CROPS');

void main() {
  setUp(() => debugLiquidGlassReadsCopies = true);

  testWidgets('every look, size, slider and display, written to '
      'ONE_SIGMA_TABLE', (tester) async {
    addTearDown(tester.view.reset);
    final lines = [
      'look\tside\tslider\tdpr\tbackdrop\tface_mean\tface_p99\trim_mean',
    ];
    for (final look in OneSigmaLook.values) {
      for (final side in [44.0, 63.0, 94.0, 118.0, 150.0, 200.0]) {
        for (final slider in [0.0, 0.25, 0.5, 0.75, 1.0]) {
          for (final dpr in [3.0, 2.625]) {
            final cell = await oneSigmaCell(tester, look, side, slider, dpr);
            for (final MapEntry(key: backdrop, value: d) in cell.entries) {
              lines.add(
                '${look.label}\t$side\t$slider\t$dpr\t${backdrop.name}\t'
                '${d.faceMean.toStringAsFixed(2)}\t${d.faceP99}\t'
                '${d.rimMean.toStringAsFixed(2)}',
              );
            }
          }
        }
      }
    }
    File(_table).writeAsStringSync('${lines.join('\n')}\n');
  }, skip: skipProperGlassTests || _table.isEmpty);

  testWidgets('a light and a dark control at slider 0 over strokes, saved '
      'to ONE_SIGMA_CROPS', (tester) async {
    addTearDown(tester.view.reset);
    const side = 44.0;
    const dpr = 3.0;
    final band = oneSigmaBand(side);
    final crop = Rect.fromLTWH(
      oneSigmaMargin - 12,
      band.height * OneSigmaBackdrop.strokes.index + oneSigmaMargin - 12,
      2.5 * side + 24,
      side + 24,
    );
    for (final look in [OneSigmaLook.regularLight, OneSigmaLook.regularDark]) {
      for (final (name, policy) in [
        ('copy', const PlanPolicy()),
        ('one-sigma', oneSigmaPolicy),
      ]) {
        debugGlassPolicy = policy;
        await drawOneSigma(tester, look, side, 0, dpr);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(oneSigmaKey),
        );
        final png = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: dpr);
          final recorder = ui.PictureRecorder();
          Canvas(recorder).drawImageRect(
            image,
            Rect.fromLTWH(
              crop.left * dpr,
              crop.top * dpr,
              crop.width * dpr,
              crop.height * dpr,
            ),
            Offset.zero & (crop.size * dpr),
            Paint(),
          );
          final cropped = await recorder.endRecording().toImage(
            (crop.width * dpr).round(),
            (crop.height * dpr).round(),
          );
          final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          cropped.dispose();
          return data!;
        });
        File('$_crops/${look.label}-$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      }
    }
  }, skip: skipProperGlassTests || _crops.isEmpty);
}
