import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/water_tube.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassProgressView` on the bench.
class const ProgressViewPage({super.key}) extends StatefulWidget {
  @override
  State<ProgressViewPage> createState() => _ProgressViewPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassProgressView as it ships.'),
  style('Style', 'GlassProgressViewStyle: the fill and the track in color.'),
  parts(
    'Parts',
    'GlassProgressViewStyle.builder: a tube of glass that fills with water, '
        'on the same motion as the bar.',
  ),
}

class _ProgressViewPageState() extends State<ProgressViewPage> {
  static const _mint = Color(0xFF2FB47C);

  var _value = 0.4;
  var _animated = true;
  var _thin = false;
  var _download = 0.0;
  Timer? _ticks;
  DateTime? _steeped;

  @override
  void dispose() {
    _ticks?.cancel();
    super.dispose();
  }

  void _start() {
    _ticks?.cancel();
    setState(() => _download = 0);
    _ticks = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      setState(() => _download = (_download + 0.13).clamp(0, 1));
      if (_download >= 1) timer.cancel();
    });
  }

  static final _tube = GlassProgressViewStyle(
    builder: (context, details) => WaterTube(details: details),
  );

  Widget _build(BuildContext context, _Level level) => GlassProgressView(
    value: _value,
    animated: _animated,
    kind: _thin ? GlassProgressViewKind.bar : GlassProgressViewKind.standard,
    semanticLabel: 'Progress',
    style: switch (level) {
      _Level.ios => null,
      _Level.style => GlassProgressViewStyle(
        progressColor: _mint,
        trackColor: _mint.withValues(alpha: 0.2),
      ),
      _Level.parts => _tube,
    },
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassProgressView',
    summary: 'A bar that fills as far as a task has come.',
    stageHeight: 150,
    levels: _Level.values,
    builder: _build,
    onReset: () => setState(() {
      _value = 0.4;
      _animated = true;
      _thin = false;
    }),
    knobs: [
      BenchAmount(
        'Progress',
        value: _value,
        shows: (value) => '${(value * 100).round()} %',
        onChanged: (value) => setState(() => _value = value),
      ),
      BenchToggle(
        'Animated',
        icon: CupertinoIcons.waveform_path,
        value: _animated,
        onChanged: (on) => setState(() => _animated = on),
      ),
      BenchToggle(
        'Thin',
        semanticLabel: 'Bar style',
        icon: CupertinoIcons.minus,
        value: _thin,
        onChanged: (on) => setState(() => _thin = on),
      ),
    ],
    notes: [
      BenchNote(
        'Changes add up',
        icon: CupertinoIcons.waveform_path,
        'The fill runs to a new value at a bar a second. One that comes '
            'before the last has landed runs on from where that was going.',
        action: 'Jump across',
        onAction: () => setState(() => _value = _value < 0.5 ? 1 : 0.1),
      ),
    ],
    uses: [
      BenchUse(
        'A download',
        'Steps of 13 percent every 0.4 s read as one steady pour.',
        child: Stage(
          backdrop: Wallpaper.coast,
          height: null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassProgressView(
                value: _download,
                style: _tube,
                semanticLabel: 'Download',
              ),
              const SizedBox(height: 16),
              Center(
                child: GlassButton(
                  onPressed: _start,
                  child: Text(_download >= 1 ? 'Again' : 'Download'),
                ),
              ),
            ],
          ),
        ),
      ),
      BenchUse(
        'Over a time interval',
        'GlassProgressView.timer empties over the time a task takes, here '
            'eight seconds of steeping, at a constant speed.',
        child: Stage(
          height: null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_steeped case final start?)
                GlassProgressView.timer(
                  start: start,
                  end: start.add(const Duration(seconds: 8)),
                  semanticLabel: 'Tea',
                )
              else
                const GlassProgressView(value: 1, semanticLabel: 'Tea'),
              const SizedBox(height: 16),
              Center(
                child: GlassButton(
                  onPressed: () => setState(() => _steeped = DateTime.now()),
                  child: const Text('Steep'),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
