import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const GuideApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    action: GlassTabBarAction(
      icon: const Icon(CupertinoIcons.plus),
      semanticLabel: 'New trip',
      onPressed: () {},
    ),
    tabs: [
      GlassTab(
        id: 'guides',
        icon: const Icon(CupertinoIcons.compass),
        selectedIcon: const Icon(CupertinoIcons.compass_fill),
        label: const Text('Guides'),
        builder: (context) => const Guides(),
      ),
      GlassTab(
        id: 'trips',
        icon: const Icon(CupertinoIcons.map),
        selectedIcon: const Icon(CupertinoIcons.map_fill),
        label: const Text('Trips'),
        builder: (context) => const Guides(),
      ),
    ],
  );
}

class const Guides({super.key}) extends StatelessWidget {
  static const _guides = [
    (Photo.dunes, 'Idir', 'Erg Chebbi'),
    (Photo.alpine, 'Owen', 'Lake Louise'),
    (Photo.coast, 'Marta', 'Cala Morell'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    child: GlassContentScroll(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final (photo, name, place) in _guides)
            GestureDetector(
              onTap: () => GlassTabStack.of(context).push(
                GlassPage<void>(child: Chat(photo, name)),
              ),
              child: Container(
                height: 290,
                padding: const EdgeInsets.all(20),
                alignment: Alignment.bottomLeft,
                decoration: BoxDecoration(
                  image: DecorationImage(image: photo.image, fit: BoxFit.cover),
                ),
                child: Text(
                  '$name, $place',
                  style: const TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    shadows: [Shadow(blurRadius: 24)],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class const Chat(final Photo photo, final String name, {super.key})
    extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    hidesTabBar: true,
    resizeToAvoidBottomInset: false,
    navigationBar: GlassNavigationBar(title: Text(name)),
    child: GlassKeyboardBar(
      bar: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: GlassContainer(
          slot: GlassTabBar.maybeSlotOf(context),
          spacing: 8,
          child: Row(
            children: [
              const Expanded(
                child: GlassIsland(
                  id: 'field',
                  child: MessageField(),
                ),
              ),
              const SizedBox(width: 8),
              RawGlassButton(
                semanticLabel: 'Send',
                onPressed: () {},
                builder: (context, details) => GlassIsland.live(
                  id: 'send',
                  frame: details.body,
                  states: details.statesListenable,
                  child: details.label,
                ),
                child: const SizedBox.square(
                  dimension: 50,
                  child: Icon(CupertinoIcons.arrow_up, size: 22),
                ),
              ),
            ],
          ),
        ),
      ),
      child: Messages(photo),
    ),
  );
  // #enddocregion look
}

class const MessageField({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    child: GlassTextField(
      placeholder: 'Message',
      style: GlassTextFieldStyle(borderStyle: GlassTextFieldBorderStyle.none),
    ),
  );
}

class const Messages(final Photo photo, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      image: DecorationImage(
        image: photo.image,
        fit: BoxFit.cover,
        colorFilter: ColorFilter.mode(
          GlassDynamicColor.resolve(
            GlassColors.systemBackground,
            context,
          ).withValues(alpha: 0.5),
          BlendMode.srcOver,
        ),
      ),
    ),
    child: GlassContentScroll(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 90, 16, 120),
        children: const [
          Bubble('Is the path open this week?', mine: true),
          Bubble('It is. I walked it this morning.'),
          Bubble('How long is it?', mine: true),
          Bubble('Three hours, and there is no shade. Start before seven.'),
        ],
      ),
    ),
  );
}

class const Bubble(final String text, {final bool mine = false, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: ShapeDecoration(
        color: GlassDynamicColor.resolve(
          mine ? GlassColors.systemBlue : GlassColors.systemGray5,
          context,
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 17,
          color: mine ? const Color(0xFFFFFFFF) : null,
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: GuideApp(), frame: DemoFrame.phone);
