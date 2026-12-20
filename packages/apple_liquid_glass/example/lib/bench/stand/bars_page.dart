import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

GlassBarItem _item(IconData icon, String label) =>
    GlassBarItem(icon: Icon(icon), semanticLabel: label, onPressed: () {});

/// A mailbox with a navigation bar of four items and a toolbar of five over
/// a long list. Its Letter row pushes a page with bars of its own, its Photo
/// row a page with no toolbar, which hides the toolbar until it pops.
class const BarsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      automaticallyImplyLeading: false,
      leading: [_item(CupertinoIcons.line_horizontal_3_decrease, 'Filter')],
      title: const Text('Inbox'),
      trailing: [
        _item(CupertinoIcons.tray, 'Mailboxes'),
        _item(CupertinoIcons.folder, 'Move'),
        _item(CupertinoIcons.ellipsis_circle, 'More'),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        _item(CupertinoIcons.trash, 'Trash'),
        _item(CupertinoIcons.archivebox, 'Archive'),
        const GlassBarSpacer.flexible(),
        _item(CupertinoIcons.reply, 'Reply'),
        _item(CupertinoIcons.flag, 'Flag'),
        const GlassBarSpacer(),
        _item(CupertinoIcons.square_pencil, 'Compose'),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Letter'),
                onPressed: () => Navigator.of(context).push(
                  GlassPageRoute<void>(
                    builder: (context) => const BarsLetterPage(),
                  ),
                ),
              ),
              GlassListRow(
                title: const Text('Photo'),
                onPressed: () => Navigator.of(context).push(
                  GlassPageRoute<void>(
                    builder: (context) => const BarsPhotoPage(),
                  ),
                ),
              ),
            ],
          ),
          GlassListSection(
            children: [
              for (var i = 1; i <= 60; i++)
                GlassListRow(
                  title: Text('Message $i'),
                  subtitle: const Text('Tomorrow at the greenhouse'),
                  onPressed: () {},
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// A letter with bars of its own, pushed over [BarsPage].
class const BarsLetterPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('From Ana'),
      trailing: [
        _item(CupertinoIcons.chevron_up, 'Previous'),
        _item(CupertinoIcons.chevron_down, 'Next'),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        _item(CupertinoIcons.trash, 'Trash'),
        const GlassBarSpacer.flexible(),
        _item(CupertinoIcons.reply, 'Reply'),
        _item(CupertinoIcons.square_pencil, 'Compose'),
      ],
    ),
    child: const Center(child: Text('Dear reader,')),
  );
}

/// A photo with a navigation bar and no toolbar, pushed over [BarsPage]:
/// its toolbar hides.
class const BarsPhotoPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Coast')),
    child: Image(image: Wallpaper.coast.image, fit: BoxFit.cover),
  );
}
