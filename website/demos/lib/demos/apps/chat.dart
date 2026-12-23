import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
const _white = Color(0xFFFFFFFF);
const _accent = Color(0xFF1E7BF2);
const _bubble = GlassColors.secondarySystemGroupedBackground;
const _wallpaper = [
  GlassDynamicColor.withBrightness(
    color: Color(0xFFB4D8FF),
    darkColor: Color(0xFF0B2A4A),
  ),
  GlassDynamicColor.withBrightness(
    color: Color(0xFFDCD0FF),
    darkColor: Color(0xFF2C1A54),
  ),
  GlassDynamicColor.withBrightness(
    color: Color(0xFFFFCDBA),
    darkColor: Color(0xFF56242F),
  ),
];

class Message({
  required final bool mine,
  final String text = '',
  final Photo? photo,
  var (IconData, Color)? reaction,

  /// Whether the bubble has grown in, so it does not again when it scrolls
  /// back into view.
  var bool arrived = true,
}) {}

class const ChatPage({super.key}) extends StatefulWidget {
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState() extends State<ChatPage> {
  /// The newest message first, as the reversed list shows them.
  final _messages = [
    Message(mine: false, text: 'Bring the big tent, it rains on Sunday.'),
    Message(mine: true, text: 'Two hours to the lake, then we cook.'),
    Message(
      mine: false,
      text: 'How long is the walk from the hut?',
      reaction: (CupertinoIcons.hand_thumbsup_fill, _accent),
    ),
    Message(mine: false, photo: Photo.alpine),
    Message(mine: true, text: 'Booked! Friday to Monday.'),
    Message(mine: false, text: 'Did the hut have room for five?'),
    Message(mine: true, text: 'I called them this morning.'),
    Message(mine: false, text: 'Any news about the lake?'),
  ];

  void _send(Message message) => setState(() => _messages.insert(0, message));

  void _react(Message message, (IconData, Color) reaction) => setState(
    () => message.reaction = message.reaction == reaction ? null : reaction,
  );

  // #docregion page
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    resizeToAvoidBottomInset: false,
    navigationBar: GlassNavigationBar(
      leading: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.chevron_back),
          semanticLabel: 'Back',
          onPressed: () {},
        ),
      ],
      title: const Text('Hut weekend'),
      subtitle: const Text('Noa, Ida, Pim and 2 more'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.video_camera),
          semanticLabel: 'Call',
          onPressed: () {},
        ),
      ],
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            for (final color in _wallpaper)
              GlassDynamicColor.resolve(color, context),
          ],
        ),
      ),
      child: GlassKeyboardBar(
        bar: Composer(onSend: _send),
        child: GlassContentScroll(
          keyboardDismissBehavior: GlassKeyboardDismissBehavior.interactive,
          child: Builder(
            builder: (context) => ListView.builder(
              reverse: true,
              padding: MediaQuery.paddingOf(
                context,
              ).add(const EdgeInsets.fromLTRB(14, 12, 14, 10)),
              itemCount: _messages.length,
              itemBuilder: (context, index) => Bubble(
                _messages[index],
                key: ObjectKey(_messages[index]),
                onReact: _react,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  // #enddocregion page
}

class const Bubble(
  final Message message, {
  required final void Function(Message, (IconData, Color)) onReact,
  super.key,
}) extends StatelessWidget {
  static const _reactions = [
    ('Love', CupertinoIcons.heart_fill, Color(0xFFFF375F)),
    ('Like', CupertinoIcons.hand_thumbsup_fill, _accent),
    ('Laugh', CupertinoIcons.smiley, Color(0xFFE08A00)),
    ('Star', CupertinoIcons.star_fill, Color(0xFFFF9500)),
  ];

  // #docregion bubble
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: message.arrived ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 420),
    curve: Curves.easeOutCubic,
    onEnd: () => message.arrived = true,
    builder: (context, grown, bubble) => Align(
      alignment: message.mine ? Alignment.bottomRight : Alignment.bottomLeft,
      heightFactor: grown,
      child: Transform.scale(
        scale: 0.5 + 0.5 * grown,
        alignment: message.mine ? Alignment.bottomRight : Alignment.bottomLeft,
        child: bubble,
      ),
    ),
    child: Padding(
      padding: EdgeInsets.only(top: message.reaction == null ? 7 : 20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GlassContextMenu(
            semanticLabel: 'Message',
            menuChildren: [
              GlassMenuSection(
                elementSize: GlassMenuElementSize.small,
                children: [
                  for (final (name, icon, color) in _reactions)
                    GlassMenuItem(
                      title: name,
                      icon: Icon(icon),
                      iconColor: color,
                      onPressed: () => onReact(message, (icon, color)),
                    ),
                ],
              ),
              GlassMenuItem(
                title: 'Reply',
                icon: const Icon(CupertinoIcons.arrowshape_turn_up_left),
                onPressed: () {},
              ),
              GlassMenuItem(
                title: 'Copy',
                icon: const Icon(CupertinoIcons.doc_on_doc),
                onPressed: () {},
              ),
            ],
            child: _body(context),
          ),
          if (message.reaction case (final icon, final color)?)
            Positioned(
              top: -15,
              right: message.mine ? null : -13,
              left: message.mine ? -13 : null,
              child: _Reaction(icon, color, key: ValueKey(icon)),
            ),
        ],
      ),
    ),
  );
  // #enddocregion bubble

  Widget _body(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 262),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(20),
      child: message.photo == null
          ? ColoredBox(
              color: message.mine
                  ? _accent
                  : GlassDynamicColor.resolve(_bubble, context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Text(
                  message.text,
                  style: TextStyle(
                    color: message.mine
                        ? _white
                        : GlassDynamicColor.resolve(GlassColors.label, context),
                    fontSize: 16.5,
                    height: 1.28,
                  ),
                ),
              ),
            )
          : Image(
              image: message.photo!.image,
              width: 230,
              height: 190,
              fit: BoxFit.cover,
            ),
    ),
  );
}

