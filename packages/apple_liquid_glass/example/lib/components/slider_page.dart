import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const SliderPage({super.key}) extends StatefulWidget {
  @override
  State<SliderPage> createState() => _SliderPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios(
    'iOS',
    'GlassSlider as it ships. Under X-ray it is drawn from its public parts '
        'in its own colors, so their outlines show.',
  ),
  style(
    'Style',
    'GlassSlider.styleFrom: the fill in a color of your own, the rest stock.',
  ),
  parts(
    'Parts',
    'GlassSliderStyle.builder: the stock GlassSliderThumb kept, the track '
        'drawn by GlassSliderTrack in colors of its own.',
  ),
  raw(
    'Raw',
    "RawGlassSlider with a look of its own: a plain bar on UIKit's drag, "
        "glide and stretch. The end labels are GlassSlider's, so the speakers "
        'stay away here.',
  ),
  size(
    'Size',
    'RawGlassSlider with GlassSliderMetrics half again as large: the thumb '
        'travels its own track, the stretch grows with the thumb.',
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
    'GlassSliderTrack',
    'its colors: Style; the whole track: Parts',
  ),
  fill(
    Color(0xFF30D158),
    'fill',
    'fill',
    'a frame of the track, drawn by GlassSliderTrack',
  ),
  thumb(
    Color(0xFFFF9F0A),
    'thumb',
    'GlassSliderThumb',
    'the lens a finger lifts; kept at Parts',
  ),
  ticks(
    Color(0xFFBF5AF2),
    'ticks',
    'ticks',
    'the stops, at GlassSliderMetrics.tickOffset',
  ),
  metrics(
    Color(0xFFFF453A),
    'metrics',
    'GlassSliderMetrics',
    'the box, the track and the thumb: Size',
  ),
}

class _SliderPageState() extends State<SliderPage> {
  var _value = 0.6;
  var _ticks = 0;
  var _neutral = false;
  var _snaps = true;
  var _bounded = false;
  var _labels = false;
  var _thumb = true;

  static const _largeMetrics = GlassSliderMetrics(
    height: 52,
    trackHeight: 12,
    thumblessTrackHeight: 14,
    pressedThumblessTrackHeight: 33.6,
    thumbSize: Size(56, 36),
    liftedThumbSize: Size(86.8, 55.8),
    tickSize: 5,
    tickOffset: 13,
  );

  static const _mint = Color(0xFF2FB47C);
  static const _orange = Color(0xFFFF9500);

