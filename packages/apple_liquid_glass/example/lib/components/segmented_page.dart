import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/day_track.dart';
import 'package:apple_liquid_glass_example/looks/mode_selector.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const SegmentedPage({super.key}) extends StatefulWidget {
  @override
  State<SegmentedPage> createState() => _SegmentedPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios(
    'iOS',
    'GlassSegmentedControl as it ships. Under X-ray it is drawn from its '
        'public parts in its own colors.',
  ),
  style(
    'Style',
    'GlassSegmentedControl.styleFrom: the track, the lens and the labels in '
        'colors of your own.',
  ),
  parts(
    'Parts',
    'GlassSegmentedStyle.builder: the stock GlassSelectorLens kept, over a '
        'sky that turns with it. Drag the lens through the day.',
  ),
  raw(
    'Raw',
    'RawGlassSelector with tiles of its own and a lens that changes color '
        'between them.',
  ),
  size(
    'Size',
    'GlassSegmentedMetrics half again as high, with larger labels.',
  ),
}

enum _Part(
  @override final Color color,
  @override final String tag,
  @override final String title,
  @override final String replaced,
) implements BenchPart {
  body(
    Color(0xFF0A84FF),
    'track',
    'GlassSelectorBody',
    'its color: Style; the whole track: Parts',
  ),
  lens(
    Color(0xFFFF9F0A),
    'lens',
    'GlassSelectorLens',
    'its color: Style; kept at Parts; its tint per frame: Raw',
  ),
}

class _SegmentedPageState() extends State<SegmentedPage> {
  static const _names = ['Dawn', 'Day', 'Dusk', 'Night'];
  static const _icons = [
    CupertinoIcons.sunrise_fill,
    CupertinoIcons.sun_max_fill,
    CupertinoIcons.sunset_fill,
    CupertinoIcons.moon_stars_fill,
  ];
  static const _modes = [
    Mode(CupertinoIcons.drop_fill, 'Water', Color(0xFF0A84FF)),
    Mode(CupertinoIcons.sun_max_fill, 'Light', Color(0xFFFF9F0A)),
    Mode(CupertinoIcons.wind, 'Air', Color(0xFF30B0C7)),
    Mode(CupertinoIcons.flame_fill, 'Heat', Color(0xFFFF453A)),
  ];
  static const _more = ['Kitchen', 'Hall', 'Balcony', 'Study'];
  static const _white = Color(0xFFFFFFFF);
  static const _violet = Color(0xFF7A5AF8);

  var _count = 4;
  var _picked = 0;
  var _usesIcons = false;
  var _proportional = false;
  var _enabled = true;
  final _rooms = ['Bedroom', 'Kitchen'];
  var _room = 'Bedroom';
  var _water = 250;

  ValueChanged<int>? get _onChanged =>
      _enabled ? (picked) => setState(() => _picked = picked) : null;

  Widget _control(GlassSegmentedStyle? style) => GlassSegmentedControl<int>(
    segments: [
      for (var i = 0; i < _count; i++)
        GlassSegment(
          value: i,
          label: _usesIcons ? Icon(_icons[i]) : Text(_names[i]),
          semanticLabel: _names[i],
        ),
    ],
    groupValue: _picked.clamp(0, _count - 1),
    proportionalWidth: _proportional,
    semanticLabel: 'Time of day',
    style: style,
    onChanged: _onChanged,
  );

  static GlassSelectorBuilder _parts({
    required Widget Function(GlassSelectorDetails details) body,
    required Color lens,
  }) =>
      (context, details) => Stack(
        children: [
          Positioned.fill(
            child: XrayPart(part: _Part.body, child: body(details)),
          ),
          details.items(
            lens: XrayPart(
              part: _Part.lens,
              frame: details.lens,
              tagAt: XrayTag.below,
              child: GlassSelectorLens(details: details, color: lens),
            ),
          ),
        ],
      );

  Widget _build(BuildContext context, _Level level) {
    Color resolve(GlassDynamicColor color) =>
        GlassDynamicColor.resolve(color, context);
    final xray = XrayPart.isOn(context);
    final stock = _parts(
      body: (details) => GlassSelectorBody(
        details: details,
        color: resolve(GlassColors.tertiarySystemFill),
      ),
      lens: resolve(GlassSegmentedControl.defaultThumbColor),
    );
    return switch (level) {
      _Level.ios => _control(
        xray ? GlassSegmentedStyle(builder: stock) : null,
      ),
      _Level.style => _control(
        GlassSegmentedControl.styleFrom(
          backgroundColor: _violet.withValues(alpha: 0.18),
          thumbColor: _violet,
          foregroundColor: resolve(GlassColors.label),
          selectedTextStyle: const TextStyle(
            color: _white,
            fontWeight: FontWeight.w700,
          ),
          builder: xray
              ? _parts(
                  body: (details) => GlassSelectorBody(
                    details: details,
                    color: _violet.withValues(alpha: 0.18),
                  ),
                  lens: _violet,
                )
              : null,
        ),
      ),
      _Level.parts => _control(
        GlassSegmentedControl.styleFrom(
          foregroundColor: _white,
          builder: _parts(
            body: (details) => DayTrack(
              details: details,
              skies: DayTrack.hours.take(_count).toList(),
            ),
            lens: const Color(0x47FFFFFF),
          ),
        ),
      ),
      _Level.raw => ModeSelector(
        modes: _modes.take(_count).toList(),
        selected: _picked.clamp(0, _count - 1),
        semanticLabel: 'Mode',
        onChanged: _onChanged,
      ),
      _Level.size => _control(
        GlassSegmentedControl.styleFrom(
          metrics: const GlassSegmentedMetrics(
            height: 48,
            inset: 3,
            padding: 14,
          ),
          textStyle: const TextStyle(fontSize: 17),
          selectedTextStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          builder: xray ? stock : null,
        ),
      ),
    };
  }

