// Plays demos, in flutter_tester or in the Mac app of tool/src/mac_app.dart,
// and writes their frames as raw pixels. The clock of a widget test only moves
// when the test pumps, so a demo plays the same way on every run: record.dart
// starts again from the first missing frame after the process dies, which the
// tester sometimes does while it reads a frame back.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glass_docs_demos/src/record/script.dart';
import 'package:glass_docs_demos/src/record/sheet.dart';
import 'package:glass_docs_demos/src/record/stage_demo.dart';
import 'package:glass_docs_demos/src/stage/demo.dart';
import 'package:liquid_glass_renderer/composer.dart';

const _poll = Duration(milliseconds: 10);
const _widest = 1520;
const _framesAhead = 24;

const _patience = Duration(minutes: 1);

/// Whether something changed on the screen since a frame was read.
var _changed = true;

/// Records every take of the job at [path], a JSON file record.dart writes. A
/// frame that shows the same as the one before it comes as an empty file.
void recordTakes(String path, Map<String, (Demo, Script?)> demos) {
  final job = jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final fps = job['fps']! as int;
  final view = job['view']! as int;
  final repeats = job['repeats'] == true;
  setUpAll(() async {
    debugLiquidGlassReadsCopies = true;
    await loadFonts();
    drawOnlyWhatIsRead();
  });
  for (final take
      in (job['takes']! as List<Object?>).cast<Map<String, Object?>>()) {
    final id = take['id']! as String;
    final theme = take['theme']! as String;
    final (demo, script) = demos[id]!;
    testWidgets('$id $theme', (tester) async {
      final out = Directory(take['out']! as String);
      FlutterErrorDetails? first;
      final report = FlutterError.onError;
      FlutterError.onError = (details) {
        first ??= details;
        report?.call(details);
      };
      _holdStill(tester, fps);
      try {
        await _record(
          tester,
          demo: demo,
          script: script ?? const Script(seconds: 0),
          kind: script == null || script.seconds == 0
              ? 'still'
              : take['kind']! as String,
          brightness: ui.Brightness.values.byName(theme),
          out: out,
          from: take['from']! as int,
          fps: fps,
          view: view,
          repeats: repeats,
        );
      } on Object catch (error, stack) {
        File('${out.path}/error').writeAsStringSync(
          [
            if (first case final details?) ...[
              details.exceptionAsString().trimLeft(),
              details,
            ],
            error,
            stack,
          ].join('\n'),
        );
        rethrow;
      } finally {
        debugDisableShadows = true;
        FlutterError.onError = report;
      }
    }, skip: !ui.ImageFilter.isShaderFilterSupported);
  }
}

Future<void> _record(
  WidgetTester tester, {
  required Demo demo,
  required Script script,
  required String kind,
  required ui.Brightness brightness,
  required Directory out,
  required int from,
  required int fps,
  required int view,
  required bool repeats,
}) async {
  final css = demo.size;
  final density = math.min<double>(2, _widest / css.width);
  final width = (css.width * density).floor() ~/ 2 * 2;
  final height = (css.height * density).floor() ~/ 2 * 2;
  final player = await stageDemo(
    tester,
    demo: demo,
    script: script,
    brightness: brightness,
    fps: fps,
    density: density,
    room: view,
  );

  final still = player.frameAt(script.still);
  final frames = math.max(still + 1, player.frameAt(script.seconds));
  final every = math.max(1, frames ~/ sheetFrames);
  final shown = switch (kind) {
    'still' => [still],
    'sheet' => {
      for (var i = 0; i < sheetFrames; i++) math.min(i * every, frames - 1),
      still,
      frames - 1,
    }.toList()..sort(),
    _ => [for (var i = 0; i < frames; i++) i],
  };
  out.createSync(recursive: true);
  File('${out.path}/take.json').writeAsStringSync(
    jsonEncode({
      'width': width,
      'height': height,
      'cssWidth': css.width,
      'cssHeight': css.height,
      'frame': demo.frame.name,
      'frames': frames,
      'shown': shown,
      'every': every,
      'still': still,
      'seconds': script.seconds,
      'fade': player.frameAt(script.fade),
    }),
  );
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final step = Duration(microseconds: 1000000 ~/ fps);
  final asked = shown.skip(from).toSet();
  _changed = true;
  for (var frame = 0; frame <= shown.last; frame++) {
    await player.play(frame);
    await tester.pump(step);
    if (tester.takeException() case final error?) throw StateError('$error');
    if (!asked.contains(frame)) continue;
    final name = '${out.path}/${frame.toString().padLeft(5, '0')}';
    if (repeats && !_changed) {
      File('$name.same').createSync();
      continue;
    }
    _changed = false;
    await tester.runAsync(() async {
      final image = await layer.toImage(
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      );
      final bytes = (await image.toByteData())!;
      image.dispose();
      final waited = Stopwatch()..start();
      while (out.listSync().length > _framesAhead) {
        if (waited.elapsed > _patience) {
          throw StateError('Nobody takes the frames of ${out.path}');
        }
        await Future<void>.delayed(_poll);
      }
      File('$name.part')
        ..writeAsBytesSync(Uint8List.sublistView(bytes))
        ..renameSync('$name.rgba');
    });
  }
}

/// Shuts out the machine's own display and settings, which a take would follow.
void _holdStill(WidgetTester tester, int fps) {
  tester.view.display.refreshRate = fps.toDouble();
  addTearDown(tester.view.display.reset);
  final dispatcher = tester.platformDispatcher
    ..localeTestValue = const ui.Locale('en', 'US')
    ..localesTestValue = const [ui.Locale('en', 'US')]
    ..alwaysUse24HourFormatTestValue = false
    ..textScaleFactorTestValue = 1
    ..platformBrightnessTestValue = ui.Brightness.light
    ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
  addTearDown(dispatcher.clearAllTestValues);
}

/// Keeps the test's frames from the engine: reading a frame back draws it, so
/// it is drawn once, and one nobody reads not at all. For the tree they are
/// frames like any other: their scene is built, which tells what is on the
/// screen (VisibleTickerMode stops the rest), the semantics are kept up to
/// date for the scripts' finders, and the renderer, which counts the frames
/// sent to use its textures again, is told that they were.
void drawOnlyWhatIsRead() {
  final binding = TestWidgetsFlutterBinding.instance..deferFirstFrame();
  binding.addPersistentFrameCallback((_) {
    for (final view in binding.renderViews) {
      final layer = (view.debugLayer! as OffsetLayer)
        ..updateSubtreeNeedsAddToScene();
      if (layer.debugSubtreeNeedsAddToScene!) _changed = true;
      layer.buildScene(binding.createSceneBuilder()).dispose();
    }
    binding.rootPipelineOwner.flushSemantics();
    binding.allowFirstFrame();
    binding.addPostFrameCallback((_) => binding.deferFirstFrame());
  });
}
