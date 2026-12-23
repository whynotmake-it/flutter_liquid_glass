import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/breathing_leaves.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassActivityIndicator` on the bench.
class const ActivityIndicatorPage({super.key}) extends StatefulWidget {
  @override
  State<ActivityIndicatorPage> createState() => _ActivityIndicatorPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassActivityIndicator as it ships.'),
  style('Style', 'GlassActivityIndicatorStyle: the spokes in your color.'),
  parts(
    'Parts',
    'GlassActivityIndicatorStyle.builder: three leaves in the place of the '
        'spokes, breathing on the same turn.',
  ),
}

class _ActivityIndicatorPageState() extends State<ActivityIndicatorPage> {
  static const _mint = Color(0xFF2FB47C);
  static const _leaves = [
    Color(0xFF8FD16A),
    Color(0xFF3FAE5A),
    Color(0xFF1E8A5F),
  ];

  var _turning = true;
  var _hides = true;
  var _size = GlassActivityIndicatorSize.large;

  Widget _build(BuildContext context, _Level level) => GlassActivityIndicator(
    animating: _turning,
    hidesWhenStopped: _hides,
    size: _size,
    style: switch (level) {
      _Level.ios => null,
      _Level.style => const GlassActivityIndicatorStyle(color: _mint),
      _Level.parts => GlassActivityIndicatorStyle(
        builder: (context, details) =>
            BreathingLeaves(details: details, colors: _leaves),
      ),
    },
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassActivityIndicator',
    summary: 'Eight spokes whose brightest one turns round while a task runs.',
    stageHeight: 150,
    levels: _Level.values,
    builder: _build,
    onReset: () => setState(() {
      _turning = true;
      _hides = true;
      _size = GlassActivityIndicatorSize.large;
    }),
    knobs: [
      BenchChoice<GlassActivityIndicatorSize>(
        'Size',
        value: _size,
        options: const {
          GlassActivityIndicatorSize.medium: 'Medium',
          GlassActivityIndicatorSize.large: 'Large',
        },
        onChanged: (size) => setState(() => _size = size),
      ),
      BenchToggle(
        'Turning',
        icon: CupertinoIcons.arrow_2_circlepath,
        value: _turning,
        onChanged: (on) => setState(() => _turning = on),
      ),
      BenchToggle(
        'Hides',
        semanticLabel: 'Hidden while stopped',
        icon: CupertinoIcons.eye_slash_fill,
        value: _hides,
        onChanged: (on) => setState(() => _hides = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It turns in steps',
        icon: CupertinoIcons.timer,
        'The brightest spoke moves half a spoke at a time and comes round '
            'every 0.8 s.',
      ),
    ],
    uses: [
      BenchUse(
        'In a row',
        'The trailing end of a row while its value loads.',
        flush: true,
        child: GlassListSection(
          children: [
            GlassListRow(
              leading: const SettingsIcon(
                icon: CupertinoIcons.cloud_fill,
                color: GlassColors.systemBlue,
              ),
              title: const Text('Backup'),
              accessories: [
                GlassListAccessory.custom(
                  GlassActivityIndicator(animating: _turning),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
