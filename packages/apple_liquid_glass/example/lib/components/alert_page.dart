import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/wilting_alert.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// Alerts and action sheets on the bench.
class const AlertPage({super.key}) extends StatefulWidget {
  @override
  State<AlertPage> createState() => _AlertPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'showGlassAlert and showGlassActionSheet, as they ship.'),
  style(
    'Style',
    'GlassAlertStyle: the titles, the labels and the fills of the buttons.',
  ),
  parts(
    'Parts',
    'GlassAlertStyle.builder: a sprout that wilts over the question, with '
        'GlassAlertActions under it.',
  ),
}

enum _Kind() {
  two,
  destructive,
  three,
  field,
  sheet,
}

class _AlertPageState() extends State<AlertPage> {
  static const _coral = Color(0xFFE5533D);

  var _kind = _Kind.two;
  var _message = true;
  var _answer = 'Nothing answered yet';
  var _watered = false;
  final _name = TextEditingController(text: 'Fern');
  final _named = ValueNotifier(true);

  static GlassAlertStyle? _styleOf(_Level level) => switch (level) {
    _Level.ios => null,
    _Level.style => const GlassAlertStyle(
      titleTextStyle: TextStyle(color: _coral, fontWeight: FontWeight.w800),
      actionColor: _coral,
      actionFillColor: Color(0x24E5533D),
      defaultActionFillColor: _coral,
    ),
    _Level.parts => GlassAlertStyle(
      builder: (context, details) => WiltingAlert(details: details),
    ),
  };

  @override
  void initState() {
    super.initState();
    _name.addListener(() => _named.value = _name.text.trim().isNotEmpty);
  }

  @override
  void dispose() {
    _name.dispose();
    _named.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _kind = _Kind.two;
    _message = true;
    _answer = 'Nothing answered yet';
    _watered = false;
  });

  Future<void> _show(_Level level) async {
    final keep = GlassAlertAction(
      isDefaultAction: true,
      child: const Text('Keep'),
      onPressed: () => setState(() => _answer = 'Kept'),
    );
    final compost = GlassAlertAction.destructive(
      child: const Text('Compost'),
      onPressed: () => setState(() => _answer = 'Composted'),
    );
    final give = GlassAlertAction(
      child: const Text('Give away'),
      onPressed: () => setState(() => _answer = 'Given away'),
    );
    final cancel = GlassAlertAction.cancel(
      child: const Text('Cancel'),
      onPressed: () => setState(() => _answer = 'Cancelled'),
    );
    const title = Text('The fern has dried out');
    final message = _message
        ? const Text('It has had no water for three weeks.')
        : null;
    if (_kind == _Kind.field) {
      await showGlassAlert(
        context: context,
        style: _styleOf(level),
        title: const Text('Rename the plant'),
        message: _message ? const Text('The name shows on its pot.') : null,
        textFields: [
          GlassAlertTextField(controller: _name, placeholder: 'Name'),
        ],
        actions: [
          cancel,
          GlassAlertAction(
            isDefaultAction: true,
            enabledListenable: _named,
            child: const Text('Save'),
            onPressed: () =>
                setState(() => _answer = 'Renamed ${_name.text.trim()}'),
          ),
        ],
      );
      return;
    }
    if (_kind == _Kind.sheet) {
      await showGlassActionSheet(
        context: context,
        style: _styleOf(level),
        title: title,
        message: message,
        actions: [keep, give, compost, cancel],
      );
      return;
    }
    await showGlassAlert(
      context: context,
      title: title,
      message: message,
      style: _styleOf(level),
      actions: switch (_kind) {
        _Kind.two => [cancel, keep],
        _Kind.destructive => [cancel, compost],
        _ => [keep, give, compost],
      },
    );
  }

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'showGlassAlert',
    summary:
        'A panel of glass in the middle of the screen that asks one '
        'question; showGlassActionSheet raises the same actions from the '
        'bottom edge.',
    ground: BenchGround.alpine,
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
    builder: (context, level) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassButton.prominent(
            onPressed: () => unawaited(_show(level)),
            child: const Text('Ask'),
          ),
          const SizedBox(height: 12),
          PhotoText(_answer),
        ],
      ),
    ),
    knobs: [
      BenchChoice<_Kind>(
        'Kind',
        value: _kind,
        options: const {
          _Kind.two: 'Two',
          _Kind.destructive: 'Destroy',
          _Kind.three: 'Three',
          _Kind.field: 'Field',
          _Kind.sheet: 'Sheet',
        },
        onChanged: (kind) => setState(() => _kind = kind),
      ),
      BenchToggle(
        'Message',
        icon: CupertinoIcons.text_alignleft,
        value: _message,
        onChanged: (on) => setState(() => _message = on),
      ),
    ],
    notes: const [
      BenchNote(
        'One finger, any button',
        'Press one button and slide to another: the press follows, and the '
            'one you let go over answers.',
        icon: CupertinoIcons.hand_draw,
      ),
      BenchNote(
        'Long labels stack',
        'Two actions stand side by side while both labels fit half the card, '
            'and in a column where one does not.',
        icon: CupertinoIcons.list_bullet,
      ),
    ],
    uses: [
      BenchUse(
        'In the page',
        'GlassAlert is the body alone: it stands in a page like any widget '
            'and dims nothing.',
        child: Stage(
          backdrop: Wallpaper.coast,
          height: 210,
          child: _watered
              ? GlassButton(
                  onPressed: () => setState(() => _watered = false),
                  child: const Text('Thirsty again'),
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: GlassAlert(
                    title: const Text('Water the ivy?'),
                    message: const Text('Its soil has been dry since Monday.'),
                    actions: const [
                      GlassAlertAction.cancel(child: Text('Later')),
                      GlassAlertAction(
                        isDefaultAction: true,
                        child: Text('Water'),
                      ),
                    ],
                    onChosen: (action) =>
                        setState(() => _watered = !action.isCancel),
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
    final accent = switch (level) {
      _Level.ios => const Color(0xFF0A84FF),
      _Level.style => const Color(0xFFE5533D),
      _Level.parts => WiltingAlert.leaf,
    };
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()..color = color.withValues(alpha: 0.2),
    );
    final line = Paint()..color = color.withValues(alpha: 0.7);
    if (level == _Level.parts) {
      canvas
        ..drawCircle(Offset(size.width / 2 - 4, 12), 5, Paint()..color = accent)
        ..drawCircle(
          Offset(size.width / 2 + 4, 14),
          5,
          Paint()..color = accent,
        );
    } else {
      canvas.drawRect(const Rect.fromLTWH(8, 10, 34, 4), line);
    }
    canvas
      ..drawRect(const Rect.fromLTWH(8, 21, 40, 3), line)
      ..drawRRect(
        RRect.fromLTRBR(6, 32, 26, 43, const Radius.circular(5.5)),
        Paint()..color = color.withValues(alpha: 0.35),
      )
      ..drawRRect(
        RRect.fromLTRBR(30, 32, 50, 43, const Radius.circular(5.5)),
        Paint()..color = accent,
      );
  }

  @override
  bool shouldRepaint(_Picture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
