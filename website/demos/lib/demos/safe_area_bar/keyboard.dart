import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/safe_area_bar/_keyboard.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ChatPage({super.key}) extends StatefulWidget {
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState() extends State<ChatPage> {
  final _draft = TextEditingController();
  final _messages = [
    ('Did the kayak fit on the roof?', false),
    ('Barely. Two straps and a prayer.', true),
    ('Ha. When do you set off?', false),
    ('Seven, if the coffee is ready.', true),
    ('I will bring the coffee.', false),
    ('Then seven it is.', true),
    ('Life vests?', false),
    ('Three in the shed, one is yours.', true),
    ('Perfect. See you at the pier.', false),
  ];

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _send() {
    if (_draft.text.isEmpty) return;
    setState(() => _messages.add((_draft.text, true)));
    _draft.clear();
  }

  // #docregion look
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Rowan')),
    resizeToAvoidBottomInset: false,
    child: GlassKeyboardBar(
      bar: _Composer(draft: _draft, onSend: _send),
      child: GlassContentScroll(
        keyboardDismissBehavior: GlassKeyboardDismissBehavior.interactive,
        child: ListView(
          reverse: true,
          children: [
            for (final (text, mine) in _messages.reversed)
              _Bubble(text, mine: mine),
          ],
        ),
      ),
    ),
  );
  // #enddocregion look
}

class const _Composer({
  required final TextEditingController draft,
  required final VoidCallback onSend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: GlassSurface(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: GlassTextField(
                controller: draft,
                placeholder: 'Message',
                style: const GlassTextFieldStyle(
                  borderStyle: GlassTextFieldBorderStyle.none,
                ),
              ),
            ),
          ),
        ),
        GlassButton.prominent(
          semanticLabel: 'Send',
          onPressed: onSend,
          child: const Icon(CupertinoIcons.arrow_up),
        ),
      ],
    ),
  );
}

class const _Bubble(final String text, {required final bool mine})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: GlassDynamicColor.resolve(
          mine ? GlassColors.systemBlue : GlassColors.systemGray5,
          context,
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Text(
        text,
        style: mine ? const TextStyle(color: Color(0xFFFFFFFF)) : null,
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: DrawnKeyboard(child: ChatPage()),
  frame: DemoFrame.phone,
  height: 680,
);
