import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/water_island.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// Islands of glass on the bench: pieces that morph by their id.
class const IslandPage({super.key}) extends StatefulWidget {
  @override
  State<IslandPage> createState() => _IslandPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassIslands in a GlassContainer, as they ship.'),
  parts(
    'Parts',
    'One island that opens into the controls of a watering, each grown out '
        'of it. Tap it.',
  ),
}

enum _Law(final String title, final GlassContainerVariant variant) {
  standard('Standard', GlassContainerVariant.standard),
  toolbar('Toolbar', GlassContainerVariant.toolbar),
  bouncy(
    'Bouncy',
    GlassContainerVariant(
      spring: Spring.response(
        0.8,
        dampingRatio: 0.45,
        reduced: Spring.response(0.8),
      ),
      minHold: 0.2,
      maxHold: 0.4,
      holdFactor: 0.8,
      debugLabel: 'bouncy',
    ),
  ),
}

enum _Tint(final String title, final Color? color) {
  coral('Coral', Color(0xB3FF6B5E)),
  mint('Mint', Color(0xB31FB58F)),
  ink('Ink', Color(0xB32B2F4A)),
  none('None', null),
}

class _IslandPageState() extends State<IslandPage> {
  static const _white = Color(0xFFFFFFFF);

  // Where the islands of the stage go: each new spot stands 14 points from
  // the one before it and farther from every other.
  static const _spots = [
    (Offset.zero, CupertinoIcons.pencil),
    (Offset(62, 0), CupertinoIcons.share),
    (Offset(124, 0), CupertinoIcons.trash),
    (Offset(124, 62), CupertinoIcons.heart_fill),
    (Offset(186, 62), CupertinoIcons.star_fill),
    (Offset(248, 62), CupertinoIcons.bookmark_fill),
  ];

  var _transition = GlassIslandTransition.matched;
  var _spacing = 24.0;
  var _law = _Law.standard;
  final _pressed = GlassIslandController();
  late final _pad = [FollowInteraction(_pressed.press)];
  var _grown = 3;
  var _across = false;
  var _between = false;
  var _beside = false;
  var _overThird = false;
  var _ends = true;
  var _tint = _Tint.coral;
  var _tinted = true;
  var _thirdClear = false;
  var _outer = true;
  var _fourth = false;

  GlassIsland _island(
    Object id, {
    required Widget child,
    Size size = const Size.square(48),
    Glass glass = const Glass.regular(),
    Object? union,
    GlassIslandController? controller,
    Key? key,
  }) => GlassIsland(
    key: key ?? ValueKey(id),
    id: id,
    union: union,
    glass: glass,
    transition: _transition,
    controller: controller,
    child: SizedBox.fromSize(
      size: size,
      child: Center(child: child),
    ),
  );

  Widget _glyph(IconData icon) => Icon(icon, color: _white, size: 22);

  Widget _container(Widget child) => GlassContainer(
    spacing: _spacing.roundToDouble(),
    variant: _law.variant,
    child: child,
  );

