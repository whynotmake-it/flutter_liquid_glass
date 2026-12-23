import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/draining_toast.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// Toasts on the bench.
class const ToastPage({super.key}) extends StatefulWidget {
  @override
  State<ToastPage> createState() => _ToastPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'showGlassToast with a GlassToast, as it ships.'),
  style('Style', 'GlassToastStyle: the glass, the text and the corners.'),
  parts(
    'Parts',
    'A toast of your own, for Archive: its color drains with the time left '
        'to undo.',
  ),
}

class _ToastPageState() extends State<ToastPage> {
  static GlassToastStyle? _styleOf(_Level level) => level == _Level.style
      ? const GlassToastStyle(
          backgroundColor: Color(0xB3FF8A3D),
          foregroundColor: Color(0xFFFFFFFF),
          titleTextStyle: TextStyle(fontWeight: FontWeight.w700),
          metrics: GlassToastMetrics(radius: 12),
        )
      : null;

  var _stays = false;
  var _archived = 0;
  GlassToastEntry? _retry;

  Duration? get _duration => _stays ? null : GlassToaster.duration;

  void _notice(_Level level) => showGlassToast(
    context: context,
    duration: _duration,
    builder: (context, toast) => GlassToast(
      style: _styleOf(level),
      icon: const Icon(CupertinoIcons.doc_on_clipboard),
      title: const Text('Link copied'),
    ),
  );

  void _failure(_Level level) => showGlassToast(
    context: context,
    duration: _duration,
    builder: (context, toast) => GlassToast(
      style: _styleOf(level),
      icon: Icon(
        CupertinoIcons.exclamationmark_circle_fill,
        color: GlassDynamicColor.resolve(GlassColors.systemRed, context),
      ),
      title: const Text('Could not send the letter'),
    ),
  );

  void _archive(_Level level) {
    setState(() => _archived++);
    showGlassToast(
      context: context,
      duration: _duration,
      builder: (context, toast) {
        void undo() {
          toast.dismiss();
          setState(() => _archived--);
        }

        return level == _Level.parts
            ? DrainingToast(
                message: 'Moved to Archive',
                action: 'Undo',
                duration: _duration,
                onAction: undo,
              )
            : GlassToast(
                style: _styleOf(level),
                title: const Text('Moved to Archive'),
                action: GlassButton.plain(
                  onPressed: undo,
                  style: level == _Level.style
                      ? GlassButton.styleFrom(
                          foregroundColor: const Color(0xFFFFFFFF),
                        )
                      : null,
                  child: const Text('Undo'),
                ),
              );
      },
    );
  }

  void _offline() {
    _retry?.dismiss();
    _retry = showGlassToast(
      context: context,
      duration: null,
      builder: (context, toast) => GlassToast(
        icon: const Icon(CupertinoIcons.wifi_slash),
        title: const Text('Could not refresh'),
        subtitle: const Text('What is on screen is from an hour ago.'),
        action: GlassButton.plain(
          onPressed: toast.dismiss,
          child: const Text('Retry'),
        ),
      ),
    );
  }

  void _reset() => setState(() {
    _stays = false;
    _archived = 0;
  });

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'showGlassToast',
    summary:
        'A short word of glass at the top that leaves on its own: a notice, '
        'a failure, or what was done with a way back.',
    ground: BenchGround.dunes,
    stageHeight: 170,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 84,
      height: 28,
      child: CustomPaint(
        painter: _Picture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              GlassButton(
                onPressed: () => _notice(level),
                child: const Text('Notice'),
              ),
              GlassButton(
                onPressed: () => _failure(level),
                child: const Text('Failure'),
              ),
              GlassButton(
                onPressed: () => _archive(level),
                child: const Text('Archive'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          PhotoText('Archived: $_archived'),
        ],
      ),
    ),
    knobs: [
      BenchToggle(
        'Stays',
        icon: CupertinoIcons.pin,
        semanticLabel: 'Stays until dismissed',
        value: _stays,
        onChanged: (on) => setState(() => _stays = on),
      ),
    ],
    notes: const [
      BenchNote(
        'Several at once',
        'Press more than one: a new toast pushes the others down, and each '
            'leaves by its own time or a swipe up.',
        icon: CupertinoIcons.square_stack,
      ),
    ],
    uses: [
      BenchUse(
        'A failure that waits for a retry',
        'With no duration it stays until its action or a swipe up dismisses '
            'it; showing it again replaces the old one.',
        child: Stage(
          height: 110,
          child: Center(
            child: GlassButton(
              onPressed: _offline,
              child: const Text('Refresh'),
            ),
          ),
        ),
      ),
    ],
  );
}

class const _Picture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(level == _Level.style ? 7 : 14),
    );
    canvas
      ..save()
      ..clipRRect(body)
      ..drawRRect(
        body,
        Paint()
          ..color = level == _Level.style
              ? const Color(0xFFFF8A3D)
              : color.withValues(alpha: 0.28),
      );
    if (level == _Level.parts) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width * 0.6, size.height),
        Paint()..color = DrainingToast.color.withValues(alpha: 0.6),
      );
    }
    final ink = Paint()
      ..color = level == _Level.ios ? color : const Color(0xFFFFFFFF);
    canvas
      ..drawCircle(Offset(15, size.height / 2), 4.5, ink)
      ..drawRect(Rect.fromLTWH(26, size.height / 2 - 2, 40, 4), ink)
      ..restore();
  }

  @override
  bool shouldRepaint(_Picture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
