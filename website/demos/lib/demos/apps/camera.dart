import 'dart:async';
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
const _white = Color(0xFFFFFFFF);
const _amber = Color(0xFFFFD21F);
const _red = Color(0xFFFF3B30);
const _smoke = Color(0x59000000);

class const CameraPage({super.key}) extends StatefulWidget {
  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState() extends State<CameraPage> {
  static const _modes = ['Slow', 'Video', 'Photo', 'Portrait'];
  static const _longest = 4.0;

  /// Where the dial stands, from 0 at 1x to 1 at [_longest].
  final _dial = ValueNotifier<double>(0);
  final _tenths = ValueNotifier<int>(0);
  final _blink = MotionValue<double>(0);
  Timer? _clock;
  var _mode = 2;
  var _taken = Photo.coast;

  bool get _rolling => _clock != null;
  bool get _films => _mode < 2;

  static double _zoomAt(double dial) => math.pow(_longest, dial).toDouble();

  @override
  void dispose() {
    _clock?.cancel();
    _dial.dispose();
    _tenths.dispose();
    super.dispose();
  }

  void _press() {
    if (_films && !_rolling) {
      _tenths.value = 0;
      setState(
        () => _clock = Timer.periodic(
          const Duration(milliseconds: 100),
          (_) => _tenths.value++,
        ),
      );
      return;
    }
    if (!_films) _blink.target = 1;
    withSpring(Spring.smooth, () => _blink.target = 0);
    _clock?.cancel();
    setState(() {
      _clock = null;
      _taken = Photo.alpine;
    });
  }

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: Stack(
      fit: StackFit.expand,
      children: [
        // #docregion finder
        ValueListenableBuilder(
          valueListenable: _dial,
          builder: (context, dial, photo) =>
              Transform.scale(scale: _zoomAt(dial), child: photo),
          child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
        ),
        // #enddocregion finder
        const IgnorePointer(child: CustomPaint(painter: _Thirds())),
        FadeTransition(
          opacity: _blink.asAnimation,
          child: const IgnorePointer(
            child: ColoredBox(color: Color(0xFF000000)),
          ),
        ),
        Positioned(left: 45, right: 45, bottom: 200, child: _zoom()),
        Positioned(left: 26, right: 26, bottom: 98, child: _controls()),
        Positioned(
          left: 0,
          right: 0,
          bottom: 30,
          child: AnimatedSlide(
            offset: Offset(0, _rolling ? 2 : 0),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeInOutCubic,
            child: Center(child: _selector()),
          ),
        ),
      ],
    ),
  );

