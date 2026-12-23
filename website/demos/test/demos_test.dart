import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_docs_demos/registry.g.dart';
import 'package:glass_docs_demos/script.dart';
import 'package:glass_docs_demos/src/record/stage_demo.dart';
import 'package:glass_docs_demos/src/stage/demo.dart';
import 'package:glass_docs_demos/src/stage/host.dart';

import '../record/registry.g.dart';
import 'src/takes.dart';

const _fps = 30;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    drawOnlyWhatIsRead();
  });

  test('every script has its demo', () {
    expect(scripts.keys.toSet().difference(demos.keys.toSet()), isEmpty);
  });

  for (final MapEntry(key: id, value: demo) in demos.entries) {
    testWidgets('$id has its room on a phone', (tester) async {
      const width = 350.0;
      final Size(width: wide, :height) = demo.size;
      final least = demo.frame == DemoFrame.phone
          ? wide
          : math.min(demo.narrowest * demo.zoom, wide);
      tester.view.physicalSize = Size(
        width,
        math.min(height, width * height / least),
      );
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(DemoHost(demo: demo));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    });
    for (final brightness in Brightness.values) {
      testWidgets('$id plays in ${brightness.name}', (tester) async {
        final script = scripts[id] ?? const Script(seconds: 0);
        final player = await stageDemo(
          tester,
          demo: demo,
          script: script,
          brightness: brightness,
          fps: _fps,
          density: 1,
        );
        for (var frame = 0; frame <= script.seconds * _fps; frame++) {
          await player.play(frame);
          await tester.pump(const Duration(microseconds: 1000000 ~/ _fps));
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 6));
        debugDisableShadows = true;
      });
    }
  }
}