class const _Reaction(final IconData icon, final Color color, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: 0, end: 1),
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutBack,
    builder: (context, scale, child) =>
        Transform.scale(scale: scale, child: child),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: GlassDynamicColor.resolve(_bubble, context),
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 5)],
      ),
      child: SizedBox.square(
        dimension: 32,
        child: Icon(icon, size: 16, color: color),
      ),
    ),
  );
}

class const Composer({
  required final ValueChanged<Message> onSend,
  super.key,
}) extends StatefulWidget {
  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState() extends State<Composer> {
  final _draft = TextEditingController();

  @override
  void initState() {
    super.initState();
    _draft.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _add(String text, [Photo? photo]) => widget.onSend(
    Message(mine: true, text: text, photo: photo, arrived: false),
  );

  void _send() {
    _add(_draft.text.trim());
    _draft.clear();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        GlassMenuAnchor(
          semanticLabel: 'Attach',
          menuChildren: [
            for (final (title, icon, text, photo) in const [
              ('Photos', CupertinoIcons.photo, '', Photo.coast),
              ('Camera', CupertinoIcons.camera, '', Photo.dunes),
              ('Location', CupertinoIcons.location, '46.47 N, 10.37 E', null),
            ])
              GlassMenuItem(
                title: title,
                icon: Icon(icon),
                onPressed: () => _add(text, photo),
              ),
          ],
          builder: (context, menu, _) => GlassButton(
            onPressed: menu.open,
            style: _round,
            child: const Icon(CupertinoIcons.plus),
          ),
        ),
        const SizedBox(width: 10),
        // #docregion composer
        Expanded(
          child: GlassContainer(
            spacing: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: _field()),
                if (_draft.text.trim().isNotEmpty) ...[
                  const SizedBox(width: 10),
                  _sendButton(),
                ],
              ],
            ),
          ),
        ),
        // #enddocregion composer
      ],
    ),
  );

  static final _round = GlassButton.styleFrom(
    minimumSize: const Size.square(44),
    padding: EdgeInsets.zero,
    iconSize: 21,
  );

  // #docregion field
  Widget _field() => Stack(
    children: [
      const Positioned.fill(
        child: GlassIsland(
          id: #field,
          shape: LiquidRoundedSuperellipse(radius: 22),
          child: SizedBox.expand(),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: GlassTextField(
          controller: _draft,
          placeholder: 'Message',
          minLines: 1,
          maxLines: 5,
          style: const GlassTextFieldStyle(
            borderStyle: GlassTextFieldBorderStyle.none,
            placeholderColor: WidgetStatePropertyAll(
              GlassColors.secondaryLabel,
            ),
          ),
        ),
      ),
    ],
  );
  // #enddocregion field

  Widget _sendButton() => GlassIsland(
    id: #send,
    interactive: true,
    glass: const Glass.regular(tint: _accent),
    child: Semantics(
      button: true,
      label: 'Send',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _send,
        child: const SizedBox.square(
          dimension: 44,
          child: Icon(CupertinoIcons.arrow_up, size: 21, color: _white),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: ChatPage(), frame: DemoFrame.phone);
