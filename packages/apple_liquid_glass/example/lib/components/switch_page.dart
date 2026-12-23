import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/lamp_switch.dart';
import 'package:apple_liquid_glass_example/looks/sky_track.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const SwitchPage({super.key}) extends StatefulWidget {
  @override
  State<SwitchPage> createState() => _SwitchPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios(
    'iOS',
    'GlassSwitch as it ships. Under X-ray it is drawn from its public parts '
        'in its own colors, so their outlines show.',
  ),
  style(
    'Style',
    'GlassSwitch.styleFrom: the track in a color of your own, the rest stock.',
  ),
  parts(
    'Parts',
    'GlassSwitchStyle.builder: the stock GlassSwitchThumb kept, over a sky '
        "painted from the switch's own progress. Drag slowly through dusk.",
  ),
  raw(
    'Raw',
    'RawGlassSwitch with no thumb at all: an orb of glass whose bulb reads '
        'the same progress. The drag, the keys and the haptics stay.',
  ),
  size(
    'Size',
    'RawGlassSwitch with GlassSwitchMetrics half again as large: the thumb '
        'travels further, and the drag flips at the same share of it.',
  ),
}

enum _Part(
  @override final Color color,
  @override final String tag,
  @override final String title,
  @override final String replaced,
) implements BenchPart {
  track(
    Color(0xFF0A84FF),
    'track',
    'GlassSwitchTrack',
    'its colors: Style; the whole track: Parts',
  ),
  thumb(
    Color(0xFFFF9F0A),
    'thumb',
    'GlassSwitchThumb',
    'the lens a finger lifts; kept at Parts',
  ),
}

class _SwitchPageState() extends State<SwitchPage> {
  var _on = true;
  var _enabled = true;
  final _rows = {'Water reminders': true, 'Mist at dawn': false};

  static const _mint = Color(0xFF2FB47C);
  static const _large = GlassSwitchMetrics(
    trackSize: Size(94.5, 42),
    inset: 3,
    thumbSize: Size(55.5, 36),
    liftedThumbSize: Size(87, 57.5),
  );

  ValueChanged<bool>? get _onChanged =>
      _enabled ? (on) => setState(() => _on = on) : null;

  Widget _switch(GlassSwitchStyle? style) => GlassSwitch(
    value: _on,
    style: style,
    semanticLabel: 'Switch',
    onChanged: _onChanged,
  );

  static GlassSwitchBuilder _parts(Widget Function(GlassSwitchDetails) track) =>
      (context, details) => Stack(
        children: [
          Positioned.fill(
            child: XrayPart(part: _Part.track, child: track(details)),
          ),
          Positioned.fill(
            child: XrayPart(
              part: _Part.thumb,
              frame: details.thumb,
              tagAt: XrayTag.below,
              child: GlassSwitchThumb(details: details),
            ),
          ),
        ],
      );

  Widget _build(BuildContext context, _Level level) {
    Color resolve(GlassDynamicColor color) =>
        GlassDynamicColor.resolve(color, context);
    GlassSwitchBuilder stock([Color? active]) => _parts(
      (details) => GlassSwitchTrack(
        details: details,
        inactiveColor: resolve(GlassColors.tertiaryLabel),
        activeColor: active ?? resolve(GlassColors.systemGreen),
      ),
    );
    final xray = XrayPart.isOn(context);
    return switch (level) {
      _Level.ios => _switch(xray ? GlassSwitchStyle(builder: stock()) : null),
      _Level.style => _switch(
        xray
            ? GlassSwitchStyle(builder: stock(_mint))
            : GlassSwitch.styleFrom(activeTrackColor: _mint),
      ),
      _Level.parts => _switch(
        GlassSwitchStyle(
          builder: _parts((details) => SkyTrack(details: details)),
        ),
      ),
      _Level.raw => LampSwitch(
        value: _on,
        semanticLabel: 'Lamp',
        onChanged: _onChanged,
      ),
      _Level.size => RawGlassSwitch(
        value: _on,
        metrics: _large,
        semanticLabel: 'Switch',
        onChanged: _onChanged,
        builder: stock(),
      ),
    };
  }

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassSwitch',
    summary:
        'A switch whose thumb lifts into a lens of glass while a finger '
        'holds it, and can be dragged across.',
    stageHeight: 150,
    levels: _Level.values,
    builder: _build,
    preview: (context, level) => level == _Level.raw
        ? LampSwitch(
            value: _on,
            diameter: 44,
            semanticLabel: 'Lamp',
            onChanged: _onChanged,
          )
        : _build(context, level),
    parts: _Part.values,
    onReset: () => setState(() {
      _on = true;
      _enabled = true;
    }),
    knobs: [
      BenchToggle(
        'Enabled',
        icon: CupertinoIcons.hand_point_right_fill,
        value: _enabled,
        onChanged: (on) => setState(() => _enabled = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It lifts into a lens',
        icon: CupertinoIcons.circle_lefthalf_fill,
        'Hold the thumb: it grows from 37 by 24 points to 58 by 38.33 and '
            'turns to clear glass, so the track shows bent through it.',
      ),
      BenchNote(
        'It flips as you drag',
        icon: CupertinoIcons.arrow_left_right,
        'Every 25 points toward the other side turn it over, however often '
            'the finger goes back and forth. Past an end it pulls on a '
            'rubber band.',
      ),
      BenchNote(
        'Easy to hit',
        icon: CupertinoIcons.hand_draw,
        'The track is 63 by 28 points. A finger takes it anywhere in 44 by '
            '44 around it.',
      ),
    ],
    uses: [
      BenchUse(
        'In a list',
        'The trailing end of a row. A tap on the row turns it too.',
        flush: true,
        child: GlassListSection(
          children: [
            for (final MapEntry(key: title, value: on) in _rows.entries)
              GlassListRow(
                leading: SettingsIcon(
                  icon: title.startsWith('Water')
                      ? CupertinoIcons.drop_fill
                      : CupertinoIcons.cloud_fog_fill,
                  color: GlassColors.systemBlue,
                ),
                title: Text(title),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: on,
                      semanticLabel: title,
                      onChanged: (on) => setState(() => _rows[title] = on),
                    ),
                  ),
                ],
                onPressed: () => setState(() => _rows[title] = !on),
              ),
          ],
        ),
      ),
    ],
  );
}