  // Two segments say what a level looks like in a card's width.
  Widget _preview(BuildContext context, _Level level) => _PreviewSegments(
    level: level,
    picked: _picked % 2,
    onChanged: _onChanged,
    modes: _modes,
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassSegmentedControl',
    summary:
        'A lens that slides between segments of text or icons, under a tap '
        'or a finger dragged across.',
    stageHeight: 150,
    levels: _Level.values,
    builder: _build,
    preview: _preview,
    parts: _Part.values,
    onReset: () => setState(() {
      _count = 4;
      _picked = 0;
      _usesIcons = false;
      _proportional = false;
      _enabled = true;
    }),
    knobs: [
      BenchChoice<int>(
        'Segments',
        value: _count,
        options: const {2: '2', 3: '3', 4: '4'},
        onChanged: (count) => setState(() => _count = count),
      ),
      BenchToggle(
        'Icons',
        icon: CupertinoIcons.sun_max_fill,
        value: _usesIcons,
        onChanged: (on) => setState(() => _usesIcons = on),
      ),
      BenchToggle(
        'By content',
        semanticLabel: 'Widths by content',
        icon: CupertinoIcons.arrow_left_right,
        value: _proportional,
        onChanged: (on) => setState(() => _proportional = on),
      ),
      BenchToggle(
        'Enabled',
        icon: CupertinoIcons.hand_point_right_fill,
        value: _enabled,
        onChanged: (on) => setState(() => _enabled = on),
      ),
    ],
    notes: const [
      BenchNote(
        'The lens bends the labels',
        icon: CupertinoIcons.circle_lefthalf_fill,
        'Hold the lens and drag: it lifts into clear glass, and the labels '
            'bend under its rim without growing.',
      ),
      BenchNote(
        'It keeps its size',
        icon: CupertinoIcons.textformat_size,
        "The labels follow neither the text size nor Bold Text, as UIKit's "
            'do. Try both under Traits.',
      ),
    ],
    uses: [
      BenchUse(
        'Segments as buttons',
        'GlassSegmentedControl.momentary keeps no selection: a touch acts '
            'as it lands, and the lens flashes on its segment.',
        child: Stage(
          height: 120,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$_water ml',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 240,
                child: GlassSegmentedControl<int>.momentary(
                  segments: const [
                    GlassSegment(value: -50, label: Text('Less')),
                    GlassSegment(value: 0, label: Text('Reset')),
                    GlassSegment(value: 50, label: Text('More')),
                  ],
                  onChanged: (step) => setState(
                    () => _water = step == 0
                        ? 250
                        : (_water + step).clamp(0, 1000),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      BenchUse(
        'Segments that come and go',
        'Inside withSpring the others move over as one is added or taken.',
        child: Stage(
          height: 96,
          child: Row(
            children: [
              Expanded(
                child: GlassSegmentedControl<String>(
                  segments: [
                    for (final room in _rooms)
                      GlassSegment(value: room, label: Text(room)),
                  ],
                  groupValue: _room,
                  onChanged: (room) => setState(() => _room = room),
                ),
              ),
              const SizedBox(width: 10),
              GlassButton(
                onPressed: _rooms.length > 1
                    ? () => _changeRooms(
                        () => _rooms.remove(
                          _rooms.lastWhere((room) => room != _room),
                        ),
                      )
                    : null,
                semanticLabel: 'Take a room',
                child: const Icon(CupertinoIcons.minus),
              ),
              const SizedBox(width: 6),
              GlassButton(
                onPressed: _rooms.length < 4
                    ? () => _changeRooms(
                        () => _rooms.add(
                          _more.firstWhere((room) => !_rooms.contains(room)),
                        ),
                      )
                    : null,
                semanticLabel: 'Add a room',
                child: const Icon(CupertinoIcons.plus),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  void _changeRooms(VoidCallback change) =>
      withSpring(Spring.snappy, () => setState(change));
}

class const _PreviewSegments({
  required final _Level level,
  required final int picked,
  required final ValueChanged<int>? onChanged,
  required final List<Mode> modes,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (level == _Level.raw) {
      return ModeSelector(
        modes: modes.take(2).toList(),
        selected: picked,
        height: 44,
        semanticLabel: 'Mode',
        onChanged: onChanged,
      );
    }
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    return GlassSegmentedControl<int>(
      segments: const [
        GlassSegment(value: 0, label: Text('Day')),
        GlassSegment(value: 1, label: Text('Night')),
      ],
      groupValue: picked,
      onChanged: onChanged,
      style: switch (level) {
        _Level.ios || _Level.raw => null,
        _Level.style => GlassSegmentedControl.styleFrom(
          backgroundColor: const Color(0x2E7A5AF8),
          thumbColor: const Color(0xFF7A5AF8),
          foregroundColor: label,
          selectedTextStyle: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontWeight: FontWeight.w700,
          ),
        ),
        _Level.parts => GlassSegmentedControl.styleFrom(
          foregroundColor: const Color(0xFFFFFFFF),
          builder: (context, details) => Stack(
            children: [
              Positioned.fill(
                child: DayTrack(
                  details: details,
                  skies: [DayTrack.hours[1], DayTrack.hours[3]],
                ),
              ),
              details.items(
                lens: GlassSelectorLens(
                  details: details,
                  color: const Color(0x47FFFFFF),
                ),
              ),
            ],
          ),
        ),
        _Level.size => GlassSegmentedControl.styleFrom(
          metrics: const GlassSegmentedMetrics(
            height: 44,
            inset: 3,
            padding: 8,
          ),
          textStyle: const TextStyle(fontSize: 15),
          selectedTextStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      },
    );
  }
}