  // #docregion dial
  Widget _zoom() => Directionality(
    textDirection: TextDirection.rtl,
    child: ValueListenableBuilder(
      valueListenable: _dial,
      builder: (context, dial, _) => RawGlassSlider(
        value: dial,
        onChanged: (dial) => _dial.value = dial,
        showsThumb: false,
        metrics: GlassSliderMetrics.ios.copyWith(height: 64),
        semanticLabel: 'Zoom',
        semanticFormatterCallback: (dial) =>
            '${_zoomAt(dial).toStringAsFixed(1)} times',
        builder: (context, details) => GlassSurface.interactive(
          glass: const Glass.regular(tint: _smoke),
          child: CustomPaint(
            painter: _Wheel(
              dial,
              track: details.track,
              longest: _longest,
              style: DefaultTextStyle.of(context).style,
            ),
            child: Align(
              alignment: const Alignment(0, -0.6),
              child: Text(
                '${_zoomAt(dial).toStringAsFixed(1)}x',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: _amber,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  // #enddocregion dial

  // #docregion shutter
  Widget _controls() => GlassContainer(
    spacing: 12,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _side(
          #last,
          'Last photo',
          ClipOval(
            child: SizedBox.square(
              dimension: 46,
              child: Image(image: _taken.image, fit: BoxFit.cover),
            ),
          ),
        ),
        GlassIsland(
          id: #shutter,
          interactive: true,
          glass: Glass.clear(tint: _rolling ? const Color(0xD9FF3B30) : null),
          child: Semantics(
            button: true,
            label: _rolling
                ? 'Stop'
                : _films
                ? 'Record'
                : 'Take a photo',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _press,
              child: SizedBox(
                width: _rolling ? 176 : 84,
                height: 84,
                child: _ShutterFace(
                  films: _films,
                  rolling: _rolling,
                  tenths: _tenths,
                ),
              ),
            ),
          ),
        ),
        _side(
          #turn,
          _rolling ? 'Pause' : 'Turn the camera',
          Icon(
            _rolling
                ? CupertinoIcons.pause_fill
                : CupertinoIcons.arrow_2_circlepath,
            size: 23,
            color: _white,
          ),
        ),
      ],
    ),
  );
  // #enddocregion shutter

  Widget _side(Object id, String label, Widget child) => GlassIsland(
    id: id,
    interactive: true,
    glass: const Glass.clear(),
    child: Semantics(
      button: true,
      label: label,
      child: SizedBox.square(dimension: 54, child: Center(child: child)),
    ),
  );

  // #docregion modes
  Widget _selector() => SizedBox(
    width: 316,
    child: RawGlassSelector(
      itemCount: _modes.length,
      selectedIndex: _mode,
      onChanged: (mode) => setState(() => _mode = mode),
      semanticLabel: 'Mode',
      itemLabels: _modes,
      layout: const SegmentedSelectorLayout(
        metrics: GlassSegmentedMetrics(height: 44, inset: 4, padding: 8),
      ),
      itemBuilder: (context, item) => Text(
        _modes[item.index],
        style: TextStyle(
          color: item.states.contains(WidgetState.selected) ? _amber : _white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      builder: (context, details) => Stack(
        children: [
          Positioned.fill(
            child: GlassSelectorBody(
              details: details,
              role: GlassRole.bar,
              color: _smoke,
            ),
          ),
          details.items(
            lens: GlassSelectorLens(
              details: details,
              color: const Color(0x73000000),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion modes
}

// #docregion face
class const _ShutterFace({
  required final bool films,
  required final bool rolling,
  required final ValueNotifier<int> tenths,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOutCubic,
        width: rolling ? 30 : 68,
        height: rolling ? 30 : 68,
        decoration: BoxDecoration(
          color: films && !rolling ? _red : _white,
          borderRadius: BorderRadius.circular(rolling ? 8 : 34),
        ),
      ),
      if (rolling)
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: ValueListenableBuilder(
            valueListenable: tenths,
            builder: (context, tenths, _) => Text(
              '0:${'${tenths ~/ 10 % 60}'.padLeft(2, '0')}.${tenths % 10}',
              style: const TextStyle(
                color: _white,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
    ],
  );
}
// #enddocregion face

// #docregion wheel
/// The rim of a wheel seen from the front, a tick for every tenth.
class _Wheel(
  final double dial, {
  required final ValueListenable<GlassFrame> track,
  required final double longest,
  required final TextStyle style,
}) extends CustomPainter {
  this : super(repaint: track);

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    final middle = track.value.rect!.center.dx;
    final pen = Paint()..strokeCap = StrokeCap.round;
    for (var tenth = 10; tenth <= longest * 10; tenth++) {
      final place = math.log(tenth / 10) / math.log(longest);
      final angle = (place - dial) * size.width / radius;
      if (angle.abs() >= math.pi / 2) continue;
      final side = radius * math.sin(angle);
      final x = middle + side;
      final whole = tenth % 10 == 0;
      final color = _white.withValues(alpha: math.cos(angle));
      canvas.drawLine(
        Offset(x, whole ? 38 : 42),
        Offset(x, 50),
        pen
          ..color = color
          ..strokeWidth = whole ? 2 : 1.2,
      );
      if (!whole || side.abs() < 34) continue;
      final label = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: '${tenth ~/ 10}',
          style: style.copyWith(color: color, fontSize: 13),
        ),
      )..layout();
      label.paint(canvas, Offset(x - label.width / 2, 12));
    }
    canvas.drawLine(
      Offset(radius, 35),
      Offset(radius, 52),
      pen
        ..color = _amber
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Wheel old) => old.dial != dial || old.style != style;
}
// #enddocregion wheel

class const _Thirds() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = const Color(0x40FFFFFF);
    for (final third in const [1 / 3, 2 / 3]) {
      final (x, y) = (size.width * third, size.height * third);
      canvas
        ..drawLine(Offset(x, 0), Offset(x, size.height), line)
        ..drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_Thirds old) => false;
}
// #enddocregion

const demo = Demo(
  child: CameraPage(),
  frame: DemoFrame.phone,
  brightness: Brightness.dark,
);
