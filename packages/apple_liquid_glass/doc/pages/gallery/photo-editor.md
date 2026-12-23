---
title: Photo editor
---

# Photo editor

A photo, four adjustments on one ruler, and a glass lens you drag over the picture to see how it was.

*Recording: A finger pulls a ruler in a glass panel and the photo of a coast behind it turns warm. A round clear lens, dragged over the picture, shows it as it was before the edit.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

const _white = Color(0xFFFFFFFF);
const _amber = Color(0xFFFFC92E);

enum Adjustment(final String title) {
  exposure('Exposure'),
  contrast('Contrast'),
  color('Color'),
  warmth('Warmth'),
}

/// The amount of each adjustment, from -1 to 1.
class Edit() extends ChangeNotifier {
  final _amounts = {for (final one in Adjustment.values) one: 0.0}
    ..[Adjustment.color] = 0.7
    ..[Adjustment.contrast] = 0.3;

  double operator [](Adjustment one) => _amounts[one]!;
  void operator []=(Adjustment one, double amount) {
    _amounts[one] = amount;
    notifyListeners();
  }

  /// All four as one matrix over the photo.
  ColorFilter get filter {
    final gain = 1 + 0.5 * this[Adjustment.exposure];
    final contrast = 1 + 0.5 * this[Adjustment.contrast];
    final color = 1 + this[Adjustment.color];
    final warmth = 0.22 * this[Adjustment.warmth];
    List<double> row(int channel, double tilt) {
      const luma = [0.2126, 0.7152, 0.0722];
      final scale = gain * contrast * (1 + tilt);
      return [
        for (var i = 0; i < 3; i++)
          scale * (luma[i] * (1 - color) + (i == channel ? color : 0)),
        0,
        128 * (1 - contrast),
      ];
    }

    return ColorFilter.matrix([
      ...row(0, warmth),
      ...row(1, 0),
      ...row(2, -warmth),
      ...[0, 0, 0, 1, 0],
    ]);
  }

}

class const PhotoEditor({super.key}) extends StatefulWidget {
  @override
  State<PhotoEditor> createState() => _PhotoEditorState();
}

class _PhotoEditorState() extends State<PhotoEditor> {
  final _edit = Edit();
  final _lens = MotionValue<Offset>(const Offset(230, 240));
  var _adjustment = Adjustment.warmth;
  var _compares = true;

  @override
  void dispose() {
    _edit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: GlassPageScaffold(
      backgroundColor: const Color(0xFF000000),
      navigationBar: GlassNavigationBar(
        leading: [GlassBarItem(label: const Text('Cancel'), onPressed: () {})],
        trailing: [
          GlassBarItem(
            icon: Icon(
              _compares ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
            ),
            semanticLabel: _compares
                ? 'Hide the original'
                : 'Show the original',
            onPressed: () => setState(() => _compares = !_compares),
          ),
          const GlassBarSpacer(),
          GlassBarItem.prominent(
            icon: const Icon(CupertinoIcons.checkmark),
            semanticLabel: 'Done',
            tint: _amber,
            onPressed: () {},
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ListenableBuilder(
            listenable: _edit,
            builder: (context, photo) =>
                ColorFiltered(colorFilter: _edit.filter, child: photo),
            child: const _Picture(),
          ),
          if (_compares) _Before(at: _lens),
          Positioned(left: 10, right: 10, bottom: 24, child: _panel()),
        ],
      ),
    ),
  );

  Widget _panel() => GlassSurface(
    role: GlassRole.panel,
    glass: const Glass.regular(tint: Color(0x40000000)),
    shape: const LiquidRoundedSuperellipse(radius: 34),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        spacing: 12,
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassSegmentedControl<Adjustment>(
            semanticLabel: 'Adjustment',
            groupValue: _adjustment,
            onChanged: (one) => setState(() => _adjustment = one),
            segments: [
              for (final one in Adjustment.values)
                GlassSegment(value: one, label: Text(one.title)),
            ],
          ),
          ListenableBuilder(
            listenable: _edit,
            builder: (context, _) => Ruler(
              label: _adjustment.title,
              value: _edit[_adjustment],
              onChanged: (amount) => _edit[_adjustment] = amount,
            ),
          ),
        ],
      ),
    ),
  );
}

class const _Picture() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Image(image: Photo.coast.image, fit: BoxFit.cover);
}

