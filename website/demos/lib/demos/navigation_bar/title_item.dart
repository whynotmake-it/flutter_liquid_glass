import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ChatPage({super.key}) extends StatelessWidget {
  static const _messages = [
    ('The ferry is on time for once', false),
    ('Which deck?', true),
    ('Top, by the lifeboats. Bring a coat', false),
    ('And the thermos?', true),
    ('Obviously the thermos', false),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    // #docregion look
    navigationBar: GlassNavigationBar(
      title: const Text('Mira'),
      titleItem: GlassBarItem.custom(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            ClipOval(
              child: Image(
                image: Photo.bloom.image,
                width: 32,
                height: 32,
                fit: BoxFit.cover,
              ),
            ),
            const Flexible(child: Text('Mira', maxLines: 1)),
          ],
        ),
      ),
      leading: [
        GlassBarButton(
          icon: const GlassBackChevron(),
          semanticLabel: 'Back',
          onPressed: () {},
        ),
      ],
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.video_camera),
          semanticLabel: 'Call',
          onPressed: () {},
        ),
      ],
    ),
    // #enddocregion look
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.coast.image, height: 190, fit: BoxFit.cover),
          for (final (text, mine) in _messages)
            Align(
              alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
                decoration: BoxDecoration(
                  color: mine
                      ? const Color(0xFF0A84FF)
                      : const Color(0x33808080),
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Text(
                  text,
                  style: mine
                      ? const TextStyle(color: Color(0xFFFFFFFF))
                      : null,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: ChatPage(), frame: DemoFrame.phone, height: 420);
