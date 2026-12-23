import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Album({super.key}) extends StatefulWidget {
  @override
  State<Album> createState() => _AlbumState();
}

class _AlbumState() extends State<Album> {
  var _page = 1;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageControl(
    count: 5,
    page: _page,
    onChanged: (page) => setState(() => _page = page),
    semanticLabel: 'Album',
    style: GlassPageControlStyle(
      builder: (context, details) => GlassSurface(
        glass: const Glass.clear(),
        states: details.statesListenable,
        child: GlassPageControlIndicators(
          details: details,
          pageIndicatorColor: const Color(0x73FFFFFF),
          platterColor: const Color(0x00FFFFFF),
          platterIndicatorColor: const Color(0x73FFFFFF),
        ),
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Album(),
  backdrop: Backdrop.city,
  height: 260,
  zoom: 3.4,
);
