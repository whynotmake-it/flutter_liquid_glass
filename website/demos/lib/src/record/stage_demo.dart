import 'dart:convert';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_docs_demos/src/record/script.dart';
import 'package:glass_docs_demos/src/record/touches.dart';
import 'package:glass_docs_demos/src/stage/backdrop.dart';
import 'package:glass_docs_demos/src/stage/demo.dart';
import 'package:glass_docs_demos/src/stage/host.dart';

const _tick = Duration(milliseconds: 16);

/// Lays [demo] out at the top left of the tester's view, [density] pixels to
/// a point of the site and with [room] points free under it, and gives the
/// player of its [script], set up and at rest.
Future<Player> stageDemo(
  WidgetTester tester, {
  required Demo demo,
  required Script script,
  required Brightness brightness,
  required int fps,
  double density = 2,
  int room = 0,
}) async {
  debugDisableShadows = false;
  final size = demo.size / demo.zoom;
  final ratio = density * demo.zoom;
  tester.view.physicalSize = Size(size.width, size.height + room) * ratio;
  tester.view.devicePixelRatio = ratio;
  addTearDown(tester.view.reset);

  final player = Player(tester, script, fps);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DemoHost(
                demo: demo,
                renderer: const LiquidGlassRenderer(),
                traits: GlassTraitsOverrideData(brightness: brightness),
                isZoomed: true,
              ),
              if (script.touches)
                TouchDots(marks: player.touches, zoom: demo.zoom),
            ],
          ),
        ),
      ),
    ),
  );
  final context = tester.element(find.byType(DemoHost));
  await tester.runAsync(
    () => Future.wait<void>([
      for (final photo in Photo.values) precacheImage(photo.image, context),
    ]),
  );
  await _settle(tester, 20);
  if (script.before case final before?) {
    await before(tester);
    await _settle(tester, 90);
  }
  return player;
}

Future<void> _settle(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(_tick);
  }
}

/// Registers every font of the bundle, which a test leaves out.
Future<void> loadFonts() async {
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<Object?>;
  for (final entry in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(entry['family']! as String);
    for (final font
        in (entry['fonts']! as List<Object?>).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }
}
