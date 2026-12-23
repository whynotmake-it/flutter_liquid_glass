import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Library({super.key}) extends StatefulWidget {
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState() extends State<Library> {
  static const _albums = {
    'Low Tide': (Photo.coast, ['Undertow', 'Salt Road', 'Harbor Lights']),
    'Night Bus': (Photo.city, ['Last Stop', 'Neon', 'Window Seat']),
    'Greenhouse': (Photo.bloom, ['Seedling', 'Fern', 'Glass Roof']),
  };

  // #docregion look
  String? _album;
  String? _song;

  Widget _columns() => GlassSplitView(
    primary: AlbumsPage(
      _albums.keys,
      selected: _album,
      onOpen: (album) => setState(() {
        _album = album;
        _song = null;
      }),
    ),
    secondary: const EmptyPage('Choose an album'),
    secondaryPages: [
      if (_album case final album?) ...[
        GlassPage(
          key: ValueKey(album),
          title: album,
          child: SongsPage(
            album,
            _albums[album]!.$2,
            onOpen: (song) => setState(() => _song = song),
          ),
        ),
        if (_song case final song?)
          GlassPage(
            key: ValueKey('$album/$song'),
            title: song,
            child: SongPage(song, _albums[album]!.$1),
          ),
      ],
    ],
    onDidRemoveSecondaryPage: (page) => setState(() {
      if (page.key == ValueKey(_album)) {
        _album = null;
      } else {
        _song = null;
      }
    }),
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => _columns();
}
// #enddocregion

class const AlbumsPage(
  final Iterable<String> albums, {
  required final String? selected,
  required final ValueChanged<String> onOpen,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Albums')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final album in albums)
                GlassListRow(
                  leading: const Icon(CupertinoIcons.music_albums),
                  title: Text(album),
                  selected: album == selected,
                  onPressed: () => onOpen(album),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const SongsPage(
  final String album,
  final List<String> songs, {
  required final ValueChanged<String> onOpen,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: Text(album),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.shuffle),
          semanticLabel: 'Shuffle',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final song in songs)
                GlassListRow(
                  title: Text(song),
                  accessories: const [GlassListAccessory.disclosureIndicator()],
                  onPressed: () => onOpen(song),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const SongPage(final String song, final Photo cover, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: Text(song),
        trailing: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.heart),
            semanticLabel: 'Love',
            onPressed: () {},
          ),
        ],
      ),
      child: SizedBox.expand(
        child: Image(image: cover.image, fit: BoxFit.cover),
      ),
    ),
  );
}

class const EmptyPage(final String text, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(),
    child: Center(
      child: Text(
        text,
        style: TextStyle(
          fontSize: 20,
          color: GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
  );
}

const demo = Demo(
  child: Library(),
  frame: DemoFrame.window,
  height: 520,
);
