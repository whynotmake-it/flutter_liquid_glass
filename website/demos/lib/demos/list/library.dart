import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SongsPage({super.key}) extends StatelessWidget {
  static const _first = ['Slow', 'Paper', 'North', 'Quiet', 'Last', 'Blue'];
  static const _second = ['Harbor', 'Winter', 'Static', 'Morning', 'Season'];
  static const _artists = ['Low Tide', 'Ines Vale', 'The Ferns', 'Okto'];

  static String _title(int i) =>
      '${_first[i % _first.length]} ${_second[i % _second.length]}';

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(
      largeTitle: Text('Songs'),
      largeSubtitle: Text('5,200 songs'),
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.shuffle),
          semanticLabel: 'Shuffle',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarItem.prominent(
          icon: const Icon(CupertinoIcons.play_fill),
          semanticLabel: 'Play',
          onPressed: () {},
        ),
      ],
    ),
    // #docregion look
    child: GlassContentScroll(
      child: CustomScrollView(
        slivers: [
          SliverSafeArea(
            sliver: GlassSliverListSection(
              layout: GlassListLayout.plain,
              itemCount: 5200,
              itemBuilder: (context, i) => GlassListRow(
                leading: Cover(Photo.values[i % Photo.values.length]),
                title: Text(_title(i)),
                subtitle: Text(_artists[i % _artists.length]),
                onPressed: () {},
              ),
            ),
          ),
        ],
      ),
    ),
    // #enddocregion look
  );
}

class const Cover(final Photo photo, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(8),
    child: Image(
      image: photo.image,
      width: 44,
      height: 44,
      fit: BoxFit.cover,
    ),
  );
}
// #enddocregion

const demo = Demo(child: SongsPage(), frame: DemoFrame.phone);
