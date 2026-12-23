import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/greenhouse/leaf_gauge.dart';
import 'package:apple_liquid_glass_example/looks/pulled_drop.dart';
import 'package:apple_liquid_glass_example/scenes/lava_page.dart';
import 'package:apple_liquid_glass_example/scenes/lens_page.dart';
import 'package:apple_liquid_glass_example/scenes/pads_page.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// The material itself on the bench: glass under any widget, in any shape.
class const SurfacePage({super.key}) extends StatefulWidget {
  /// Pages built from surfaces alone, with no control of the package.
  static const toys = <(IconData, Color, String, String, Widget Function())>[
    (
      CupertinoIcons.flame_fill,
      Color(0xFFFF375F),
      'Lava',
      'GlassSurface.live in one GlassGroup',
      LavaPage.new,
    ),
    (
      CupertinoIcons.square_grid_3x2_fill,
      Color(0xFF5E5CE6),
      'Pads',
      'Lift, glow and tint on a spring a finger',
      PadsPage.new,
    ),
    (
      CupertinoIcons.search,
      GlassColors.systemGray,
      'Lens',
      'What glass does to the page under it',
      LensPage.new,
    ),
  ];

  @override
  State<SurfacePage> createState() => _SurfacePageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  still('Still', 'GlassSurface: any widget on glass, with a shape and a tint.'),
  live(
    'Live',
    'GlassSurface.live: the frame of the small drop is a spring under your '
        'finger, and nothing rebuilds.',
  ),
  path(
    'Any path',
    'GlassSurface with an outline: the glass bends and lights along a leaf. '
        'Tap it to pour.',
  ),
}

enum _Outline(final String title, final LiquidShape shape) {
  capsule('Capsule', LiquidRoundedSuperellipse.capsule),
  squircle('Squircle', LiquidRoundedSuperellipse(radius: 34)),
  rounded('Rounded', LiquidRoundedRectangle(radius: 22)),
  oval('Oval', LiquidOval()),
}

enum _Tint(final String title, final Color? color) {
  none('None', null),
  mint('Mint', Color(0x8C1FB58F)),
  coral('Coral', Color(0x8CFF6B5E)),
  ink('Ink', Color(0x8C2B2F4A)),
}

class _SurfacePageState() extends State<SurfacePage> {
  static const _touching = 6.0;
  static const _apart = 34.0;

  var _clear = false;
  var _outline = _Outline.squircle;
  var _tint = _Tint.none;
  var _fuses = true;
  var _gap = _apart;
  final _water = MotionValue(0.35);

  Glass get _glass => _clear
      ? Glass.clear(tint: _tint.color)
      : Glass.regular(tint: _tint.color);

  void _reset() => setState(() {
    _clear = false;
    _outline = _Outline.squircle;
    _tint = _Tint.none;
    _fuses = true;
    _gap = _apart;
    _water.target = 0.35;
  });

  void _pour() => withSpring(
    Spring.smooth,
    () => _water.target = _water.target > 0.9 ? 0.1 : _water.target + 0.3,
  );