  GlassSliderBuilder _parts({
    required Color inactive,
    required Color active,
    required Color tick,
  }) =>
      (context, details) => XrayPart(
        part: _Part.metrics,
        child: Stack(
          children: [
            Positioned.fill(
              child: XrayPart(
                part: _Part.track,
                frame: details.track,
                tagAt: XrayTag.below,
                child: XrayPart(
                  part: _Part.fill,
                  frame: details.fill,
                  tagAt: XrayTag.none,
                  child: GlassSliderTrack(
                    details: details,
                    inactiveColor: inactive,
                    activeColor: active,
                    tickColor: tick,
                  ),
                ),
              ),
            ),
            if (details.showsThumb)
              Positioned.fill(
                child: XrayPart(
                  part: _Part.thumb,
                  frame: details.thumb,
                  tagAt: XrayTag.below,
                  child: GlassSliderThumb(details: details),
                ),
              ),
            for (final center in details.ticks)
              Positioned.fromRect(
                rect: Rect.fromCircle(
                  center: center,
                  radius: details.metrics.tickSize,
                ),
                child: const IgnorePointer(
                  child: XrayPart(
                    part: _Part.ticks,
                    tagAt: XrayTag.none,
                    child: SizedBox.expand(),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _slider(GlassSliderStyle? style) => GlassSlider(
    value: _value,
    ticks: _ticks,
    neutralValue: _neutral ? 0.5 : null,
    snapsToTicks: _snaps,
    enabledMin: _bounded ? 0.2 : null,
    enabledMax: _bounded ? 0.8 : null,
    showsThumb: _thumb,
    minimumValueLabel: _labels
        ? const Icon(CupertinoIcons.speaker_fill, size: 17)
        : null,
    maximumValueLabel: _labels
        ? const Icon(CupertinoIcons.speaker_3_fill, size: 17)
        : null,
    style: style,
    semanticLabel: 'Slider',
    onChanged: (value) => setState(() => _value = value),
  );

  Widget _raw(GlassSliderMetrics metrics, GlassSliderBuilder builder) =>
      RawGlassSlider(
        value: _value,
        ticks: _ticks,
        neutralValue: _neutral ? 0.5 : null,
        snapsToTicks: _snaps,
        enabledMin: _bounded ? 0.2 : null,
        enabledMax: _bounded ? 0.8 : null,
        showsThumb: _thumb,
        metrics: metrics,
        semanticLabel: 'Slider',
        onChanged: (value) => setState(() => _value = value),
        builder: builder,
      );

  Widget _build(BuildContext context, _Level level) {
    Color resolve(GlassDynamicColor color) =>
        GlassDynamicColor.resolve(color, context);
    final accent = GlassDynamicColor.resolve(
      GlassTheme.primaryColorOf(context) ?? GlassColors.systemBlue,
      context,
    );
    GlassSliderBuilder stock(Color active) => _parts(
      inactive: resolve(GlassSlider.defaultInactiveTrackColor),
      active: active,
      tick: resolve(GlassSlider.defaultTickColor),
    );
    final xray = XrayPart.isOn(context);
    return switch (level) {
      _Level.ios => _slider(
        xray ? GlassSliderStyle(builder: stock(accent)) : null,
      ),
      _Level.style => _slider(
        xray
            ? GlassSliderStyle(builder: stock(_mint))
            : GlassSlider.styleFrom(activeTrackColor: _mint),
      ),
      _Level.parts => _slider(
        GlassSliderStyle(
          builder: _parts(
            inactive: const Color(0x33FF9500),
            active: _orange,
            tick: _orange,
          ),
        ),
      ),
      _Level.raw => _raw(
        GlassSliderMetrics.ios,
        (context, details) => XrayPart(
          part: _Part.track,
          frame: details.track,
          child: GlassSurface.live(
            frame: details.track,
            role: GlassRole.track,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: _value.clamp(0.0, 1.0),
                heightFactor: 1,
                child: const ColoredBox(color: Color(0xCCFFFFFF)),
              ),
            ),
          ),
        ),
      ),
      _Level.size => _raw(_largeMetrics, stock(accent)),
    };
  }

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassSlider',
    summary:
        'A slider whose thumb is a lens over its track. Pulled past an end, '
        'the track stretches and springs back.',
    stageHeight: 150,
    levels: _Level.values,
    builder: _build,
    parts: _Part.values,
    onReset: () => setState(() {
      _value = 0.6;
      _ticks = 0;
      _neutral = false;
      _snaps = true;
      _bounded = false;
      _labels = false;
      _thumb = true;
    }),
    knobs: [
      BenchChoice<int>(
        'Ticks',
        value: _ticks,
        options: const {0: 'None', 3: '3', 5: '5', 9: '9'},
        onChanged: (ticks) => setState(() => _ticks = ticks),
      ),
      BenchToggle(
        'From the middle',
        semanticLabel: 'Fill from the middle',
        icon: CupertinoIcons.arrow_left_right,
        value: _neutral,
        onChanged: (on) => setState(() => _neutral = on),
      ),
      BenchToggle(
        'Snaps to ticks',
        icon: CupertinoIcons.smallcircle_circle,
        value: _snaps,
        onChanged: (on) => setState(() => _snaps = on),
      ),
      BenchToggle(
        '0.2 to 0.8',
        semanticLabel: 'Drag only between 0.2 and 0.8',
        icon: CupertinoIcons.arrow_right_arrow_left,
        value: _bounded,
        onChanged: (on) => setState(() => _bounded = on),
      ),
      BenchToggle(
        'Speakers',
        semanticLabel: 'Speakers at the ends',
        icon: CupertinoIcons.speaker_2_fill,
        value: _labels,
        onChanged: (on) => setState(() => _labels = on),
      ),
      BenchToggle(
        'Thumb',
        icon: CupertinoIcons.circle_fill,
        value: _thumb,
        onChanged: (on) => setState(() => _thumb = on),
      ),
    ],
    notes: [
      const BenchNote(
        'It glides on',
        icon: CupertinoIcons.wind,
        'Let go while moving: the value keeps the release speed for 0.04 s, '
            'then slows with a time constant of 0.083 s (fitted to device '
            'glides).',
      ),
      const BenchNote(
        'It stretches',
        icon: CupertinoIcons.arrow_up_left_arrow_down_right,
        'Pull past an end: the whole track stretches toward the finger and '
            'thins, then springs back when let go.',
      ),
      BenchNote(
        'Detents',
        icon: CupertinoIcons.circle_grid_3x3,
        'With stops, the thumb sits near a stop and moves over only close to '
            "the midpoint, UIKit's detent curve; a release projects its speed "
            '0.099 s ahead to pick the stop.',
        action: 'Five stops',
        onAction: () => setState(() {
          _ticks = 5;
          _snaps = true;
        }),
      ),
    ],
  );
}
