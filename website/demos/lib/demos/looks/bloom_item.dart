import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/bloom_item.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PicturePage({super.key}) extends StatefulWidget {
  @override
  State<PicturePage> createState() => _PicturePageState();
}

class _PicturePageState() extends State<PicturePage> {
  static const _clear = Color(0x00FFFFFF);
  static const _ink = Color(0xFF7A1F3D);

  var _liked = false;
  var _kept = true;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: const Color(0x00000000),
    toolbar: GlassToolbar(
      itemBuilder: (context, details) => BloomItem(details: details),
      items: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarItem(
          icon: Icon(CupertinoIcons.heart, color: _liked ? _ink : null),
          semanticLabel: 'Like',
          selected: _liked,
          tint: _liked ? _clear : null,
          onPressed: () => setState(() => _liked = !_liked),
        ),
        GlassBarItem(
          icon: Icon(CupertinoIcons.bookmark, color: _kept ? _ink : null),
          semanticLabel: 'Keep',
          selected: _kept,
          tint: _kept ? _clear : null,
          onPressed: () => setState(() => _kept = !_kept),
        ),
      ],
    ),
    child: const Align(
      alignment: Alignment(0, -0.35),
      child: PhotoText('Cala Sirena', size: 28, weight: FontWeight.w700),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: PicturePage(),
  backdrop: Backdrop.coast,
  height: 380,
  zoom: 2.2,
  padding: EdgeInsets.zero,
);
