import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/greenhouse/leaf_gauge.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The software keyboard's page: a conversation whose composer rides on the
/// keyboard, over a list that a finger drags the keyboard down from.
class const KeyboardPage({super.key}) extends StatefulWidget {
  @override
  State<KeyboardPage> createState() => _KeyboardPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  field(
    'Field',
    'GlassKeyboardBar over a GlassTextField and a button, as iOS composes a '
        'message.',
  ),
  capsule(
    'Capsule',
    'The same bar over one GlassSurface of your own, with a seed that grows '
        'into a leaf once there is something to send.',
  ),
}

class _KeyboardPageState() extends State<KeyboardPage> {
  var _dismissal = GlassKeyboardDismissBehavior.interactive;
  double _gap = 8;
  final _draft = TextEditingController();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _draft.clear();
    _dismissal = GlassKeyboardDismissBehavior.interactive;
    _gap = 8;
  });

  void _open(_Level level) => unawaited(
    Navigator.of(context, rootNavigator: true).push(
      GlassPageRoute<void>(
        builder: (context) =>
            _Conversation(level: level, dismissal: _dismissal, gap: _gap),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'GlassKeyboardBar',
    summary:
        'A bar of your own that rides on the software keyboard, here a '
        'message composer, over a list that a finger drags the keyboard down '
        'from.',
    ground: BenchGround.coast,
    stageHeight: 190,
    flush: true,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 84,
      height: 40,
      child: CustomPaint(
        painter: _Picture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 402,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Composer(level: level, draft: _draft, onSend: _draft.clear),
            const SizedBox(height: 16),
            GlassButton.prominent(
              onPressed: () => _open(level),
              child: const Text('Open the conversation'),
            ),
          ],
        ),
      ),
    ),
    knobs: [
      BenchChoice<GlassKeyboardDismissBehavior>(
        'A drag on the list',
        value: _dismissal,
        options: const {
          GlassKeyboardDismissBehavior.interactive: 'Pulls it down',
          GlassKeyboardDismissBehavior.onDrag: 'Hides it',
          GlassKeyboardDismissBehavior.manual: 'Leaves it',
        },
        onChanged: (dismissal) => setState(() => _dismissal = dismissal),
      ),
      BenchAmount(
        'Gap',
        value: _gap,
        max: 24,
        shows: (gap) => '${gap.round()} pt',
        onChanged: (gap) => setState(() => _gap = gap.roundToDouble()),
      ),
    ],
    notes: const [
      BenchNote(
        'It moves with the keyboard',
        'Type, then drag the list down: the keyboard follows your finger and '
            'the bar stays on its edge, as in Messages.',
        icon: CupertinoIcons.keyboard,
      ),
    ],
  );
}

class const _Conversation({
  required final _Level level,
  required final GlassKeyboardDismissBehavior dismissal,
  required final double gap,
}) extends StatefulWidget {
  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState() extends State<_Conversation> {
  final _draft = TextEditingController();
  final _messages = <(String, bool)>[
    ('See you at the greenhouse at ten?', false),
    ('Ten works. I will bring the cuttings.', true),
    ('The fern is putting out three new fronds.', false),
    ('Mine dropped a leaf when I moved it.', true),
    ('They do that. Give it a week.', false),
    ('Rain water or tap?', true),
    ('Rain, for the calathea at least.', false),
    ('There is a bucket on the balcony.', true),
    ('Perfect. Bring a jar of it too.', false),
    ('Will do. Anything else?', true),
    ('Soil. The bag by the door.', false),
    ('Got it.', true),
    ('And the blue pot, if it still fits.', false),
    ('It does not. Too big for the jade.', true),
    ('Then for the monstera.', false),
    ('Good idea.', true),
  ];

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _send() {
    final text = _draft.text.trim();
    if (text.isEmpty) return;
    setState(() => _messages.add((text, true)));
    _draft.clear();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    resizeToAvoidBottomInset: false,
    navigationBar: const GlassNavigationBar(
      title: Text('Greenhouse'),
      previousPageTitle: 'Keyboard',
    ),
    child: GlassKeyboardBar(
      gap: widget.gap,
      bar: _Composer(level: widget.level, draft: _draft, onSend: _send),
      child: GlassContentScroll(
        keyboardDismissBehavior: widget.dismissal,
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: _messages.length,
          itemBuilder: (context, index) {
            final (text, mine) = _messages[_messages.length - 1 - index];
            return _Bubble(text: text, mine: mine);
          },
        ),
      ),
    ),
  );
}

