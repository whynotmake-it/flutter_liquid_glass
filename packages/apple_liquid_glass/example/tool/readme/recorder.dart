// What the README's scenes in capture.dart share: the steps of their scripts,
// and the recorder that plays them and writes one PNG per frame.
//
// The clock of a widget test only moves when the test pumps, so a scene
// plays the same way on every run. That lets render.dart start again from
// the first missing frame after the tester process dies, which it sometimes
// does while it reads back a frame.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('README_FRAMES');
const _only = String.fromEnvironment('README_SCENE');
const _from = int.fromEnvironment('README_FROM');
const _fonts = String.fromEnvironment('README_FONTS');
const _fps = int.fromEnvironment('README_FPS', defaultValue: 30);

/// The view's height. The tester crashes reading some scenes back at one
/// height and not at another, so render.dart changes it between retries;
/// the canvas sits at the top and the frames are cut to it either way.
const _viewHeight = int.fromEnvironment('README_VIEW', defaultValue: 1600);

const _tick = Duration(milliseconds: 16);

/// How long the capture waits after a frame before reading it back, so the
/// host's software Vulkan finishes drawing the frame first. Reading back
/// while it still draws crashed the tester in a pipeline the frame used.
const _drain = Duration(milliseconds: 40);

/// The key of what a frame shows, at the top left of the view.
const canvasKey = ValueKey('canvas');

/// The key of the cell that plays the script at [index].
Key cellKey(int index) => ValueKey(('cell', index));

/// Declares the test that records [name] when render.dart asks for it: lays
/// [canvas] out [width] points wide, plays each of [scripts] in its cell
/// ([cellKey]) for [seconds], and writes the frames at [ratio] pixels per
/// point. [before] sets the scene up ahead of the first frame.
void recordScene({
  required String name,
  required Widget canvas,
  required double width,
  required double seconds,
  required double ratio,
  required List<List<Step>> scripts,
  Future<void> Function(WidgetTester tester)? before,
}) {
  if (_only.isNotEmpty && _only != name) return;
  testWidgets(name, (tester) async {
    debugDisableShadows = false;
    tester.view.physicalSize = Size(width, _viewHeight.toDouble()) * ratio;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(canvas);
    await settle(tester, 20);
    await before?.call(tester);

    final frames = (seconds * _fps).round();
    final dir = Directory('$_out/$name');
    dir.createSync(recursive: true);
    File('${dir.path}/count').writeAsStringSync('$frames');
    final size = tester.getSize(find.byKey(canvasKey));
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    const step = Duration(microseconds: 1000000 ~/ _fps);
    final cues = [
      for (var cell = 0; cell < scripts.length; cell++)
        Cue(find.byKey(cellKey(cell))),
    ];

    for (var frame = 0; frame < frames; frame++) {
      for (final (cell, cue) in cues.indexed) {
        for (final action in scripts[cell]) {
          await action.play(tester, cue, frame);
        }
      }
      await tester.pump(step);
      if (frame < _from) continue;
      await tester.runAsync(() => Future<void>.delayed(_drain));
      final image = (await tester.runAsync(
        () => layer.toImage(Offset.zero & size * ratio),
      ))!;
      final bytes = (await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.png),
      ))!;
      image.dispose();
      File(
        '${dir.path}/${frame.toString().padLeft(4, '0')}.png',
      ).writeAsBytesSync(Uint8List.sublistView(bytes));
    }
    debugDisableShadows = true;
  }, skip: !ui.ImageFilter.isShaderFilterSupported);
}

/// Pumps [frames] of 16 ms.
Future<void> settle(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(_tick);
  }
}

/// Loads [file] of tool/readme/fonts as [family]; a missing one is left out.
Future<void> loadReadmeFont(String family, String file) async {
  final font = File('$_fonts/$file');
  if (!font.existsSync()) return;
  await ui.loadFontFromList(font.readAsBytesSync(), fontFamily: family);
}

/// The touches of one cell.
final class Cue(final Finder cell) {
  final Map<Step, (TestGesture, Offset, Offset)> _held = {};
  static var _pointer = 1;

  int _nextPointer() => _pointer++;

  /// The first [what] inside the cell.
  Finder within(Finder what) => find.descendant(of: cell, matching: what).first;

  /// The context under the cell's navigator, which a scene presents from.
  BuildContext anchor(WidgetTester tester) =>
      tester.element(within(find.byKey(const ValueKey('anchor'))));
}

/// A step of a scene's script, from [start] to [end] seconds.
sealed class const Step(final double start, final double end) {
  /// Plays the part of the action that falls on [frame].
  Future<void> play(WidgetTester tester, Cue cue, int frame);
}

int _frameAt(double seconds) => (seconds * _fps).round();

/// Puts a finger down on [target] at [start], moves it by [by], or onto
/// the center of [to], from [lift] seconds after that until [end] with an
/// ease, and lifts it at [end].
final class const Drag(
  super.start,
  super.end,
  final Target target, {
  final Offset by = Offset.zero,
  final Target? to,

  /// Where on the target the finger lands, from its rect; its center when
  /// null.
  final Offset Function(Rect rect)? at,
  final double lift = 0.15,

  /// How the finger moves; one that ends fast lets go in a flick.
  final Curve curve = Curves.easeInOut,
}) extends Step {
  @override
  Future<void> play(WidgetTester tester, Cue cue, int frame) async {
    if (frame == _frameAt(start)) {
      final rect = tester.getRect(target(cue.cell));
      final from = at?.call(rect) ?? rect.center;
      final onto = to;
      final path = onto == null ? by : tester.getCenter(onto(cue.cell)) - from;
      final gesture = await tester.startGesture(
        from,
        pointer: cue._nextPointer(),
      );
      cue._held[this] = (gesture, from, path);
    }
    final held = cue._held[this];
    if (held == null) return;
    final (gesture, from, path) = held;
    final moveStart = _frameAt(start + lift);
    final last = _frameAt(end);
    if (frame > moveStart && path != Offset.zero) {
      final p = ((frame - moveStart) / (last - moveStart)).clamp(0.0, 1.0);
      final eased = curve.transform(p);
      await gesture.moveTo(from + path * eased);
    }
    if (frame == last) {
      await gesture.up();
      cue._held.remove(this);
    }
  }
}

/// A quick tap on [target] at [start].
final class const Tap(double start, Target target, {super.at}) extends Drag {
  this : super(start, start + 0.1, target, lift: 0.1);
}

/// Runs [run] once at [start].
final class const Do(
  double start,
  final void Function(WidgetTester tester, Cue cue) run,
) extends Step {
  this : super(start, start);

  @override
  Future<void> play(WidgetTester tester, Cue cue, int frame) async {
    if (frame == _frameAt(start)) run(tester, cue);
  }
}

/// Finds what a step acts on inside one cell.
typedef Target = Finder Function(Finder cell);

/// The first [what] inside [cell].
Finder firstIn(Finder cell, Finder what) =>
    find.descendant(of: cell, matching: what).first;

/// The first widget that shows [label].
Target text(String label) =>
    (cell) => firstIn(cell, find.text(label));

/// The first [T] inside [cell].
Finder type<T>(Finder cell) => firstIn(cell, find.byType(T));
