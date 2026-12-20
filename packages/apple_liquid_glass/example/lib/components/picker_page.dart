import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/sky_wheel.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassPicker` on the bench.
class const PickerPage({super.key}) extends StatefulWidget {
  @override
  State<PickerPage> createState() => _PickerPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassPicker as it ships, on one wheel or three.'),
  style(
    'Style',
    'GlassPickerStyle: the band and the titles in a color and a weight of '
        'your own.',
  ),
  raw(
    'Raw',
    'RawGlassWheel with the sky of each hour for its rows, and a lens of '
        'clear glass over the chosen one.',
  ),
}

class _PickerPageState() extends State<PickerPage> {
  static const _sizes = ['Tiny', 'Small', 'Medium', 'Large', 'Huge', 'Giant'];
  static final _hours = [for (var i = 0; i < 24; i++) '$i h'];
  static final _sixty = [for (var i = 0; i < 60; i++) '$i'];
  static const _moss = Color(0xFF2E7D4F);

  var _size = 2;
  var _hour = 1;
  var _minute = 30;
  var _second = 0;
  var _three = false;
  var _looping = true;
  var _dawn = 7;
  var _amount = 2;
  var _unit = 0;

  Widget _picker(GlassPickerStyle? style) => SizedBox(
    width: 320,
    child: GlassPicker(
      style: style,
      columns: _three
          ? [
              GlassPickerColumn(
                titles: _hours,
                value: _hour,
                onChanged: (value) => setState(() => _hour = value),
              ),
              for (final (value, turn) in [
                (_minute, (int to) => _minute = to),
                (_second, (int to) => _second = to),
              ])
                GlassPickerColumn(
                  titles: _sixty,
                  value: value,
                  looping: _looping,
                  onChanged: (to) => setState(() => turn(to)),
                ),
            ]
          : [
              GlassPickerColumn(
                titles: _sizes,
                value: _size,
                onChanged: (value) => setState(() => _size = value),
              ),
            ],
    ),
  );

  Widget _build(BuildContext context, _Level level) => switch (level) {
    _Level.ios => _picker(null),
    _Level.style => _picker(
      GlassPickerStyle(
        bandColor: _moss.withValues(alpha: 0.22),
        textStyle: const TextStyle(color: _moss, fontWeight: FontWeight.w600),
      ),
    ),
    _Level.raw => SkyWheel(
      hour: _dawn,
      semanticLabel: 'Hour',
      onChanged: (hour) => setState(() => _dawn = hour),
    ),
  };

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassPicker',
    summary:
        'Wheels of rows side by side behind one band. A finger turns a wheel '
        'and it comes to rest on a row, which reads larger in the band.',
    stageHeight: 232,
    levels: _Level.values,
    builder: _build,
    preview: (context, level) => FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: _build(context, level),
    ),
    onReset: () => setState(() {
      _size = 2;
      _hour = 1;
      _minute = 30;
      _second = 0;
      _three = false;
      _looping = true;
      _dawn = 7;
    }),
    knobs: [
      BenchChoice<bool>(
        'Wheels',
        value: _three,
        options: const {false: 'One', true: 'Three'},
        onChanged: (value) => setState(() => _three = value),
      ),
      BenchToggle(
        'Loops',
        semanticLabel: 'Minutes and seconds loop',
        icon: CupertinoIcons.arrow_2_circlepath,
        value: _looping,
        onChanged: (on) => setState(() => _looping = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It lands on a row',
        icon: CupertinoIcons.scope,
        'Flick a wheel: it glides, slows and comes to rest on a row. The '
            'value changes once, when it does, and each row ticks on the way.',
      ),
      BenchNote(
        'It is a cylinder',
        icon: CupertinoIcons.cube,
        'The rows turn away and fade toward the top and the bottom, and the '
            'one in the band draws at 23.5 points where the rest draw at 21.',
      ),
    ],
    uses: [
      BenchUse(
        'An amount and its unit',
        'Columns take widths of their own, so a narrow wheel can stand '
            'beside a wide one.',
        child: GlassPicker(
          columns: [
            GlassPickerColumn(
              titles: [for (var i = 1; i <= 10; i++) '${i * 50}'],
              value: _amount,
              width: 110,
              onChanged: (value) => setState(() => _amount = value),
            ),
            GlassPickerColumn(
              titles: const ['milliliters', 'grams', 'drops'],
              value: _unit,
              onChanged: (value) => setState(() => _unit = value),
            ),
          ],
        ),
      ),
    ],
  );
}
