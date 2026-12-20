import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const TabScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    tabs: [
      for (final (title, icon, photos) in const [
        (
          'Places',
          CupertinoIcons.photo_on_rectangle,
          [
            Wallpaper.alpine,
            Wallpaper.bloom,
            Wallpaper.dunes,
            Wallpaper.coast,
            Wallpaper.aurora,
          ],
        ),
        (
          'Trips',
          CupertinoIcons.map,
          [Wallpaper.coast, Wallpaper.city, Wallpaper.alpine],
        ),
        (
          'Saved',
          CupertinoIcons.heart,
          [Wallpaper.aurora, Wallpaper.dunes, Wallpaper.city],
        ),
      ])
        GlassTab(
          id: title,
          icon: Icon(icon),
          label: Text(title),
          builder: (context) => GlassPageScaffold(
            backgroundColor: GlassColors.systemGroupedBackground,
            navigationBar: GlassNavigationBar(
              largeTitle: Text(title),
              trailing: [
                GlassBarItem(
                  icon: const Icon(CupertinoIcons.add),
                  semanticLabel: 'Add',
                  onPressed: () {},
                ),
              ],
            ),
            child: GlassContentScroll(
              child: Builder(
                builder: (context) => ListView(
                  padding:
                      MediaQuery.paddingOf(context) +
                      const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final photo in photos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _Card(photo),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class const _Card(final Wallpaper photo) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 190,
    child: ClipRSuperellipse(
      borderRadius: const BorderRadius.all(Radius.circular(26)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(image: photo.image, fit: BoxFit.cover),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: PhotoText(
                photo.title,
                size: 22,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class const MenuScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('City'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          menuChildren: [
            GlassMenuItem(
              title: 'Share',
              icon: const Icon(CupertinoIcons.share),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Save to trip',
              icon: const Icon(CupertinoIcons.map),
              onPressed: () {},
            ),
            GlassSubmenu(
              title: 'Sort by',
              subtitle: 'Date',
              icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
              children: [
                GlassMenuSection(
                  singleSelection: true,
                  children: [
                    for (final sort in const ['Date', 'Name', 'Distance'])
                      GlassMenuItem(title: sort, onPressed: () {}),
                  ],
                ),
              ],
            ),
            GlassMenuItem(
              title: 'Delete',
              icon: const Icon(CupertinoIcons.trash),
              destructive: true,
              onPressed: () => _askToDelete(context),
            ),
          ],
        ),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Like',
          onPressed: () {},
        ),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarItem.prominent(label: const Text('Edit'), onPressed: () {}),
      ],
    ),
    child: Image(
      image: Wallpaper.city.image,
      fit: BoxFit.cover,
      height: double.infinity,
    ),
  );
}

Future<void> _askToDelete(BuildContext context) => showGlassAlert(
  context: context,
  title: const Text('Delete this photo?'),
  message: const Text('It goes from all your trips.'),
  actions: [
    const GlassAlertAction.cancel(child: Text('Cancel')),
    GlassAlertAction(
      isDefaultAction: true,
      child: const Text('Keep'),
      onPressed: () {},
    ),
  ],
);

class const SheetScreen({super.key}) extends StatefulWidget {
  @override
  State<SheetScreen> createState() => _SheetScreenState();
}

class _SheetScreenState() extends State<SheetScreen> {
  final _source = MotionSource();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(image: Wallpaper.coast.image, fit: BoxFit.cover),
      Align(
        alignment: const Alignment(0, 0.9),
        child: GlassZoomSource(
          source: _source,
          child: GlassButton(
            style: GlassButton.styleFrom(controlSize: GlassControlSize.large),
            onPressed: () => showGlassSheet<void>(
              context: context,
              source: _source,
              detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
              largestUndimmedDetent: GlassSheetDetent.medium,
              showDragHandle: true,
              builder: (context) => const _Trip(),
            ),
            child: const Text('Plan a trip'),
          ),
        ),
      ),
    ],
  );
}

class const _Trip() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    controller: GlassSheet.scrollControllerOf(context),
    padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
    children: [
      const Text(
        'Coast',
        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 14),
      for (final (title, detail) in const [
        ('When', 'Fri, 2 Jul'),
        ('Nights', '3'),
      ])
        GlassListRow(title: Text(title), detail: Text(detail)),
      const SizedBox(height: 14),
      GlassButton.prominent(
        style: GlassButton.styleFrom(controlSize: GlassControlSize.large),
        onPressed: () {},
        child: const Text('Book'),
      ),
      const SizedBox(height: 20),
      for (final photo in const [Wallpaper.dunes, Wallpaper.alpine])
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _Card(photo),
        ),
    ],
  );
}
