import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const AlbumCard({super.key}) extends StatefulWidget {
  @override
  State<AlbumCard> createState() => _AlbumCardState();
}

class _AlbumCardState() extends State<AlbumCard> {
  final _source = MotionSource(debugLabel: 'album');

  void _open() => showGlassSheet<void>(
    context: context,
    source: _source,
    semanticLabel: 'Slow tide',
    builder: (context) => const Album(),
  );

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(-0.7, -0.6),
    child: Semantics(
      button: true,
      child: GestureDetector(
        onTap: _open,
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(22),
          child: GlassZoomSource(
            source: _source,
            borderRadius: BorderRadius.circular(22),
            child: Image(
              image: Photo.aurora.image,
              semanticLabel: 'Slow tide',
              width: 170,
              height: 170,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    ),
  );
}

class const Album({super.key}) extends StatelessWidget {
  static const _songs = ['Slow tide', 'Northbound', 'Low orbit', 'Small hours'];

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.zero,
    children: [
      Image(image: Photo.aurora.image, height: 330, fit: BoxFit.cover),
      GlassListSection(
        children: [
          for (final song in _songs)
            GlassListRow(title: Text(song), onPressed: () {}),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: AlbumCard(),
  frame: DemoFrame.phone,
  height: 620,
);
