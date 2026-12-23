import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many times the view flushed its compositing bits in each of [frames]
/// frames [frame] pumps: once in a frame whose resolve phase ran no round
/// (`MotionResolveHost`), twice in one that ran a round, which lays the
/// view out and flushes it again.
Future<List<int>> viewFlushesPerFrame(
  WidgetTester tester, {
  required int frames,
  required Future<void> Function() frame,
}) async {
  final view = tester.binding.renderViews.first.owner!;
  final probe = _FlushProbe();
  view.adoptChild(probe);
  try {
    final flushes = <int>[];
    for (var i = 0; i < frames; i++) {
      probe.flushes = 0;
      await frame();
      flushes.add(probe.flushes);
    }
    return flushes;
  } finally {
    view.dropChild(probe);
    probe.dispose();
  }
}

/// A frame some other animation asks for, with nothing dirty.
Future<void> frameDrivenElsewhere(WidgetTester tester) {
  tester.binding.scheduleFrame();
  return tester.pump(const Duration(milliseconds: 16));
}

/// [child] with a 4 x 4 box in its own repaint boundary over its top left,
/// which repaints each time [tick] changes: a spinner or a caret elsewhere
/// on the screen.
Widget withRepaintTick(ValueNotifier<int> tick, Widget child) => Stack(
  children: [
    child,
    Positioned(
      left: 0,
      top: 0,
      width: 4,
      height: 4,
      child: RepaintBoundary(child: CustomPaint(painter: _Tick(tick))),
    ),
  ],
);

final class _FlushProbe() extends PipelineOwner {
  this : super(onSemanticsUpdate: (_) {});

  int flushes = 0;

  @override
  void flushCompositingBits() {
    flushes++;
    super.flushCompositingBits();
  }
}

final class _Tick(final ValueNotifier<int> tick) extends CustomPainter {
  this : super(repaint: tick);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()..color = Color(0xFF000000 + tick.value % 255),
  );

  @override
  bool shouldRepaint(_Tick oldDelegate) => false;
}