  Widget _use(
    String title,
    String note, {
    required Wallpaper backdrop,
    required Widget child,
    List<Widget> rows = const [],
  }) => BenchUse(
    title,
    note,
    flush: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Stage(backdrop: backdrop, height: 104, child: child),
        ),
        if (rows.isNotEmpty) GlassListSection(children: rows),
      ],
    ),
  );

  Widget _switch(
    String label, {
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => GlassListRow(
    title: Text(label),
    accessories: [
      GlassListAccessory.custom(
        GlassSwitch(value: value, semanticLabel: label, onChanged: onChanged),
      ),
    ],
    onPressed: () => onChanged(!value),
  );

  Widget _growth() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _container(
        SizedBox(
          width: 296,
          height: 110,
          child: Stack(
            children: [
              for (final (index, (spot, icon)) in _spots.take(_grown).indexed)
                Positioned(
                  key: ValueKey(index),
                  left: spot.dx,
                  top: spot.dy,
                  child: _island((#grown, index), child: _glyph(icon)),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          GlassButton(
            onPressed: _grown < _spots.length
                ? () => setState(() => _grown++)
                : null,
            child: const Text('Add'),
          ),
          GlassButton(
            onPressed: _grown > 1 ? () => setState(() => _grown--) : null,
            child: const Text('Remove'),
          ),
        ],
      ),
      const SizedBox(height: 10),
      const SizedBox(
        width: 296,
        child: PhotoText(
          'A new island grows out of the nearest one',
          size: 13,
        ),
      ),
    ],
  );

  Widget _flight() => _use(
    'One id, two places',
    'The glass flies and reshapes; the content stays put.',
    backdrop: Wallpaper.dunes,
    child: _container(
      SizedBox(
        width: 290,
        height: 112,
        child: Stack(
          children: [
            if (_across)
              Positioned(
                right: 0,
                bottom: 0,
                child: _island(
                  #like,
                  key: const ValueKey(#liked),
                  size: const Size(120, 48),
                  child: const PhotoText('Liked'),
                ),
              )
            else
              Positioned(
                left: 0,
                top: 0,
                child: _island(
                  #like,
                  key: const ValueKey(#like),
                  child: _glyph(CupertinoIcons.heart),
                ),
              ),
          ],
        ),
      ),
    ),
    rows: [
      _switch(
        'Move it across',
        value: _across,
        onChanged: (on) => setState(() => _across = on),
      ),
    ],
  );

  Widget _tie() => _use(
    'Equal gaps',
    'From spacing 16, the new island takes the leading one.',
    backdrop: Wallpaper.alpine,
    child: _container(
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          _island(#leading, child: _glyph(CupertinoIcons.sunrise_fill)),
          SizedBox.square(
            dimension: 48,
            child: _between
                ? _island(#between, child: _glyph(CupertinoIcons.sun_max_fill))
                : null,
          ),
          _island(#trailing, child: _glyph(CupertinoIcons.moon_fill)),
        ],
      ),
    ),
    rows: [
      _switch(
        'Insert between the two',
        value: _between,
        onChanged: (on) => setState(() => _between = on),
      ),
    ],
  );

  Widget _areas() => _use(
    'A neighbour too small',
    'From spacing 22, it skips a drop under a third of it.',
    backdrop: Wallpaper.city,
    child: _container(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 52,
            height: 56,
            child: Align(
              alignment: Alignment.centerRight,
              child: _island(
                #small,
                size: Size.square(_overThird ? 52 : 36),
                child: _glyph(CupertinoIcons.drop_fill),
              ),
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 128,
            height: 56,
            child: _beside
                ? _island(
                    #wide,
                    size: const Size(128, 56),
                    child: const PhotoText('New'),
                  )
                : null,
          ),
          const SizedBox(width: 22),
          _island(
            #big,
            size: const Size(76, 56),
            child: const PhotoText('Big'),
          ),
        ],
      ),
    ),
    rows: [
      _switch(
        'Insert beside the drop',
        value: _beside,
        onChanged: (on) => setState(() => _beside = on),
      ),
      _switch(
        'A drop over a third',
        value: _overThird,
        onChanged: (on) => setState(() => _overThird = on),
      ),
    ],
  );

  Widget _pair() => _use(
    'Two leave at once',
    'Both ends leave in one change, into the middle one.',
    backdrop: Wallpaper.bloom,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _container(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              SizedBox.square(
                dimension: 48,
                child: _ends
                    ? _island(
                        #previous,
                        child: _glyph(CupertinoIcons.backward_fill),
                      )
                    : null,
              ),
              _island(
                #play,
                size: const Size(96, 48),
                child: _glyph(CupertinoIcons.play_fill),
              ),
              SizedBox.square(
                dimension: 48,
                child: _ends
                    ? _island(#next, child: _glyph(CupertinoIcons.forward_fill))
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassButton(
          onPressed: () => setState(() => _ends = !_ends),
          child: Text(_ends ? 'Remove two' : 'Bring them back'),
        ),
      ],
    ),
  );

  Widget _tints() => _use(
    'Tint',
    'It ramps in and out, and mixes into the next color.',
    backdrop: Wallpaper.aurora,
    child: _container(
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          _island(#bell, child: _glyph(CupertinoIcons.bell_fill)),
          SizedBox(
            width: 120,
            height: 48,
            child: _tinted
                ? _island(
                    #tinted,
                    size: const Size(120, 48),
                    glass: Glass.regular(tint: _tint.color),
                    child: const PhotoText('Tinted'),
                  )
                : null,
          ),
        ],
      ),
    ),
    rows: [
      GlassListRow(
        child: GlassSegmentedControl<_Tint>(
          semanticLabel: 'Color of the tint',
          groupValue: _tint,
          segments: [
            for (final tint in _Tint.values)
              GlassSegment(value: tint, label: Text(tint.title)),
          ],
          onChanged: (tint) => setState(() => _tint = tint),
        ),
      ),
      _switch(
        'The tinted island',
        value: _tinted,
        onChanged: (on) => setState(() => _tinted = on),
      ),
    ],
  );

  Widget _kinds() {
    Widget capsule(Object id, {required bool clear}) => _island(
      id,
      size: const Size(64, 44),
      glass: clear ? const Glass.clear() : const Glass.regular(),
      child: PhotoText(clear ? 'Clear' : 'Regular', size: 13),
    );
    Widget place(Widget? island) =>
        SizedBox(width: 64, height: 44, child: island);
    return _use(
      'Clear and regular',
      'Watch where the two meet as the third turns clear.',
      backdrop: Wallpaper.coast,
      child: _container(
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            place(_outer ? capsule(#clearEnd, clear: true) : null),
            capsule(#clear, clear: true),
            capsule(#turns, clear: _thirdClear),
            place(_outer ? capsule(#regularEnd, clear: false) : null),
          ],
        ),
      ),
      rows: [
        _switch(
          'Turn the third one clear',
          value: _thirdClear,
          onChanged: (on) => setState(() => _thirdClear = on),
        ),
        _switch(
          'The outer two',
          value: _outer,
          onChanged: (on) => setState(() => _outer = on),
        ),
      ],
    );
  }

  Widget _union() => _use(
    'A union',
    'One body for all its members, resized with no morph.',
    backdrop: Wallpaper.dunes,
    child: _container(
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 20,
        children: [
          for (final (index, icon) in const [
            CupertinoIcons.bold,
            CupertinoIcons.italic,
            CupertinoIcons.underline,
            CupertinoIcons.strikethrough,
          ].indexed)
            _island(
              (#format, index),
              union: index < 3 || _fourth ? #format : null,
              child: _glyph(icon),
            ),
        ],
      ),
    ),
    rows: [
      _switch(
        'A fourth member',
        value: _fourth,
        onChanged: (on) => setState(() => _fourth = on),
      ),
    ],
  );

  Widget _fromOutside() => _use(
    'A press from a region of your own',
    'The island takes no touch itself: its controller lifts it from the '
        'plain region beside it.',
    backdrop: Wallpaper.alpine,
    child: _container(
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 24,
        children: [
          _island(
            #pressed,
            size: const Size(72, 56),
            controller: _pressed,
            child: _glyph(CupertinoIcons.hand_draw_fill),
          ),
          InputRegion(
            interactions: _pad,
            child: DecoratedBox(
              key: const ValueKey(#pad),
              decoration: BoxDecoration(
                border: Border.all(color: _white.withValues(alpha: 0.7)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const SizedBox(
                width: 168,
                height: 64,
                child: Center(child: PhotoText('Hold here', size: 13)),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  void _reset() => setState(() {
    _law = _Law.standard;
    _transition = GlassIslandTransition.matched;
    _spacing = 24;
    _grown = 3;
  });

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'GlassIsland',
    summary:
        'Glass that morphs by id: in a GlassContainer an island grows out of '
        'its neighbour, flies to a new place and runs back.',
    ground: BenchGround.coast,
    stageHeight: 250,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 84,
      height: 40,
      child: CustomPaint(
        painter: _IslandPicture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => switch (level) {
      _Level.ios => FittedBox(fit: BoxFit.scaleDown, child: _growth()),
      _Level.parts => FittedBox(
        fit: BoxFit.scaleDown,
        child: WaterIsland(variant: _law.variant),
      ),
    },
    knobs: [
      BenchChoice<_Law>(
        'How islands join and leave',
        value: _law,
        options: {for (final law in _Law.values) law: law.title},
        onChanged: (law) => setState(() => _law = law),
      ),
      BenchChoice<GlassIslandTransition>(
        'An island that comes or goes alone',
        value: _transition,
        options: const {
          GlassIslandTransition.matched: 'Matched',
          GlassIslandTransition.materialize: 'Materialize',
          GlassIslandTransition.identity: 'Cut',
        },
        onChanged: (transition) => setState(() => _transition = transition),
      ),
      BenchAmount(
        'Spacing',
        value: _spacing,
        max: 40,
        shows: (spacing) => '${spacing.round()} pt',
        onChanged: (spacing) => setState(() => _spacing = spacing),
      ),
    ],
    notes: const [
      BenchNote(
        'The knobs reach the whole page',
        'They hold for every container below as well. Bouncy is a '
            "GlassContainerVariant of the app's own: a slower spring that "
            'overshoots, and a longer hold.',
        icon: CupertinoIcons.slider_horizontal_3,
      ),
    ],
    uses: [
      _flight(),
      _union(),
      _tints(),
      _pair(),
      _kinds(),
      _tie(),
      _areas(),
      _fromOutside(),
    ],
  );
}

class const _IslandPicture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.6);
    final middle = size.height / 2;
    switch (level) {
      case _Level.ios:
        for (final x in const [14.0, 42.0, 70.0]) {
          canvas.drawCircle(Offset(x, middle), 11, paint);
        }
      case _Level.parts:
        canvas
          ..drawCircle(Offset(10, middle), 9, paint)
          ..drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(42, middle),
                width: 38,
                height: 22,
              ),
              const Radius.circular(11),
            ),
            paint,
          )
          ..drawCircle(Offset(74, middle), 9, paint);
    }
  }

  @override
  bool shouldRepaint(_IslandPicture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
