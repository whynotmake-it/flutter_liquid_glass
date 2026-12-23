---
title: Greenhouse
---

# Greenhouse

One screen of the example app where a leaf, a pour and a sky are controls, made from the same parts as the stock ones.

*Recording: A finger holds a blue button and water rises in a glass leaf over a photo of flowers. A tap on the light pill grows it into a card while the other two pills gather beside it. The switch in the card has a sky for a track, and turning it off takes the whole page into night.*

Greenhouse is a screen of the package's example app: a flower bed and what it needs today. Nothing
on it looks like a settings page, and no control on it was written from the ground up. This page
says where each piece starts.

To try it, run `flutter run -t lib/gallery_main.dart` in `packages/apple_liquid_glass/example` and
open the Greenhouse card at the top.

## How it is built

### A gauge in the shape of its subject

The water gauge is a leaf because the number is about a plant. `GlassSurface.outline` takes a border,
and `GlassPathBorder` makes one of any path. The glass bends and lights the edge of the leaf as it
does a capsule's, and cuts what is inside to the same edge. The water and the veins are one painter
that repaints on a `MotionValue`:

`example/lib/greenhouse/leaf_gauge.dart`

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// The outline of a leaf that fills [size], its tip up and to the right.
Path leafPath(Size size) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * 0.90, h * 0.02)
    ..cubicTo(w * 1.04, h * 0.30, w * 1.02, h * 0.72, w * 0.66, h * 0.90)
    ..cubicTo(w * 0.50, h * 0.98, w * 0.32, h * 0.97, w * 0.20, h * 0.88)
    ..cubicTo(w * 0.14, h * 0.92, w * 0.10, h * 0.96, w * 0.07, h * 0.99)
    ..cubicTo(w * 0.04, h * 1.00, w * 0.01, h * 0.98, w * 0.02, h * 0.95)
    ..cubicTo(w * 0.04, h * 0.91, w * 0.08, h * 0.86, w * 0.12, h * 0.81)
    ..cubicTo(w * -0.08, h * 0.60, w * 0.00, h * 0.34, w * 0.26, h * 0.20)
    ..cubicTo(w * 0.46, h * 0.09, w * 0.74, h * 0.12, w * 0.90, h * 0.02)
    ..close();
}

/// A gauge of glass in a leaf's outline, with water standing in it as high as
/// [level].
///
/// The glass is a `GlassSurface` with the leaf for its `outline`: liquid
/// glass bends and lights it as it does a capsule. The water and the veins are
/// painted inside, cut to the outline by the surface.
class const LeafGauge({
  /// How full the leaf is, 0 to 1.
  required final MotionValue<double> level,
  required final Size size,
  required final Widget child,
  final Glass glass = const Glass.clear(),
  super.key,
}) extends StatelessWidget {
  static const water = Color(0xFF1E9BF0);

  @override
  Widget build(BuildContext context) => GlassSurface(
    outline: const GlassPathBorder(leafPath),
    glass: glass,
    child: SizedBox.fromSize(
      size: size,
      child: CustomPaint(
        painter: _LeafPainter(level),
        child: Center(child: child),
      ),
    ),
  );
}

class _LeafPainter(final MotionValue<double> level) extends CustomPainter {
  this : super(repaint: level);

  @override
  void paint(Canvas canvas, Size size) {
    _paintWater(canvas, size);
    _paintVeins(canvas, size);
  }

