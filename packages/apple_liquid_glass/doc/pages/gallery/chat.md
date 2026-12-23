---
title: Chat
---

# Chat

A conversation in one file, with a composer that grows, an attachment menu out of the plus and reactions on a held bubble.

*Recording: A finger holds a message, which lifts, and a menu with a row of reactions opens beside it. A heart lands on the bubble. The plus grows into a menu of photos, one of them goes into the conversation, and a typed message grows the field to two lines before it is sent.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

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
      ],
    ),
  );

  static final _round = GlassButton.styleFrom(
    minimumSize: const Size.square(44),
    padding: EdgeInsets.zero,
    iconSize: 21,
  );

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
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

This is the whole app but for its pictures: `Photo` holds this site's, so give
`Message` an `ImageProvider` of your own. Open `ChatPage` as a page of an app that has a `GlassScope`
above its navigator, as in [Your first app](guide/first-app): without one, glass draws flat.

## How it is built

### The composer rides on the keyboard

`GlassKeyboardBar` stands on the keyboard where there is one and on the safe area where there is
none, and moves with it. It also tells the list how much it covers, a field that grew to five lines
included:

`website/demos/lib/demos/apps/chat.dart`

```dart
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
```

The bar follows the keyboard, so the page must not: that is why `resizeToAvoidBottomInset` is false.
The list is reversed. Its start is at the bottom, so a new message needs no scrolling to be seen.

Glass shows what lies behind it, so the conversation has a wallpaper. Over a plain white page the
composer would be white on white.

### Send grows out of the field

The field and the send button are two `GlassIsland`s in one `GlassContainer`. The button is in the
tree only while there is something to send. When it comes in, its glass buds from the field's and
the field makes room; when the text is gone, it flows back:

`website/demos/lib/demos/apps/chat.dart`

```dart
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
```

The plus stands outside the container, because it has a form of its own to take: `GlassMenuAnchor`
turns its glass into the menu.

### The text lies over its glass

While one island grows out of another, the content of the other blurs for about half a second. A
message you are typing has to stay sharp, so the text is no child of the island. It lies over it in a
`Stack`, and the island fills the same box:

`website/demos/lib/demos/apps/chat.dart`

```dart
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
```

`GlassTextField` grows by itself between `minLines` and `maxLines`, and the island with it. The text is
in its new place at once while the glass springs after it, so for a moment a new line shows above the
glass. With `GlassTextFieldBorderStyle.none` the field draws no box of its own.

### Reactions are menu items

A `GlassMenuSection` with `GlassMenuElementSize.small` lays its items out as icons, four across. That
is the row of reactions, and the rows under it are the same `GlassMenuItem` at its usual size:

`website/demos/lib/demos/apps/chat.dart`

```dart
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
```

`GlassContextMenu` lifts whatever it wraps, so the reaction on the corner stays outside it. A screen
reader finds the items as actions of the message, without a long press.

**Let a row grow in once** A list builds a row again each time it scrolls into view. `arrived` remembers that the bubble has
  grown in, so it does so once.

## Take it further

- Swipe to reply: put a `GlassSwipeActions` around the whole row, so its button comes in at the edge of
  the screen.
- Show that someone is typing: three dots in a bubble, moved by a `KeyframeValue` whose `repeatCount`
  is `double.infinity`.
- Open a photo from its bubble with a `GlassZoomSource`, as in [Now playing](gallery/now-playing).

The widgets of this page: [context menu](widgets/context-menu), [menu](widgets/menu),
[text field](widgets/text-field), [containers and islands](glass/containers),
[bars of your own](widgets/safe-area-bar) and [navigation bar](widgets/navigation-bar).
