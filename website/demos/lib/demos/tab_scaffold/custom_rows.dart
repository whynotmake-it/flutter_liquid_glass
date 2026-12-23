import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_window.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Expeditions({super.key}) extends StatelessWidget {
  static const _tabs = [
    ('Erg Chebbi', CupertinoIcons.sun_max, Photo.dunes),
    ('Lake Louise', CupertinoIcons.triangle, Photo.alpine),
    ('Cala Morell', CupertinoIcons.drop, Photo.coast),
  ];

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    layout: const GlassTabLayoutPolicy.desktop(),
    // #docregion look
    sidebarHeader: const Padding(
      padding: EdgeInsets.fromLTRB(10, 0, 10, 12),
      child: Text(
        'Expeditions',
        maxLines: 1,
        softWrap: false,
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      ),
    ),
    sidebarRowBuilder: (context, row) {
      final index = row.index;
      if (index == null) return GlassTabSidebarRow(details: row);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: PhotoRow(
          photo: _tabs[index].$3,
          selected: row.selected,
          open: row.open,
          title: row.destination.label,
        ),
      );
    },
    // #enddocregion look
    tabs: [
      for (final (name, glyph, photo) in _tabs)
        GlassTab(
          id: name,
          icon: Icon(glyph),
          label: Text(name),
          builder: (context) => Image(
            image: photo.image,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
    ],
  );
}

class const PhotoRow({
  required final Photo photo,
  required final bool selected,
  required final double open,
  required final Widget title,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 44 + 52 * open,
    padding: const EdgeInsets.all(12),
    alignment: Alignment.bottomLeft,
    decoration: ShapeDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(18),
        side: selected
            ? const BorderSide(color: Color(0xFFFFFFFF), width: 3)
            : BorderSide.none,
      ),
    ),
    child: Opacity(
      opacity: open,
      child: DefaultTextStyle.merge(
        maxLines: 1,
        softWrap: false,
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 17,
          fontWeight: FontWeight.w600,
          shadows: [Shadow(blurRadius: 12)],
        ),
        child: title,
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: TitleBarRoom(child: Expeditions()),
  frame: DemoFrame.window,
  height: 560,
);