  void _paintWater(Canvas canvas, Size size) {
    final full = level.value;
    if (full <= 0.001) return;
    final top = size.height * (1 - full * 0.92);
    final swell = math.min(3 + level.velocity.abs() * 16, 12);
    for (final (shift, alpha) in const [(1.9, 0.35), (0.0, 0.6)]) {
      final edge = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 4; x += 4) {
        edge.lineTo(
          x,
          top + swell * math.sin(x / 34 + full * 18 + shift) * (1 - shift / 4),
        );
      }
      edge
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        edge,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  LeafGauge.water.withValues(alpha: alpha),
                  const Color(0xFF0B5FC4).withValues(alpha: alpha + 0.2),
                ],
              ).createShader(
                Rect.fromLTRB(0, top, size.width, size.height),
              ),
      );
    }
  }

  void _paintVeins(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x40FFFFFF);
    final rib = Path()
      ..moveTo(w * 0.16, h * 0.84)
      ..cubicTo(w * 0.34, h * 0.62, w * 0.58, h * 0.36, w * 0.84, h * 0.11);
    canvas.drawPath(rib, paint);
    final along = rib.computeMetrics().first;
    for (final at in const [0.22, 0.40, 0.58, 0.75]) {
      final tangent = along.getTangentForOffset(along.length * at)!;
      final reach = w * 0.34 * (1 - (at - 0.42).abs());
      for (final side in const [-0.75, 0.75]) {
        final way = Offset.fromDirection(-tangent.angle + side);
        final end = tangent.position + way * reach;
        final bend =
            tangent.position +
            way * (reach * 0.5) +
            tangent.vector * (reach * 0.16);
        canvas.drawPath(
          Path()
            ..moveTo(tangent.position.dx, tangent.position.dy)
            ..quadraticBezierTo(bend.dx, bend.dy, end.dx, end.dy),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => level != oldDelegate.level;
}
```

`level.velocity` sets the height of the waves. Water that rises fast is rough, and it calms down as
the spring comes to rest.

### Holding is an animation you can stop

Hold the button and the water rises at an even pace. Let go and it stays where it is. Under the
finger runs one linear animation to full, and the release springs to the value it had reached:

```dart
void pour({required bool held}) {
  if (held) {
    withAnimation(
      TimingCurve.linear(duration: (1 - level.value) * 2.6),
      () => level.target = 1,
    );
  } else {
    withSpring(Spring.smooth, () => level.target = level.value);
  }
}
```

The button is a `RawGlassButton` that listens to its own `WidgetStatesController` for the hold. The
lift, the lean and the glow of a pressed button come with it. A key or a screen reader cannot hold,
so `onPressed` pours one glass instead:

`example/lib/greenhouse/pour_button.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A capsule of tinted glass that works for as long as a finger holds it:
/// [onHeld] hears the hold start and end.
///
/// The press is `RawGlassButton`'s, so the glass lifts, leans and glows as a
/// button's does. A key or a screen reader cannot hold, so it calls [onTap].
class const PourButton({
  required final ValueChanged<bool> onHeld,
  required final VoidCallback onTap,
  required final Color color,
  required final String semanticLabel,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<PourButton> createState() => _PourButtonState();
}

class _PourButtonState() extends State<PourButton> {
  final _states = WidgetStatesController();
  var _held = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  void _onStates() {
    final held = _states.value.contains(WidgetState.pressed);
    if (held == _held) return;
    _held = held;
    widget.onHeld(held);
  }

  @override
  Widget build(BuildContext context) => RawGlassButton(
    onPressed: widget.onTap,
    statesController: _states,
    semanticLabel: widget.semanticLabel,
    builder: (context, details) => GlassSurface.live(
      frame: details.body,
      states: details.statesListenable,
      glass: Glass.regular(tint: widget.color),
      child: SizedBox(
        height: 56,
        child: GlassButtonLabel(
          controlSize: GlassControlSize.large,
          foregroundColor: const Color(0xFFFFFFFF),
          child: details.label,
        ),
      ),
    ),
    child: widget.child,
  );
}
```

`onPressed` runs for a finger too, as it lifts and while the button still counts as pressed. The page
has to tell the two apart, or a hold would pour twice. Water on its way to full means a finger holds:

```dart
void pourAGlass() {
  if (level.target == 1 && level.value < 1) return;
  withSpring(
    Spring.smooth,
    () => level.target = (level.value + 0.15).clamp(0.0, 1.0),
  );
}
```

### Stock behavior, own picture

The daylight switch is a `GlassSwitch` whose style draws a [sky for a track](gallery/sky-track).
The air control is a `RawGlassSelector` with [tiles and a lens that takes the color of the mode
under it](gallery/mode-selector). Both keep the drag, the keys and the semantics of the control
they start from.

The slider and the stepper are stock. They only set a number, and people know them on sight.

### Three pills, one card

Light, heat and air are each a `GlassIsland` in one `GlassContainer`. A tap changes which one is
open, and a function gives every island its rectangle for that state. The container moves the glass
between the two layouts, and the pills that are not open gather beside the card:

```dart
void show(Care? care) =>
    withGlassContainerAnimation(() => setState(() => open = care));
```

The card for heat also tints its glass with the degrees, from blue over green and amber to red,
through `GlassIsland.glass`.

### Night changes the traits

Daylight off fades a dark gradient over the photo and turns the brightness of a
`GlassTraitsOverride` around the page. Every control reads its colors from there, so the bar, the
cards and the sheet that opens over them need no night version:

```dart
GlassTraitsOverride(
  data: GlassTraitsOverrideData(
    brightness: night ? Brightness.dark : Brightness.light,
  ),
  child: page,
)
```

### The whole screen

The page takes a few things from the example app: its photos (`Wallpaper`), its white text
(`PhotoText`), the buttons of its bar (`galleryItems`), and the sky track and the mode selector from
above. Put your own in place of the first three. It also needs a `GlassScope` and, for its toast, a
`GlassToaster` above the navigator, as in [Your first app](guide/first-app).

`example/lib/greenhouse/greenhouse_page.dart`

```dart
import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/gallery_bar.dart';
import 'package:apple_liquid_glass_example/greenhouse/leaf_gauge.dart';
import 'package:apple_liquid_glass_example/greenhouse/pour_button.dart';
import 'package:apple_liquid_glass_example/looks/mode_selector.dart';
import 'package:apple_liquid_glass_example/looks/sky_track.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A screen of an app that could be real, built from the package's public
/// pieces alone: a flower bed and what it needs today.
///
/// * The leaf is a `GlassSurface` of a path's outline, with water painted in
///   it on one motion value.
/// * Holding the button pours: one animation while the finger is down, a
///   spring from wherever it stopped.
/// * The pills are `GlassIsland`s in a `GlassContainer`: one grows into a card
///   and the others gather beside it, the glass flowing between the layouts.
/// * Night turns the photo dark and the traits with it, so every control
///   follows.
/// * The log opens out of its button's glass, and the plus grows into a menu.
class const GreenhousePage({super.key}) extends StatefulWidget {
  @override
  State<GreenhousePage> createState() => _GreenhousePageState();
}

enum _Care(final String title, final IconData icon) {
  light('Light', CupertinoIcons.sun_max_fill),
  heat('Heat', CupertinoIcons.thermometer),
  air('Air', CupertinoIcons.wind),
}

typedef _Entry = ({IconData icon, String title, String when});

class _GreenhousePageState() extends State<GreenhousePage> {
  static const _white = Color(0xFFFFFFFF);
  static const _fullPour = 2.6;
  static const _pot = 400;
  static const _pill = 52.0;
  static const _gap = 10.0;
  static const _card = _pill * 3 + _gap * 2;
  static const _breezes = [
    Mode(CupertinoIcons.moon_zzz_fill, 'Still', Color(0xFF5E5CE6)),
    Mode(CupertinoIcons.wind, 'Breeze', Color(0xFF30B0C7)),
    Mode(CupertinoIcons.tornado, 'Gust', Color(0xFF0A84FF)),
  ];

  final _level = MotionValue<double>(0.38);
  final _dusk = MotionValue<double>(0);
  late final _percent = MotionSelection(
    () => (_level.value.clamp(0.0, 1.0) * 100).round(),
  );
  // Of its own, since a finger moves it every frame: the slider alone
  // builds again, not the page.
  final _light = ValueNotifier(0.7);
  final _logSource = MotionSource();
  final _log = <_Entry>[
    (icon: CupertinoIcons.drop_fill, title: 'Watered 250 ml', when: 'Monday'),
    (icon: CupertinoIcons.scissors, title: 'Cut the tulips', when: 'Sunday'),
    (icon: CupertinoIcons.sparkles, title: 'First ranunculus', when: 'May 2'),
  ];

  _Care? _open;
  var _night = false;
  var _degrees = 21;
  var _breeze = 1;
  var _bed = 'South bed';
  var _before = 0.0;

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  void _pour(BuildContext context, {required bool held}) {
    if (held) {
      _before = _level.value;
      withAnimation(
        TimingCurve(
          duration: math.max(0.05, (1 - _before) * _fullPour),
          curve: Curves.linear,
        ),
        () => _level.target = 1,
      );
    } else {
      _settle(context, _level.value);
    }
  }

  void _settle(BuildContext context, double level) {
    withSpring(Spring.smooth, () => _level.target = level);
    final poured = ((level - _before) * _pot / 10).round() * 10;
    if (poured <= 0) return;
    unawaited(HapticFeedback.lightImpact());
    final entry = (
      icon: CupertinoIcons.drop_fill,
      title: 'Watered $poured ml',
      when: 'Just now',
    );
    final before = _before;
    setState(() => _log.insert(0, entry));
    showGlassToast(
      context: context,
      duration: const Duration(seconds: 3),
      builder: (context, toast) => GlassToast(
        title: Text('Poured $poured ml'),
        action: GlassButton.plain(
          onPressed: () {
            toast.dismiss();
            setState(() => _log.remove(entry));
            withSpring(Spring.smooth, () => _level.target = before);
          },
          child: const Text('Undo'),
        ),
      ),
    );
  }

  void _pourAGlass(BuildContext context) {
    if (_level.target == 1 && _level.value < 1) return;
    _before = _level.value;
    _settle(context, math.min(1, _before + 0.15));
  }

  void _turnNight(bool night) {
    setState(() => _night = night);
    withSpring(Spring.smooth, () => _dusk.target = night ? 1 : 0);
  }

  void _show(_Care? care) =>
      withGlassContainerAnimation(() => setState(() => _open = care));

  void _openLog(BuildContext context) => unawaited(
    showGlassSheet<void>(
      context: context,
      source: _logSource,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      showDragHandle: true,
      builder: (context) => GlassPageScaffold(
        navigationBar: const GlassNavigationBar(
          automaticallyImplyLeading: false,
          title: Text('Care log'),
        ),
        child: GlassContentScroll(
          child: ListView(
            controller: GlassSheet.scrollControllerOf(context),
            children: [
              GlassListSection(
                children: [
                  for (final entry in _log)
                    GlassListRow(
                      leading: Icon(entry.icon),
                      title: Text(entry.title),
                      detail: Text(entry.when),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light,
    child: GlassTraitsOverride(
      data: GlassTraitsOverrideData(
        brightness: _night ? Brightness.dark : Brightness.light,
      ),
      child: Builder(builder: _page),
    ),
  );

  Widget _page(BuildContext context) => GlassPageScaffold(
    backgroundColor: const Color(0xFF0B1A10),
    navigationBar: GlassNavigationBar(
      leading: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
      trailing: galleryItems(context),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Wallpaper.bloom.image, fit: BoxFit.cover),
        RepaintBoundary(child: CustomPaint(painter: _Dusk(_dusk))),
        SafeArea(
          minimum: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Expanded(child: _gauge()),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      _cares(),
                      const SizedBox(height: 14),
                      _actions(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _gauge() => LayoutBuilder(
    builder: (context, box) {
      final side = [
        box.maxWidth * 0.78,
        (box.maxHeight - 32) * 0.86,
        460.0,
      ].reduce(math.min);
      final width = math.max<double>(80, side);
      return Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            label: 'Water in the soil',
            child: LeafGauge(
              level: _level,
              size: Size(width, width * 1.08),
              child: FittedBox(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder(
                      valueListenable: _percent,
                      builder: (context, percent, _) => PhotoText(
                        '$percent%',
                        size: 54,
                        weight: FontWeight.w700,
                      ),
                    ),
                    PhotoText(_bed, size: 17, weight: FontWeight.w600),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _cares() => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth;
      final others = [
        for (final care in _Care.values)
          if (care != _open) care,
      ];
      final third = (width - _gap * 2) / 3;
      Rect placeOf(_Care care) => switch (_open) {
        null => Rect.fromLTWH(
          (third + _gap) * care.index,
          _card - _pill,
          third,
          _pill,
        ),
        final open when open == care => Rect.fromLTWH(
          0,
          0,
          width - _pill - _gap,
          _card,
        ),
        _ => Rect.fromLTWH(
          width - _pill,
          _card - _pill - (1 - others.indexOf(care)) * (_pill + _gap),
          _pill,
          _pill,
        ),
      };
      return SizedBox(
        height: _card,
        child: GlassContainer(
          spacing: _gap,
          child: Stack(
            children: [
              for (final care in _Care.values)
                Positioned.fromRect(
                  key: ValueKey(care),
                  rect: placeOf(care),
                  child: _island(care),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _island(_Care care) {
    final open = care == _open;
    return GlassIsland(
      id: care,
      shape: const LiquidRoundedSuperellipse(radius: _pill / 2),
      glass: Glass.regular(
        tint: care == _Care.heat && open ? _warmth(_degrees) : null,
      ),
      interactive: !open,
      child: open
          ? Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle(care),
                  Expanded(
                    child: switch (care) {
                      _Care.light => _lightCard(),
                      _Care.heat => _heatCard(),
                      _Care.air => _airCard(),
                    },
                  ),
                ],
              ),
            )
          : Semantics(
              button: true,
              label: '${care.title}, ${_reading(care)}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _show(care),
                child: ExcludeSemantics(
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(care.icon, size: 20),
                        if (_open == null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _reading(care),
                              maxLines: 1,
                              softWrap: false,
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  static Color _warmth(int degrees) => TweenSequence<Color?>([
    for (final (from, to, weight) in const [
      (Color(0x990A6CFF), Color(0x9928B070), 9.0),
      (Color(0x9928B070), Color(0x99E8A020), 4.0),
      (Color(0x99E8A020), Color(0x99F0502A), 5.0),
    ])
      TweenSequenceItem(
        tween: ColorTween(begin: from, end: to),
        weight: weight,
      ),
  ]).transform(((degrees - 12) / 18).clamp(0.0, 1.0))!;

  String _reading(_Care care) => switch (care) {
    _Care.light => '${(_light.value * 100).round()}%',
    _Care.heat => '$_degrees\u00b0',
    _Care.air => _breezes[_breeze].title,
  };

  Widget _cardTitle(_Care care) => Semantics(
    button: true,
    label: 'Close ${care.title}',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _show(null),
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(care.icon, size: 20),
            const SizedBox(width: 8),
            Text(
              care.title,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            const Icon(CupertinoIcons.chevron_down, size: 16),
          ],
        ),
      ),
    ),
  );

  Widget _lightCard() => Column(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              _night ? 'Lamps at night' : 'Daylight',
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 15),
            ),
          ),
          GlassSwitch(
            value: !_night,
            semanticLabel: 'Daylight',
            style: GlassSwitchStyle(
              builder: (context, details) => Stack(
                children: [
                  Positioned.fill(child: SkyTrack(details: details)),
                  GlassSwitchThumb(details: details),
                ],
              ),
            ),
            onChanged: (day) => _turnNight(!day),
          ),
        ],
      ),
      ValueListenableBuilder(
        valueListenable: _light,
        builder: (context, light, _) => GlassSlider(
          value: light,
          semanticLabel: 'Brightness',
          minimumValueLabel: const Icon(CupertinoIcons.sun_min_fill, size: 18),
          maximumValueLabel: const Icon(CupertinoIcons.sun_max_fill, size: 20),
          onChanged: (light) => _light.value = light,
        ),
      ),
    ],
  );

  Widget _heatCard() => Row(
    children: [
      Expanded(
        child: Text(
          _reading(_Care.heat),
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.5,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
      GlassStepper(
        value: _degrees.toDouble(),
        min: 12,
        max: 30,
        semanticLabel: 'Degrees',
        onChanged: (degrees) => setState(() => _degrees = degrees.round()),
      ),
    ],
  );

  Widget _airCard() => Center(
    child: ModeSelector(
      modes: _breezes,
      selected: _breeze,
      semanticLabel: 'Air',
      onChanged: (breeze) => setState(() => _breeze = breeze),
    ),
  );

  Widget _actions(BuildContext context) => Row(
    children: [
      GlassZoomSource(
        source: _logSource,
        child: _round(
          CupertinoIcons.list_bullet,
          label: 'Care log',
          onPressed: () => _openLog(context),
        ),
      ),
      const SizedBox(width: _gap),
      Expanded(
        child: PourButton(
          color: LeafGauge.water,
          semanticLabel: 'Water',
          onHeld: (held) => _pour(context, held: held),
          onTap: () => _pourAGlass(context),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.drop_fill, color: _white, size: 20),
              SizedBox(width: 8),
              Flexible(child: Text('Hold to water', maxLines: 1)),
            ],
          ),
        ),
      ),
      const SizedBox(width: _gap),
      GlassMenuAnchor(
        menuChildren: [
          GlassMenuItem(
            title: 'Add a photo',
            icon: const Icon(CupertinoIcons.camera),
            onPressed: () {},
          ),
          GlassMenuItem(
            title: 'Remind me',
            icon: const Icon(CupertinoIcons.bell),
            onPressed: () {},
          ),
          GlassSubmenu(
            title: 'Move to',
            icon: const Icon(CupertinoIcons.arrow_right_arrow_left),
            children: [
              for (final bed in const ['South bed', 'Window sill', 'Balcony'])
                GlassMenuItem(
                  title: bed,
                  state: bed == _bed
                      ? GlassMenuItemState.on
                      : GlassMenuItemState.off,
                  onPressed: () => setState(() => _bed = bed),
                ),
            ],
          ),
        ],
        builder: (context, controller, child) => _round(
          CupertinoIcons.plus,
          label: 'More',
          onPressed: controller.open,
        ),
      ),
    ],
  );

  Widget _round(
    IconData icon, {
    required String label,
    required VoidCallback onPressed,
  }) => GlassButton(
    onPressed: onPressed,
    semanticLabel: label,
    style: GlassButton.styleFrom(
      shape: const LiquidOval(),
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(56),
      iconSize: 24,
    ),
    child: Icon(icon),
  );
}

class _Dusk(final MotionValue<double> dusk) extends CustomPainter {
  this : super(repaint: dusk);

  @override
  void paint(Canvas canvas, Size size) {
    final dark = dusk.value.clamp(0.0, 1.0);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0x59000000), const Color(0xD9050A24), dark)!,
            Color.lerp(const Color(0x00000000), const Color(0xA6101A48), dark)!,
          ],
          stops: const [0, 0.45],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_Dusk oldDelegate) => dusk != oldDelegate.dusk;
}
```

## Take it further

- Pick the one number of your screen and draw its gauge in the shape of what it counts.
- Start each control from its style, and go down to the raw one only when the style runs out:
  [customization](guide/customization) shows the levels.
- Look through the other looks of your own in the [gallery](https://tembeon.github.io/flutter_liquid_glass/gallery/).

The widgets of this page: [outlines](glass/outlines), [raw controls](widgets/raw),
[switch](widgets/switch), [containers and islands](glass/containers),
[MotionValue](motion/values), [traits](guide/traits), [sheet](widgets/sheet) and
[toast](widgets/toast).
