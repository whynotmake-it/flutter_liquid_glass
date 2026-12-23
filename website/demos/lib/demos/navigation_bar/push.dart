import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const InboxPage({super.key}) extends StatelessWidget {
  static const _mail = [
    ('Mira', 'The kiln is free on Friday', '09:12'),
    ('Ferry office', 'Your crossing leaves an hour later', '08:40'),
    ('Jonas', 'Photos from the ridge', 'Yesterday'),
    ('Library', 'Two books are due on Monday', 'Yesterday'),
    ('Ada', 'I found the recipe', 'Sunday'),
    ('Allotment', 'Water is back on', 'Saturday'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    // #docregion look
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Inbox'),
      leading: [GlassBarButton(label: const Text('Edit'), onPressed: () {})],
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.square_pencil),
          semanticLabel: 'New message',
          onPressed: () {},
        ),
      ],
    ),
    // #enddocregion look
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (from, subject, sent) in _mail)
            GlassListRow(
              title: Text(from),
              subtitle: Text(subject),
              detail: Text(sent),
              onPressed: () => Navigator.of(context).push(
                GlassPageRoute<void>(
                  builder: (context) =>
                      MessagePage(from: from, subject: subject),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class const MessagePage({
  required final String from,
  required final String subject,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: Text(from),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.flag),
          semanticLabel: 'Flag',
          onPressed: () {},
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.square_pencil),
          semanticLabel: 'New message',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.dunes.image, height: 220, fit: BoxFit.cover),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(subject, style: const TextStyle(fontSize: 22)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Come after ten, the door sticks. Bring the tall vase and '
              'something for lunch. I have the tea.',
              style: TextStyle(fontSize: 17, height: 1.45),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: InboxPage(), frame: DemoFrame.phone, height: 560);
