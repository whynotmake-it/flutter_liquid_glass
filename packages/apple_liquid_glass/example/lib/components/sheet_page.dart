import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/pond_sheet.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A glass sheet on the bench, over the bench's own.
class const SheetPage({super.key}) extends StatefulWidget {
  @override
  State<SheetPage> createState() => _SheetPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'showGlassSheet, as it ships.'),
  style(
    'Style',
    'GlassSheetStyle: a fill, a handle and corners of 20 points. The fill '
        'shows as the sheet docks at its large detent.',
  ),
  parts(
    'Parts',
    'backgroundBuilder and dragHandleBuilder: water at the foot that runs as '
        'you drag, and a leaf for a handle.',
  ),
  motion(
    'Motion',
    'GlassSheetMotionStyle: springs of your own, slower and looser than '
        "iOS's.",
  ),
}

enum _Detents() {
  bar,
  medium,
  both,
  fitted,
}

class _SheetPageState() extends State<SheetPage> {
  var _detents = _Detents.both;
  var _handle = true;
  var _undimmed = true;
  var _dismissible = true;
  var _search = false;
  var _scales = true;
  var _open = false;
  final _sheet = GlassSheetController();
  final _plantSearch = GlassSearchController();
  final _greenhouse = MotionSource();
  final _conservatory = MotionSource();
  final _watering = MotionSource();

  static GlassSheetStyle? _styleOf(_Level level) => switch (level) {
    _Level.ios => null,
    _Level.style => const GlassSheetStyle(
      backgroundColor: GlassDynamicColor.withBrightness(
        color: Color(0xFFE8F6EF),
        darkColor: Color(0xFF12342A),
      ),
      dragHandleColor: Color(0xFF1FB58F),
      cornerRadius: 20,
    ),
    _Level.parts => pondSheet,
    _Level.motion => const GlassSheetStyle(
      motion: GlassSheetMotionStyle(
        spring: Spring.response(0.7, dampingRatio: 0.55),
        flingSpring: Spring.response(0.7, dampingRatio: 0.55),
      ),
    ),
  };

