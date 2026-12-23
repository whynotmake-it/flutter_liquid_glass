import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// A picture that changes in every frame, in a video's place, over glass cards
/// that nothing moves under.
class const VideoPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Time lapse')),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Wallpaper.bloom.image, fit: BoxFit.cover),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const RepaintBoundary(
                child: SizedBox(height: 200, child: _Picture()),
              ),
              const SizedBox(height: 40),
              for (final title in ['Fern', 'Moss', 'Ivy', 'Palm'])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassSurface(
                    shape: const LiquidRoundedSuperellipse(radius: 24),
                    child: SizedBox(
                      height: 90,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(title),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class const _Picture() extends StatefulWidget {
  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState()
    extends State<_Picture>
    with SingleTickerProviderStateMixin {
  final _time = ValueNotifier(Duration.zero);
  late final Ticker _ticker = createTicker((time) => _time.value = time);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _PicturePainter(_time));
}

class _PicturePainter(final ValueNotifier<Duration> time)
    extends CustomPainter {
  this : super(repaint: time);

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = time.value.inMicroseconds / Duration.microsecondsPerSecond;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(const Color(0xFF103020), BlendMode.src);
    for (var i = 0; i < 12; i++) {
      final sway = math.sin(seconds * 2 + i);
      canvas.drawCircle(
        Offset(size.width * (i + 0.5) / 12 + sway * 12, size.height * 0.6),
        24 + 8 * sway,
        Paint()..color = Color.fromARGB(255, 60 + i * 12, 180, 90),
      );
    }
  }

  @override
  bool shouldRepaint(_PicturePainter oldDelegate) => oldDelegate.time != time;
}