/// The photo as it was, inside a clear lens that a finger drags.
class const _Before({required final MotionValue<Offset> at})
    extends StatelessWidget {
  static const _size = 148.0;
  static const _middle = Offset(_size / 2, _size / 2);

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ClipPath(clipper: _Hole(at), child: const _Picture()),
      Align(
        alignment: Alignment.topLeft,
        child: MotionTransition(
          offset: MotionSelection(() => at.value - _middle),
          child: GestureDetector(
            onPanUpdate: (drag) => at.target += drag.delta,
            child: const GlassSurface.interactive(
              shape: LiquidOval(),
              glass: Glass.clear(),
              child: SizedBox.square(
                dimension: _size,
                child: Align(
                  alignment: Alignment(0, 0.78),
                  child: Text(
                    'Before',
                    style: TextStyle(
                      color: _white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(blurRadius: 3), Shadow(blurRadius: 10)],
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

class _Hole(final MotionValue<Offset> at) extends CustomClipper<Path> {
  this : super(reclip: at);

  @override
  Path getClip(Size size) =>
      Path()
        ..addOval(Rect.fromCircle(center: at.value, radius: _Before._size / 2));

  @override
  bool shouldReclip(_Hole old) => old.at != at;
}

/// A dial from -100 to 100 whose scale runs under a needle that stands still.
class const Ruler({
  required final String label,
  required final double value,
  required final ValueChanged<double> onChanged,
  super.key,
}) extends StatelessWidget {
  static const _length = 640.0;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: ClipRect(
      child: SizedBox(
        height: 64,
        child: OverflowBox(
          maxWidth: _length,
          child: RawGlassSlider(
            value: value,
            min: -1,
            ticks: 41,
            onChanged: onChanged,
            showsThumb: false,
            metrics: GlassSliderMetrics.ios.copyWith(height: 64),
            semanticLabel: label,
            semanticFormatterCallback: (value) => '${(value * 100).round()}',
            builder: (context, details) => CustomPaint(
              painter: _Scale(details),
              child: Align(
                alignment: Alignment.topCenter,
                child: Text(
                  '${(value * 100).round()}',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: value == 0 ? _white : _amber,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Scale(final GlassSliderDetails details) extends CustomPainter {
  this : super(repaint: details.fill);

  @override
  void paint(Canvas canvas, Size size) {
    final track = details.track.value.rect!;
    final fill = details.fill.value.rect!;
    final thumb = details.metrics.thumbSize.width;
    final at = ((fill.width - thumb / 2) / (track.width - thumb)).clamp(0, 1);
    final held = track.height / details.metrics.pressedThumblessTrackHeight;
    final pen = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 40; i++) {
      final x = track.center.dx + (i / 40 - at) * size.width;
      final shown = 1 - ((x - size.width / 2).abs() / 170).clamp(0.0, 1.0);
      final major = i % 10 == 0;
      canvas.drawLine(
        Offset(x, 58),
        Offset(x, 58 - (major ? 20 : 12) * (0.6 + 0.4 * held)),
        pen
          ..color = _white.withValues(alpha: shown * (major ? 1 : 0.6))
          ..strokeWidth = major ? 2.2 : 1.4,
      );
    }
    canvas.drawLine(
      Offset(size.width / 2, 34),
      Offset(size.width / 2, 60),
      pen
        ..color = _amber
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Scale old) => old.details != details;
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

This is the whole app but for its picture: `Photo` holds this site's, so give
`_Picture` an image of your own. Open `PhotoEditor` as a page of an app that has a `GlassScope` above
its navigator, as in [Your first app](guide/first-app): without one, glass draws flat.

## How it is built

### The lens shows another picture

Glass bends what lies under it. So the photo as it was lies under the lens, clipped to the same
circle, and the clear glass on top gives it a rim and a thickness:

`website/demos/lib/demos/apps/photo_editor.dart`

```dart
/// The photo as it was, inside a clear lens that a finger drags.
class const _Before({required final MotionValue<Offset> at})
    extends StatelessWidget {
  static const _size = 148.0;
  static const _middle = Offset(_size / 2, _size / 2);

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ClipPath(clipper: _Hole(at), child: const _Picture()),
      Align(
        alignment: Alignment.topLeft,
        child: MotionTransition(
          offset: MotionSelection(() => at.value - _middle),
          child: GestureDetector(
            onPanUpdate: (drag) => at.target += drag.delta,
            child: const GlassSurface.interactive(
              shape: LiquidOval(),
              glass: Glass.clear(),
              child: SizedBox.square(
                dimension: _size,
                child: Align(
                  alignment: Alignment(0, 0.78),
                  child: Text(
                    'Before',
                    style: TextStyle(
                      color: _white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(blurRadius: 3), Shadow(blurRadius: 10)],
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

class _Hole(final MotionValue<Offset> at) extends CustomClipper<Path> {
  this : super(reclip: at);

  @override
  Path getClip(Size size) =>
      Path()
        ..addOval(Rect.fromCircle(center: at.value, radius: _Before._size / 2));

  @override
  bool shouldReclip(_Hole old) => old.at != at;
}
```

One `MotionValue` holds the middle of both. It moves the glass through a `MotionTransition` and the
hole through `CustomClipper`'s `reclip`, so a drag rebuilds nothing.

`GlassSurface.interactive` adds the touch: the lens grows a little under the finger and leans the way
it goes.

### The ruler is a slider

Under the ruler is a `RawGlassSlider`, wider than the screen and turned around by `Directionality`, so
the scale moves with the finger and larger numbers come in from the right:

`website/demos/lib/demos/apps/photo_editor.dart`

```dart
@override
Widget build(BuildContext context) => Directionality(
  textDirection: TextDirection.rtl,
  child: ClipRect(
    child: SizedBox(
      height: 64,
      child: OverflowBox(
        maxWidth: _length,
        child: RawGlassSlider(
          value: value,
          min: -1,
          ticks: 41,
          onChanged: onChanged,
          showsThumb: false,
          metrics: GlassSliderMetrics.ios.copyWith(height: 64),
          semanticLabel: label,
          semanticFormatterCallback: (value) => '${(value * 100).round()}',
          builder: (context, details) => CustomPaint(
            painter: _Scale(details),
            child: Align(
              alignment: Alignment.topCenter,
              child: Text(
                '${(value * 100).round()}',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: value == 0 ? _white : _amber,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);
```

`ticks` gives it 41 stops, one every 5, each with a haptic. The painter draws the scale around the
needle from `details.fill`, the part of the track up to the value, and lengthens its lines as the
slider's track grows under a finger. The fill ends under the middle of a thumb, drawn or not, so half
a thumb comes off each end first:

`website/demos/lib/demos/apps/photo_editor.dart`

```dart
class _Scale(final GlassSliderDetails details) extends CustomPainter {
  this : super(repaint: details.fill);

  @override
  void paint(Canvas canvas, Size size) {
    final track = details.track.value.rect!;
    final fill = details.fill.value.rect!;
    final thumb = details.metrics.thumbSize.width;
    final at = ((fill.width - thumb / 2) / (track.width - thumb)).clamp(0, 1);
    final held = track.height / details.metrics.pressedThumblessTrackHeight;
    final pen = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 40; i++) {
      final x = track.center.dx + (i / 40 - at) * size.width;
      final shown = 1 - ((x - size.width / 2).abs() / 170).clamp(0.0, 1.0);
      final major = i % 10 == 0;
      canvas.drawLine(
        Offset(x, 58),
        Offset(x, 58 - (major ? 20 : 12) * (0.6 + 0.4 * held)),
        pen
          ..color = _white.withValues(alpha: shown * (major ? 1 : 0.6))
          ..strokeWidth = major ? 2.2 : 1.4,
      );
    }
    canvas.drawLine(
      Offset(size.width / 2, 34),
      Offset(size.width / 2, 60),
      pen
        ..color = _amber
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Scale old) => old.details != details;
}
```

### Four amounts, one filter

Each adjustment could be a filter of its own, and each would cost a pass over the photo. All four are
linear, so one `ColorFilter.matrix` holds them:

`website/demos/lib/demos/apps/photo_editor.dart`

```dart
/// All four as one matrix over the photo.
ColorFilter get filter {
  final gain = 1 + 0.5 * this[Adjustment.exposure];
  final contrast = 1 + 0.5 * this[Adjustment.contrast];
  final color = 1 + this[Adjustment.color];
  final warmth = 0.22 * this[Adjustment.warmth];
  List<double> row(int channel, double tilt) {
    const luma = [0.2126, 0.7152, 0.0722];
    final scale = gain * contrast * (1 + tilt);
    return [
      for (var i = 0; i < 3; i++)
        scale * (luma[i] * (1 - color) + (i == channel ? color : 0)),
      0,
      128 * (1 - contrast),
    ];
  }

  return ColorFilter.matrix([
    ...row(0, warmth),
    ...row(1, 0),
    ...row(2, -warmth),
    ...[0, 0, 0, 1, 0],
  ]);
}
```

`Edit` tells its listeners when an amount changes. Only the filter and the ruler listen: the photo is
passed through as `child` and is not built again.

## Take it further

- Add a button to the bar that sets all four amounts back to 0.
- Compare by holding the photo itself: a `Listener` that hides the filter while a finger is down.
- Save at full size: draw the original on a `Canvas` with a `Paint` whose `colorFilter` is
  `Edit.filter`.

The widgets of this page: [raw controls](widgets/raw), [slider](widgets/slider),
[segmented control](widgets/segmented-control), [lenses and magnifiers](glass/lenses),
[bar items](widgets/bar-items) and [transitions](motion/transitions).
