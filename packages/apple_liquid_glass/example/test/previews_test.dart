import 'dart:io';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/previews.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Annotations are not readable at run time, so the functions previews.dart
// annotates with a preview are read from its source, in the order it declares
// them.
final _source = File('lib/previews.dart').readAsStringSync();

final _annotated = [
  for (final annotation in RegExp(
    r'^@\w*Preview\(',
    multiLine: true,
  ).allMatches(_source))
    RegExp(
      r'^Widget (\w+)\(',
      multiLine: true,
    ).firstMatch(_source.substring(annotation.end))![1]!,
];

final _listed = [
  for (final name in RegExp(r'\w+').allMatches(
    RegExp(
      r'const glassPreviews = <Widget Function\(\)>\[([^\]]*)\]',
    ).firstMatch(_source)![1]!,
  ))
    name[0]!,
];

void main() {
  setUp(MotionClock.debugReset);

  test('glassPreviews lists every annotated preview, in order', () {
    expect(_annotated, hasLength(glassPreviews.length));
    expect(_listed, _annotated);
  });

  test('a GlassPreview is an iPhone window in light and dark, wrapped', () {
    final previews = const GlassPreview('Buttons').transform();
    expect(
      [for (final preview in previews) preview.brightness],
      [
        Brightness.light,
        Brightness.dark,
      ],
    );
    for (final preview in previews) {
      expect(preview.size, GlassTestWindows.iPhone.size);
      expect(preview.wrapper, glassPreviewWrapper);
      expect(preview.name, startsWith('Buttons, '));
    }
  });

  for (final (index, build) in glassPreviews.indexed) {
    final name = _annotated.elementAtOrNull(index) ?? 'preview $index';
    for (final brightness in Brightness.values) {
      testWidgets(
        '$name builds in ${brightness.name}',
        (
          tester,
        ) async {
          GlassTestWindows.iPhone.apply(tester);
          final preview = build();
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData.fromView(
                tester.view,
              ).copyWith(platformBrightness: brightness),
              child: glassPreviewWrapper(preview),
            ),
          );
          await tester.settleMotion();

          expect(tester.takeException(), isNull);
          expect(find.byType(GlassScope), findsWidgets);
          final context = tester.element(find.byWidget(preview));
          expect(GlassTraits.of(context).brightness, brightness);
        },
      );
    }
  }

  testWidgets('the previews build side by side in a previewer window', (
    tester,
  ) async {
    const GlassTestWindow(
      'previewer',
      size: Size(2010, 1748),
      devicePixelRatio: 1,
    ).apply(tester);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(
          children: [
            for (final (index, build) in glassPreviews.indexed)
              SizedBox.fromSize(
                size: glassPreviewSize,
                child: MediaQuery(
                  data: MediaQueryData.fromView(tester.view).copyWith(
                    size: glassPreviewSize,
                    platformBrightness: index.isEven
                        ? Brightness.light
                        : Brightness.dark,
                  ),
                  child: glassPreviewWrapper(build()),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.settleMotion();

    expect(tester.takeException(), isNull);
    expect(find.byType(GlassScope), findsAtLeast(glassPreviews.length));
  });
}