  @override
  void dispose() {
    _sheet.dispose();
    _plantSearch.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _detents = _Detents.both;
    _handle = true;
    _undimmed = true;
    _dismissible = true;
    _search = false;
    _scales = true;
  });

  Future<void> _show(_Level level) async {
    if (_open) return;
    setState(() => _open = true);
    await _present(level);
    if (mounted) setState(() => _open = false);
  }

  Future<void> _present(_Level level) => showGlassSheet<void>(
    context: context,
    controller: _sheet,
    detents: switch (_detents) {
      _Detents.bar => const [
        GlassSheetDetent.height(70),
        GlassSheetDetent.medium,
        GlassSheetDetent.large,
      ],
      _Detents.medium => const [GlassSheetDetent.medium],
      _Detents.both => const [GlassSheetDetent.medium, GlassSheetDetent.large],
      _Detents.fitted => const [GlassSheetDetent.fitted],
    },
    largestUndimmedDetent: _undimmed && _detents != _Detents.fitted
        ? GlassSheetDetent.medium
        : null,
    showDragHandle: _handle,
    isDismissible: _dismissible,
    scalesOnTouch: _scales,
    style: _styleOf(level),
    builder: (context) => switch ((_detents, _search)) {
      (_Detents.fitted, _) => const _Note(),
      (_, true) => GlassPageScaffold(
        toolbar: GlassToolbar(
          items: [
            GlassBarItem.search(
              controller: _plantSearch,
              field: GlassSearchField(
                controller: _plantSearch,
                placeholder: 'Search plants',
              ),
            ),
          ],
        ),
        child: const _Plants(),
      ),
      _ => const _Plants(),
    },
  );

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'showGlassSheet',
    summary:
        'A sheet that rests at detents, follows the finger between them, and '
        'hands a scroll over to its list once it stands at the top one.',
    ground: BenchGround.coast,
    stageHeight: 150,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 56,
      height: 50,
      child: CustomPaint(
        painter: _Picture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => ListenableBuilder(
      listenable: _sheet,
      builder: (context, _) {
        final atMedium =
            !_sheet.isAttached || _sheet.detent == GlassSheetDetent.medium;
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassButton.prominent(
                onPressed: () => unawaited(_show(level)),
                child: const Text('Open the sheet'),
              ),
              if (_open && _undimmed && _detents == _Detents.both && atMedium)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: GlassButton(
                    onPressed: () => _sheet.animateTo(GlassSheetDetent.large),
                    child: const Text('Raise it from here'),
                  ),
                ),
            ],
          ),
        );
      },
    ),
    knobs: [
      BenchChoice<_Detents>(
        'Detents',
        value: _detents,
        options: const {
          _Detents.bar: 'Bar',
          _Detents.medium: 'Medium',
          _Detents.both: 'Both',
          _Detents.fitted: 'Fitted',
        },
        onChanged: (detents) => setState(() => _detents = detents),
      ),
      BenchToggle(
        'Handle',
        icon: CupertinoIcons.minus,
        semanticLabel: 'Drag handle',
        value: _handle,
        onChanged: (on) => setState(() => _handle = on),
      ),
      BenchToggle(
        'Page live',
        icon: CupertinoIcons.hand_point_right,
        semanticLabel: 'Page stays live at medium',
        value: _undimmed,
        onChanged: (on) => setState(() => _undimmed = on),
      ),
      BenchToggle(
        'Swipe away',
        icon: CupertinoIcons.arrow_down,
        semanticLabel: 'A swipe down dismisses it',
        value: _dismissible,
        onChanged: (on) => setState(() => _dismissible = on),
      ),
      BenchToggle(
        'Search',
        icon: CupertinoIcons.search,
        semanticLabel: 'Search at the bottom',
        value: _search,
        onChanged: (on) => setState(() => _search = on),
      ),
      BenchToggle(
        'Swells',
        icon: CupertinoIcons.arrow_up_left_arrow_down_right,
        semanticLabel: 'Swells under a finger',
        value: _scales,
        onChanged: (on) => setState(() => _scales = on),
      ),
    ],
    notes: const [
      BenchNote(
        'The panel is one too',
        'The Customize panel you read this in is a GlassSheet with three '
            'detents and a page under it that stays live.',
        icon: CupertinoIcons.rectangle_dock,
      ),
    ],
    uses: [
      BenchUse(
        'Over the whole screen',
        'showGlassFullScreen slides a page up over everything, bars and '
            'tabs included; no swipe sends it back, its own button does.',
        child: Stage(
          height: 110,
          child: Center(
            child: GlassButton(
              onPressed: () => unawaited(
                showGlassFullScreen<void>(
                  context: context,
                  builder: (context) => GlassPageScaffold(
                    navigationBar: GlassNavigationBar(
                      title: const Text('Greenhouse'),
                      trailing: [
                        GlassBarItem(
                          icon: const Icon(CupertinoIcons.xmark),
                          semanticLabel: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    child: const _Plants(inSheet: false),
                  ),
                ),
              ),
              child: const Text('Cover the screen'),
            ),
          ),
        ),
      ),
      BenchUse(
        'Out of what was tapped',
        'Given a source, the sheet grows out of the card it was opened from '
            'and shrinks back into it, as a zoom transition does.',
        child: Stage(
          height: 150,
          child: Center(
            child: Semantics(
              button: true,
              label: 'Open the greenhouse',
              child: GestureDetector(
                onTap: () => unawaited(
                  showGlassSheet<void>(
                    context: context,
                    source: _greenhouse,
                    detents: const [
                      GlassSheetDetent.medium,
                      GlassSheetDetent.large,
                    ],
                    showDragHandle: true,
                    builder: (context) => const _Plants(),
                  ),
                ),
                child: GlassZoomSource(
                  source: _greenhouse,
                  borderRadius: BorderRadius.circular(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 160,
                      height: 110,
                      child: Image(
                        image: Wallpaper.bloom.image,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      BenchUse(
        "Out of a button's glass",
        "Given a glass button as its source, the sheet's glass grows out of "
            "the button's, the two fused into one body while the button's "
            'glass drifts into the sheet, and flows back into the button.',
        child: Stage(
          height: 110,
          child: Center(
            child: GlassZoomSource(
              source: _watering,
              child: GlassButton(
                semanticLabel: 'Watering',
                onPressed: () => unawaited(
                  showGlassSheet<void>(
                    context: context,
                    source: _watering,
                    detents: const [
                      GlassSheetDetent.medium,
                      GlassSheetDetent.large,
                    ],
                    builder: (context) => const _Plants(),
                  ),
                ),
                child: const Icon(CupertinoIcons.drop_fill),
              ),
            ),
          ),
        ),
      ),
      BenchUse(
        'A whole screen out of what was tapped',
        'Given a source, the full-screen page grows out of the card and '
            'zooms back into it; a drag down, a pan from the leading edge or '
            'a pinch shrinks it and lets it go into the card.',
        child: Stage(
          height: 150,
          child: Center(
            child: Semantics(
              button: true,
              label: 'Open the conservatory',
              child: GestureDetector(
                onTap: () => unawaited(
                  showGlassFullScreen<void>(
                    context: context,
                    source: _conservatory,
                    builder: (context) => GlassPageScaffold(
                      navigationBar: GlassNavigationBar(
                        title: const Text('Conservatory'),
                        trailing: [
                          GlassBarItem(
                            icon: const Icon(CupertinoIcons.xmark),
                            semanticLabel: 'Close',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      child: const _Plants(inSheet: false),
                    ),
                  ),
                ),
                child: GlassZoomSource(
                  source: _conservatory,
                  borderRadius: BorderRadius.circular(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 160,
                      height: 110,
                      child: Image(
                        image: Wallpaper.coast.image,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class const _Plants({final bool inSheet = true}) extends StatelessWidget {
  static const _plants = [
    ('Monstera', 'Living room', CupertinoIcons.tree),
    ('Jade plant', 'Study', CupertinoIcons.circle_fill),
    ('Peace lily', 'Bedroom', CupertinoIcons.drop_fill),
    ('Boston fern', 'Bathroom', CupertinoIcons.cloud_fog_fill),
    ('Pothos', 'Kitchen', CupertinoIcons.tree),
    ('Snake plant', 'Hall', CupertinoIcons.arrow_up),
    ('Calathea', 'Living room', CupertinoIcons.tree),
    ('Fiddle-leaf fig', 'Study', CupertinoIcons.tree),
    ('String of pearls', 'Kitchen', CupertinoIcons.circle_grid_3x3_fill),
    ('Aloe', 'Balcony', CupertinoIcons.sun_max_fill),
    ('Rubber plant', 'Hall', CupertinoIcons.tree),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    controller: inSheet ? GlassSheet.scrollControllerOf(context) : null,
    primary: inSheet ? null : true,
    padding: const EdgeInsets.only(top: 24, bottom: 40),
    children: [
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: GlassDefaultTextStyle(
          role: GlassTextRole.title2,
          child: Text('Plants', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
      GlassListSection(
        children: [
          for (final (name, room, icon) in _plants)
            GlassListRow(
              leading: SettingsIcon(icon: icon, color: GlassColors.systemGreen),
              title: Text(name),
              subtitle: Text(room),
              accessories: const [GlassListAccessory.disclosureIndicator()],
              onPressed: () {},
            ),
        ],
      ),
      if (inSheet && Navigator.of(context).canPop())
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GlassButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ),
    ],
  );
}

class const _Note() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GlassDefaultTextStyle(
          role: GlassTextRole.title2,
          child: Text(
            'Watering day',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Four plants are thirsty today. The sheet is as tall as these '
          'lines and no taller.',
        ),
        const SizedBox(height: 18),
        GlassButton.prominent(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

class const _Picture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final top = size.height * (level == _Level.motion ? 0.3 : 0.4);
    final corner = Radius.circular(level == _Level.style ? 5 : 12);
    final sheet = RRect.fromRectAndCorners(
      Rect.fromLTRB(4, top, size.width - 4, size.height - 3),
      topLeft: corner,
      topRight: corner,
      bottomLeft: corner,
      bottomRight: corner,
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(12)),
        Paint()..color = color.withValues(alpha: 0.16),
      )
      ..drawRRect(
        sheet,
        Paint()
          ..color = level == _Level.style
              ? const Color(0x801FB58F)
              : color.withValues(alpha: 0.4),
      );
    if (level == _Level.parts) {
      canvas
        ..save()
        ..clipRRect(sheet)
        ..drawRect(
          Rect.fromLTRB(0, size.height - 16, size.width, size.height),
          Paint()..color = const Color(0xFF1E9BF0),
        )
        ..restore();
    }
    if (level == _Level.motion) {
      canvas.drawRRect(
        sheet.shift(const Offset(0, -6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = color.withValues(alpha: 0.5),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, top + 5),
          width: 14,
          height: 3,
        ),
        const Radius.circular(1.5),
      ),
      Paint()..color = level == _Level.parts ? const Color(0xFF2FA866) : color,
    );
  }

  @override
  bool shouldRepaint(_Picture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
