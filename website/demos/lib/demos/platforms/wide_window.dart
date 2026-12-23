import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrailsApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      GlassTab(
        id: 'trails',
        icon: const Icon(CupertinoIcons.map),
        label: const Text('Trails'),
        builder: (context) => const TrailsPage(),
        detailPlaceholderBuilder: (context) => const TrailPage('Cala Morell'),
      ),
      GlassTab(
        id: 'saved',
        icon: const Icon(CupertinoIcons.heart),
        label: const Text('Saved'),
        builder: (context) => const TrailPage('Cala Morell'),
      ),
      GlassTab(
        id: 'you',
        icon: const Icon(CupertinoIcons.person),
        label: const Text('You'),
        builder: (context) => const TrailPage('Cala Morell'),
      ),
    ],
  );
}

class const TrailsPage({super.key}) extends StatelessWidget {
  static const _trails = [
    ('Cala Morell', '9 km'),
    ('Tide pools', '4 km'),
    ('Lighthouse', '12 km'),
    ('Pine ridge', '7 km'),
    ('Salt flats', '5 km'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Trails')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final (name, length) in _trails)
                GlassListRow(
                  title: Text(name),
                  detail: Text(length),
                  onPressed: () => GlassTabStack.of(context).push(
                    GlassPage(title: name, child: TrailPage(name)),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const TrailPage(final String name, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Save',
          onPressed: () {},
        ),
      ],
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Photo.coast.image, fit: BoxFit.cover),
        Align(
          alignment: const Alignment(0, 0.9),
          child: GlassButton(
            onPressed: () {},
            child: Text('Walk to $name'),
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

class const _TitleBarRoom({required final Widget child})
    extends StatelessWidget {
  static const _insets = EdgeInsets.only(top: 14);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: _insets, viewPadding: _insets),
    child: child,
  );
}

const demo = Demo(
  child: _TitleBarRoom(child: TrailsApp()),
  frame: DemoFrame.window,
  zoom: 0.94,
);
