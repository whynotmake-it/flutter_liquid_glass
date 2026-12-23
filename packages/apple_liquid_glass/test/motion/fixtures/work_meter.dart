import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'frames.dart' as frames;

/// Counts what each frame does on the UI thread and keeps the worst of each
/// count: the widgets rebuilt, the render objects laid out (each `layout`
/// call) and painted, the layers in the tree, then what each of [counters]
/// counted, a running total read before and after the frame.
///
/// While it watches, from [start] to [stop], it also records what built and
/// laid out by name, over every frame, whoever pumps it: [built], [rebuilt]
/// and [laidOut].
///
/// Layouts and paints are the timeline's blocks of render objects
/// (`debugProfileLayoutsEnabled`, `debugProfilePaintsEnabled`), told apart
/// by the frame phase they start in.
final class WorkMeter({
  /// Running totals of work the framework does not time, such as a
  /// motion's fusions: a frame's count is the total's growth over it.
  final List<int Function()> counters = const [],
}) {
  /// The step of each frame [pump] makes.
  static const frame = frames.frame;

  /// Runs [run] with a meter watching and returns the meter, stopped.
  static Future<WorkMeter> watch(Future<void> Function() run) async {
    final meter = WorkMeter()..start();
    try {
      await run();
    } finally {
      meter.stop();
    }
    return meter;
  }

  /// Every element built while the meter watched, in order.
  final List<Element> built = [];

  /// The elements of [built] that had been built before, in the tree when
  /// the meter started or earlier while it watched: the rebuilds. Flutter's
  /// own `builtOnce` flag is kept only under `debugPrintRebuildDirtyWidgets`,
  /// and is false otherwise.
  final List<Element> rebuilt = [];

  final Set<Element> _known = {};

  final List<String> _laidOut = [];
  var _watching = false;
  int _builds = 0;
  late final List<int> _worst = List.filled(4 + counters.length, 0);
  int _frames = 0;

  /// The render objects laid out while the meter watched, by type name.
  List<String> get laidOut {
    if (_watching) _take();
    return _laidOut;
  }

  /// Turns on the debug hooks the meter reads. [stop] turns them off, and
  /// the test's tear-down calls it too, should the test throw first.
  void start() {
    _watching = true;
    void know(Element element) {
      _known.add(element);
      element.visitChildren(know);
    }

    if (WidgetsBinding.instance.rootElement case final root?) know(root);
    debugOnRebuildDirtyWidget = (element, _) {
      _builds++;
      built.add(element);
      if (!_known.add(element)) rebuilt.add(element);
    };
    debugProfileLayoutsEnabled = true;
    debugProfilePaintsEnabled = true;
    FlutterTimeline.debugCollectionEnabled = true;
    addTearDown(stop);
  }

  void stop() {
    if (!_watching) return;
    _take();
    _watching = false;
    debugOnRebuildDirtyWidget = null;
    debugProfileLayoutsEnabled = false;
    debugProfilePaintsEnabled = false;
    FlutterTimeline.debugCollectionEnabled = false;
  }

  Future<void> pump(WidgetTester tester) => _pump(tester, frame);

  /// Lets a [frame] of time pass and pumps a frame only if something asked
  /// for one by then, as a device draws: a motion that dozes between its
  /// changes draws no frame while it sleeps, and the frames it counts are
  /// the frames drawn.
  Future<void> pumpIfAsked(WidgetTester tester) async {
    await tester.binding.delayed(frame);
    if (tester.binding.hasScheduledFrame) await _pump(tester, null);
  }

  Future<void> _pump(WidgetTester tester, Duration? step) async {
    _take();
    _builds = 0;
    final before = [for (final count in counters) count()];
    await tester.pump(step);
    final (laid, painted) = _take();
    final counts = [
      _builds,
      laid,
      painted,
      tester.layers.length,
      for (final (i, count) in counters.indexed) count() - before[i],
    ];
    for (var i = 0; i < counts.length; i++) {
      if (counts[i] > _worst[i]) _worst[i] = counts[i];
    }
    _frames++;
  }

  /// Pumps frames until the motion rests ([frames.untilRest]); the frames
  /// it counts are those asked for, not the quiet stretch after them.
  Future<void> untilRest(WidgetTester tester) async {
    final from = _frames;
    final asked = await frames.untilRest(tester, pump: () => pump(tester));
    _frames = from + asked;
  }

  /// The worst counts and the frames since the last take, as a row.
  String take() {
    final row = '${_worst.join(' ')} $_frames';
    _worst.fillRange(0, _worst.length, 0);
    _frames = 0;
    return row;
  }

  /// Takes the timeline's blocks since the last take, keeps the names of
  /// the render objects laid out in them, and returns how many render
  /// objects they laid out and painted.
  (int, int) _take() {
    final blocks = FlutterTimeline.debugCollect().timedBlocks;
    List<TimedBlock> phase(String name) => [
      for (final block in blocks)
        if (block.name.startsWith(name)) block,
    ];
    final layout = phase('LAYOUT');
    final paint = phase('PAINT');
    bool within(List<TimedBlock> phases, TimedBlock block) => phases.any(
      (phase) => block.start >= phase.start && block.start <= phase.end,
    );
    final objects = blocks.where((block) => !_phase.hasMatch(block.name));
    final laid = [
      for (final block in objects)
        if (within(layout, block)) block.name,
    ];
    _laidOut.addAll(laid);
    return (laid.length, objects.where((block) => within(paint, block)).length);
  }
}

/// The frame phases and semantics steps the binding times, which are not
/// render objects.
final _phase = RegExp(r'^([A-Z][A-Z _]+|Semantics\.)');
