import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const VoiceNote({super.key}) extends StatefulWidget {
  @override
  State<VoiceNote> createState() => _VoiceNoteState();
}

class _VoiceNoteState() extends State<VoiceNote> {
  var _heard = 0.3;

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassSlider(
    value: _heard,
    onChanged: (heard) => setState(() => _heard = heard),
    showsThumb: false,
    semanticLabel: 'Voice note',
    metrics: GlassSliderMetrics.ios.copyWith(height: 56),
    builder: (context, details) => CustomPaint(painter: _Waveform(details)),
  );
  // #enddocregion look
}

class _Waveform(final GlassSliderDetails details) extends CustomPainter {
  this : super(repaint: details.fill);

  static final List<int> _levels = '2475963581074236985743610853246853421'
      .split('')
      .map(int.parse)
      .toList();

  @override
  void paint(Canvas canvas, Size size) {
    final track = details.track.value.rect!;
    final heard = details.fill.value.rect!.right;
    final held = track.height / details.metrics.pressedThumblessTrackHeight;
    final pitch = track.width / _levels.length;
    for (final (i, level) in _levels.indexed) {
      final x = track.left + (i + 0.5) * pitch;
      final done = ((heard - x) / pitch + 0.5).clamp(0.0, 1.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, track.center.dy),
            width: 3,
            height: 4 + level * (2.2 + 2.4 * held),
          ),
          const Radius.circular(1.5),
        ),
        Paint()
          ..color = Color.lerp(
            const Color(0x59FFFFFF),
            const Color(0xFFFFFFFF),
            done,
          )!,
      );
    }
  }

  @override
  bool shouldRepaint(_Waveform old) => old.details != details;
}
// #enddocregion

const demo = Demo(
  child: SizedBox(
    width: 280,
    child: GlassSurface(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 22, vertical: 6),
        child: VoiceNote(),
      ),
    ),
  ),
  backdrop: Backdrop.bloom,
  height: 300,
  zoom: 2.2,
);
