import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const InboxPage({super.key}) extends StatefulWidget {
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState() extends State<InboxPage> {
  final _letters = [
    ('Ines Vale', 'The rehearsal moves to Thursday, same room.'),
    ('Harbor Library', 'Two of your books are due back on Friday.'),
    ('Tomas', 'Found the photo from the ferry, look at the sky.'),
    ('Bike workshop', 'Your wheel is true again. Open until six.'),
    ('Ana and Leo', 'Dinner at ours? Bring the small speaker.'),
  ];

  final _unread = {'Ines Vale', 'Tomas'};

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Inbox')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            ids: [for (final (sender, _) in _letters) sender],
            children: [
              for (final (sender, text) in _letters) _letter(sender, text),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _letter(String sender, String text) {
    final unread = _unread.contains(sender);
    // #docregion look
    return GlassSwipeActions(
      leading: [
        GlassSwipeAction(
          title: unread ? 'Read' : 'Unread',
          icon: Icon(
            unread ? CupertinoIcons.envelope_open : CupertinoIcons.envelope,
          ),
          backgroundColor: GlassColors.systemBlue,
          onPressed: () => setState(
            () => unread ? _unread.remove(sender) : _unread.add(sender),
          ),
        ),
      ],
      trailing: [
        GlassSwipeAction(
          title: 'Delete',
          icon: const Icon(CupertinoIcons.trash),
          destructive: true,
          onPressed: () => withSpring(
            Spring.smooth,
            () => setState(
              () => _letters.removeWhere((letter) => letter.$1 == sender),
            ),
          ),
        ),
        GlassSwipeAction(
          title: 'Flag',
          icon: const Icon(CupertinoIcons.flag),
          backgroundColor: GlassColors.systemOrange,
          onPressed: () {},
        ),
      ],
      child: RepaintBoundary(
        child: GlassListRow(
          title: Text(sender),
          subtitle: Text(text, maxLines: 2),
          accessories: [
            if (unread) const GlassListAccessory.custom(UnreadDot()),
          ],
          onPressed: () {},
        ),
      ),
    );
    // #enddocregion look
  }
}

class const UnreadDot({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GlassDynamicColor.resolve(GlassColors.systemBlue, context),
      shape: BoxShape.circle,
    ),
    child: const SizedBox.square(dimension: 10),
  );
}
// #enddocregion

const demo = Demo(child: InboxPage(), frame: DemoFrame.phone, height: 640);
