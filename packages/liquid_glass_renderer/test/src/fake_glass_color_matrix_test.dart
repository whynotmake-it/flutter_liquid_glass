import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/ios27/ios27_looks.dart';
import 'package:liquid_glass_renderer/src/painting/shader_constants.dart';
import 'package:liquid_glass_renderer/src/rendering/appearance.dart';
import 'package:liquid_glass_renderer/src/rendering/drawn_values.dart';
import 'package:liquid_glass_renderer/src/rendering/fake_glass_color.dart';
import 'package:material_ui/material_ui.dart';

import 'shared.dart';

void main() {
  test('native color matrix matches Rec.709 saturation algebra', () {
    const saturation = 0.8;
    final matrix = fakeGlassColorMatrix(saturation: saturation);
    const background = (0.17, 0.53, 0.91);

    final through = throughColorMatrix(matrix, [
      background.$1 * 255,
      background.$2 * 255,
      background.$3 * 255,
      255,
    ]);
    double channel(int row) => through[row] / 255;

    final luminance =
        background.$1 * lumaWeights.$1 +
        background.$2 * lumaWeights.$2 +
        background.$3 * lumaWeights.$3;
    final expected = (
      luminance + (background.$1 - luminance) * saturation,
      luminance + (background.$2 - luminance) * saturation,
      luminance + (background.$3 - luminance) * saturation,
    );
    expect(channel(0), closeTo(expected.$1, 1e-12));
    expect(channel(1), closeTo(expected.$2, 1e-12));
    expect(channel(2), closeTo(expected.$3, 1e-12));
  });

  test('native color matrix approximates transmission gamma at midtones', () {
    final matrix = fakeGlassColorMatrix(
      saturation: 1,
      transmissionGamma: 0.9,
    );

    double channel(double input) =>
        throughColorMatrix(matrix, [input * 255, 0, 0, 255])[0] / 255;

    expect(channel(0.25), closeTo(math.pow(0.25, 0.9), 1e-12));
    expect(channel(0.75), closeTo(math.pow(0.75, 0.9), 1e-12));
    expect(channel(0.5), greaterThan(0.5));
  });

  test('iOS 27 face matrix reproduces the native light solid palette', () {
    const model = Ios27RegularLook(
      brightness: Brightness.light,
    );
    final recipe = recipeOf(
      (model.wornAt(double.infinity) as WornRecipe).look,
      (slider: 0, reduceTransparency: false),
    );
    final matrix = fakeGlassFaceMatrix(
      face: recipe.face,
      bleed: recipe.bleed,
    );
    List<double> apply(List<int> rgb) => [
      for (final channel in throughColorMatrix(matrix, [...rgb, 255]).take(3))
        channel.clamp(0.0, 255.0),
    ];
    // Face means of the pinned iOS 27 toolbar_solid_palette capture.
    const measured = <List<int>, List<double>>{
      [0, 0, 0]: [101.9, 101.9, 101.9],
      [51, 51, 51]: [135.0, 135.0, 135.0],
      [153, 153, 153]: [197.6, 197.6, 197.6],
      [255, 255, 255]: [252.8, 252.8, 252.8],
      [239, 68, 68]: [255.0, 124.7, 124.7],
      [34, 197, 94]: [56.9, 247.3, 126.7],
      [59, 130, 246]: [103.8, 187.6, 255.0],
    };
    for (final entry in measured.entries) {
      final output = apply(entry.key);
      for (var channel = 0; channel < 3; channel++) {
        expect(
          output[channel],
          // The matrix replaces the face's roll-off by its least-squares
          // line: within 8 levels of the capture, 5 on greys.
          closeTo(entry.value[channel], 8),
          reason: '${entry.key} channel $channel',
        );
      }
    }
  });

  test('native color matrix fades filtered backdrop premultiplied', () {
    final full = fakeGlassColorMatrix(
      saturation: 1,
    );
    final half = fakeGlassColorMatrix(
      saturation: 1,
      opacity: 0.5,
    );

    for (var index = 0; index < full.length; index++) {
      expect(
        half[index],
        closeTo(index == 18 ? full[index] * 0.5 : full[index], 1e-12),
      );
    }
  });
}