class const _Bubble({
  required final String text,
  required final bool mine,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: mine
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: GlassDynamicColor.resolve(
              mine ? GlassColors.systemBlue : GlassColors.systemGray5,
              context,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 17,
                color: mine
                    ? const Color(0xFFFFFFFF)
                    : GlassDynamicColor.resolve(GlassColors.label, context),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const _Composer({
  required final _Level level,
  required final TextEditingController draft,
  required final VoidCallback onSend,
}) extends StatelessWidget {
  Widget _field({GlassTextFieldBorderStyle? border}) => GlassTextField(
    controller: draft,
    placeholder: 'Message',
    style: GlassTextFieldStyle(
      borderStyle: border,
      placeholderColor: border == GlassTextFieldBorderStyle.none
          ? const WidgetStatePropertyAll(GlassColors.secondaryLabel)
          : null,
    ),
    maxLines: 5,
    minLines: 1,
    textInputAction: TextInputAction.send,
    onSubmitted: (_) => onSend(),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: level == _Level.capsule
        ? GlassSurface(
            shape: const LiquidRoundedSuperellipse(radius: 26),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: _field(border: GlassTextFieldBorderStyle.none),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Seed(draft: draft, onSend: onSend),
                ],
              ),
            ),
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _field(border: GlassTextFieldBorderStyle.roundedRect),
              ),
              const SizedBox(width: 8),
              GlassButton.prominent(
                semanticLabel: 'Send',
                onPressed: onSend,
                child: const Icon(CupertinoIcons.arrow_up),
              ),
            ],
          ),
  );
}

/// A send button that grows from a seed into a leaf once there is something
/// to send.
class const _Seed({
  required final TextEditingController draft,
  required final VoidCallback onSend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: draft,
    builder: (context, child) {
      final ready = draft.text.trim().isNotEmpty;
      return Semantics(
        button: true,
        enabled: ready,
        label: 'Send',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ready ? onSend : null,
          child: SizedBox.square(
            dimension: 42,
            child: AnimatedScale(
              scale: ready ? 1 : 0.4,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutBack,
              child: child,
            ),
          ),
        ),
      );
    },
    child: const CustomPaint(painter: _LeafPainter()),
  );
}

class const _LeafPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    leafPath(size * 0.8).shift(Offset(size.width * 0.1, size.height * 0.1)),
    Paint()..color = const Color(0xFF2FA866),
  );

  @override
  bool shouldRepaint(_LeafPainter oldDelegate) => false;
}

class const _Picture(final _Level level, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = color.withValues(alpha: 0.35);
    final row = Rect.fromLTWH(0, 0, size.width, 18);
    if (level == _Level.capsule) {
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(row, const Radius.circular(9)),
          line,
        )
        ..drawPath(
          leafPath(const Size(12, 12)).shift(Offset(size.width - 16, 3)),
          Paint()..color = const Color(0xFF2FA866),
        );
    } else {
      canvas
        ..drawRRect(
          RRect.fromLTRBR(0, 0, size.width - 22, 18, const Radius.circular(5)),
          line,
        )
        ..drawCircle(
          Offset(size.width - 9, 9),
          9,
          Paint()..color = const Color(0xFF0A84FF),
        );
    }
    for (var i = 0; i < 8; i++) {
      for (var j = 0; j < 2; j++) {
        canvas.drawRect(
          Rect.fromLTWH(i * size.width / 8 + 1, 23.0 + j * 9, 8, 7),
          line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Picture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