  Widget _still() => GlassGroup(
    merge: _fuses ? const GlassMerge.spacing(30) : const GlassMerge.none(),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassSurface(
          shape: _outline.shape,
          glass: _glass,
          child: const SizedBox(
            width: 150,
            height: 96,
            child: Center(
              child: PhotoText('Glass', size: 20, weight: FontWeight.w600),
            ),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          width: _gap,
        ),
        GlassSurface(
          shape: const LiquidOval(),
          glass: _glass,
          child: const SizedBox.square(
            dimension: 64,
            child: Icon(
              CupertinoIcons.drop_fill,
              color: Color(0xFFFFFFFF),
              size: 24,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _leaf() => Semantics(
    button: true,
    label: 'Pour into the leaf',
    child: GestureDetector(
      onTap: _pour,
      child: LeafGauge(
        level: _water,
        glass: _glass,
        size: const Size(176, 160),
        child: const SizedBox.shrink(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'GlassSurface',
    summary:
        'A piece of the material under any widget: what every control of the '
        'package is made of.',
    ground: BenchGround.coast,
    stageHeight: 210,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 84,
      height: 48,
      child: CustomPaint(
        painter: _SurfacePicture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => switch (level) {
      _Level.still => _still(),
      _Level.live => PulledDrop(glass: _glass, fuses: _fuses),
      _Level.path => _leaf(),
    },
    knobs: [
      BenchChoice<bool>(
        'Glass',
        value: _clear,
        options: const {false: 'Regular', true: 'Clear'},
        onChanged: (clear) => setState(() => _clear = clear),
      ),
      BenchChoice<_Tint>(
        'Tint',
        value: _tint,
        options: {for (final tint in _Tint.values) tint: tint.title},
        onChanged: (tint) => setState(() => _tint = tint),
      ),
      BenchChoice<_Outline>(
        'Shape',
        value: _outline,
        options: {for (final shape in _Outline.values) shape: shape.title},
        onChanged: (outline) => setState(() => _outline = outline),
      ),
      BenchAmount(
        'Gap',
        value: _gap,
        max: 60,
        shows: (gap) => '${gap.round()} pt',
        onChanged: (gap) => setState(() => _gap = gap),
      ),
      BenchToggle(
        'Fuse',
        icon: CupertinoIcons.link,
        semanticLabel: 'The two fuse',
        value: _fuses,
        onChanged: (on) => setState(() => _fuses = on),
      ),
    ],
    notes: [
      BenchNote(
        'Close glass runs together',
        'Surfaces of one GlassGroup draw a neck between them once they stand '
            'closer than its merge spacing, 30 points here.',
        icon: CupertinoIcons.link,
        action: _gap > _touching ? 'Bring them together' : 'Part them',
        onAction: () => setState(() {
          _fuses = true;
          _gap = _gap > _touching ? _touching : _apart;
        }),
      ),
      const BenchNote(
        'The content is yours',
        'A surface draws under its child and cuts it to its shape; the '
            'child lays out as it would anywhere.',
        icon: CupertinoIcons.square_stack_3d_up,
      ),
    ],
    uses: [
      BenchUse(
        'Built from surfaces alone',
        'Three toys with no control of the package in them: drops with '
            'physics that fuse, pads that take every finger at once, and '
            'a lens to drag over a page.',
        flush: true,
        child: GlassListSection(
          children: [
            for (final (icon, color, title, note, page) in SurfacePage.toys)
              GlassListRow(
                leading: SettingsIcon(icon: icon, color: color),
                title: Text(title),
                subtitle: Text(note),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () => GlassTabStack.of(
                  this.context,
                ).push(GlassPage(title: title, child: page())),
              ),
          ],
        ),
      ),
    ],
  );
}

class const _SurfacePicture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.6);
    final middle = size.height / 2;
    switch (level) {
      case _Level.still:
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(4, middle - 15, 46, 30),
              const Radius.circular(11),
            ),
            paint,
          )
          ..drawCircle(Offset(68, middle), 11, paint);
      case _Level.live:
        canvas.drawPath(
          Path()
            ..addOval(Rect.fromCircle(center: Offset(26, middle), radius: 19))
            ..addOval(Rect.fromCircle(center: Offset(66, middle), radius: 11))
            ..addPath(
              Path()
                ..moveTo(38, middle - 14)
                ..quadraticBezierTo(50, middle - 2, 62, middle - 10)
                ..lineTo(62, middle + 10)
                ..quadraticBezierTo(50, middle + 2, 38, middle + 14)
                ..close(),
              Offset.zero,
            ),
          paint,
        );
      case _Level.path:
        canvas.drawPath(
          leafPath(const Size(50, 46)).shift(const Offset(17, 1)),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_SurfacePicture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
