import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
const white = Color(0xFFFFFFFF);
const amber = Color(0xFFFFB038);

class const TimerPage({super.key}) extends StatefulWidget {
  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState() extends State<TimerPage> {
  static const _presets = {'Tea': 4, 'Eggs': 6, 'Pasta': 9, 'Rice': 15};

  final _left = MotionValue<double>(6 * 60);
  late final _seconds = MotionSelection(() => _left.value.ceil());
  var _minutes = 6;
  var _started = false;
  var _paused = false;

  String get _name => _presets.entries
      .firstWhere(
        (preset) => preset.value == _minutes,
        orElse: () => const MapEntry('Timer', 0),
      )
      .key;

  // #docregion count
  void _dial(int minutes) {
    withSpring(Spring.snappy, () => _left.target = minutes * 60);
    setState(() => _minutes = minutes);
  }

  void _run() {
    withAnimation(
      TimingCurve.linear(duration: _left.value),
      () => _left.target = 0,
      completion: (finished) {
        if (finished && mounted) _ring();
      },
    );
    _show(started: true, paused: false);
  }

  void _pause() {
    withoutAnimation(() => _left.target = _left.value);
    _show(started: true, paused: true);
  }

  void _stop() {
    _dial(_minutes);
    _show(started: false, paused: false);
  }

  void _show({required bool started, required bool paused}) =>
      withGlassContainerAnimation(
        () => setState(() {
          _started = started;
          _paused = paused;
        }),
      );
  // #enddocregion count

  void _ring() {
    showGlassToast(
      context: context,
      builder: (context, toast) => GlassToast(title: Text('$_name: ready')),
    );
    _stop();
  }

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: GlassPageScaffold(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(image: Photo.dunes.image, fit: BoxFit.cover),
          const ColoredBox(color: Color(0x59200A00)),
          SafeArea(
            minimum: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Spacer(flex: 3),
                Dial(
                  left: _left,
                  minutes: _minutes,
                  onDialed: _started ? null : _dial,
                  child: _digits(),
                ),
                const Spacer(flex: 2),
                _islands(),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _digits() => ValueListenableBuilder(
    valueListenable: _seconds,
    builder: (context, seconds, _) {
      final shown = _started ? seconds : _minutes * 60;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MotionNumericText(
            '${shown ~/ 60}:${'${shown % 60}'.padLeft(2, '0')}',
            style: const TextStyle(
              color: white,
              fontSize: 68,
              fontWeight: FontWeight.w300,
              letterSpacing: -3,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            _name,
            style: const TextStyle(color: amber, fontSize: 20),
          ),
        ],
      );
    },
  );

  // #docregion islands
  Widget _islands() => SizedBox(
    width: 334,
    height: 204,
    child: GlassContainer(
      spacing: 12,
      child: Stack(
        children: [
          Positioned.fromRect(
            key: const ValueKey(#card),
            rect: _started
                ? const Rect.fromLTWH(0, 148, 198, 56)
                : const Rect.fromLTWH(0, 0, 334, 136),
            child: GlassIsland(
              id: #card,
              shape: const LiquidRoundedSuperellipse(radius: 28),
              child: _started ? _pill() : _choices(),
            ),
          ),
          Positioned.fromRect(
            key: const ValueKey(#run),
            rect: _started
                ? const Rect.fromLTWH(210, 148, 56, 56)
                : const Rect.fromLTWH(0, 148, 334, 56),
            child: _button(
              #run,
              tint: _started ? null : amber,
              label: _started && !_paused ? 'Pause' : 'Start',
              onPressed: _started && !_paused ? _pause : _run,
              child: _started
                  ? Icon(
                      _paused
                          ? CupertinoIcons.play_fill
                          : CupertinoIcons.pause_fill,
                    )
                  : const Text(
                      'Start',
                      style: TextStyle(
                        color: Color(0xFF2A1500),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          if (_started)
            Positioned(
              key: const ValueKey(#stop),
              left: 278,
              top: 148,
              width: 56,
              height: 56,
              child: _button(
                #stop,
                label: 'Stop',
                onPressed: _stop,
                child: const Icon(CupertinoIcons.xmark),
              ),
            ),
        ],
      ),
    ),
  );
  // #enddocregion islands

  Widget _button(
    Object id, {
    required String label,
    required VoidCallback onPressed,
    required Widget child,
    Color? tint,
  }) => GlassIsland(
    id: id,
    interactive: true,
    glass: Glass.regular(tint: tint),
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Center(child: child),
      ),
    ),
  );

  Widget _pill() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 8,
    children: [
      const Icon(CupertinoIcons.flame_fill, color: amber, size: 20),
      Text(
        '$_name, $_minutes min',
        style: const TextStyle(color: white, fontSize: 17),
      ),
    ],
  );

  Widget _choices() => Row(
    children: [
      for (final MapEntry(key: name, value: minutes) in _presets.entries)
        Expanded(
          child: Semantics(
            button: true,
            selected: minutes == _minutes,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _dial(minutes),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$minutes',
                    style: TextStyle(
                      color: minutes == _minutes ? amber : white,
                      fontSize: 34,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  Text(
                    name,
                    style: const TextStyle(color: Color(0xCCFFFFFF)),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

/// A ring of glass with an hour on it, and a knob that dials the minutes.
class const Dial({
  required final MotionValue<double> left,
  required final int minutes,
  required final ValueChanged<int>? onDialed,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  static const size = 316.0;
  static const band = 50.0;

  // #docregion ring
  static Path ring(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Offset.zero & size)
    ..addOval((Offset.zero & size).deflate(band));
  // #enddocregion ring

  /// Where a time of [seconds] stands on the ring.
  static Offset at(double seconds) => Offset.fromDirection(
    seconds / 3600 * 2 * math.pi - math.pi / 2,
    (size - band) / 2,
  );

  @override
  State<Dial> createState() => _DialState();
}

class _DialState() extends State<Dial> {
  // #docregion knob
  final _held = MotionValue<double>(0);
  late final _knob = MotionSelection(
    () => GlassFrame(
      rect: Rect.fromCircle(
        center:
            Dial.at(widget.left.value) +
            const Offset(Dial.size / 2, Dial.size / 2),
        radius: 20 + 9 * _held.value,
      ),
      lift: _held.value,
    ),
  );
  var _from = Offset.zero;
  var _raw = 0.0;

  void _hold(double held) =>
      withSpring(Spring.snappy, () => _held.target = held);

  late final _drag = DragInteraction(
    slop: 0,
    onStart: (_) {
      _raw = widget.minutes.toDouble();
      _from = Dial.at(_raw * 60);
      _hold(1);
    },
    onUpdate: (drag) {
      final angle = (_from + drag.translation).direction + math.pi / 2;
      final turn = (angle / (2 * math.pi) * 60 - _raw + 30) % 60 - 30;
      _raw = (_raw + turn).clamp(1, 59);
      if (_raw.round() != widget.minutes) widget.onDialed?.call(_raw.round());
    },
    onEnd: (_) => _hold(0),
    onCancel: (_) => _hold(0),
  );
  // #enddocregion knob

  late final _keys = CommandInteraction(
    onAdjust: (input) => widget.onDialed?.call(switch (input.command) {
      ValueCommand.increase => math.min(59, widget.minutes + 1),
      ValueCommand.decrease => math.max(1, widget.minutes - 1),
      _ => widget.minutes,
    }),
  );

  @override
  Widget build(BuildContext context) => InputRegion(
    enabled: widget.onDialed != null,
    interactions: [_drag, _keys],
    semantics: SemanticsProperties(
      slider: true,
      label: 'Minutes',
      value: '${widget.minutes}',
      increasedValue: '${math.min(59, widget.minutes + 1)}',
      decreasedValue: '${math.max(1, widget.minutes - 1)}',
    ),
    child: SizedBox.square(
      dimension: Dial.size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GlassSurface(
            outline: const GlassPathBorder(Dial.ring),
            glass: const Glass.clear(),
            child: CustomPaint(painter: SandPainter(widget.left)),
          ),
          GlassSurface.live(
            role: GlassRole.lens,
            frame: _knob,
            child: const SizedBox.expand(),
          ),
          Center(child: widget.child),
        ],
      ),
    ),
  );
}

/// The minutes that are left as sand in the ring, and a tick for each second.
class const SandPainter(final MotionValue<double> left) extends CustomPainter {
  this : super(repaint: left);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final turn = left.value / 3600 * 2 * math.pi;
    canvas.drawArc(
      Offset.zero & size,
      -math.pi / 2,
      turn,
      true,
      Paint()
        ..shader = const SweepGradient(
          transform: GradientRotation(-math.pi / 2),
          colors: [Color(0xCCFF7A1A), Color(0xCCFFC64D), Color(0xCCFF7A1A)],
        ).createShader(Offset.zero & size),
    );
    final second = left.value % 60;
    for (var tick = 0; tick < 60; tick++) {
      final way = Offset.fromDirection((tick / 30 - 0.5) * math.pi);
      final near = 1 - ((tick - second) % 60) / 8;
      canvas.drawLine(
        center + way * (size.width / 2 - 8),
        center + way * (size.width / 2 - (tick % 5 == 0 ? 18 : 13)),
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = white.withValues(alpha: math.max(0.4, near)),
      );
    }
  }

  @override
  bool shouldRepaint(SandPainter oldDelegate) => left != oldDelegate.left;
}
// #enddocregion

const demo = Demo(
  child: TimerPage(),
  frame: DemoFrame.phone,
  brightness: Brightness.dark,
);
