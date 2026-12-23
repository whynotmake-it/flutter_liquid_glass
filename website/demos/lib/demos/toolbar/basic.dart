import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoPage({super.key}) extends StatefulWidget {
  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState() extends State<PhotoPage> {
  var _liked = false;
  var _editing = false;

  List<GlassBarEntry> get _viewing => [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.share),
      semanticLabel: 'Share',
      onPressed: () {},
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton(
      key: const ValueKey('like'),
      icon: Icon(_liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart),
      semanticLabel: 'Favorite',
      tint: _liked ? GlassColors.systemPink : null,
      onPressed: () => setState(() => _liked = !_liked),
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.info),
      semanticLabel: 'Details',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.slider_horizontal_3),
      semanticLabel: 'Edit',
      onPressed: () => setState(() => _editing = true),
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.trash),
      semanticLabel: 'Delete',
      onPressed: () {},
    ),
  ];

  List<GlassBarEntry> get _tools => [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.crop),
      semanticLabel: 'Crop',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.slider_horizontal_3),
      semanticLabel: 'Light',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.wand_stars),
      semanticLabel: 'Enhance',
      onPressed: () {},
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton.prominent(
      label: const Text('Done'),
      onPressed: () => setState(() => _editing = false),
    ),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      style: GlassNavigationBar.styleFrom(brightness: Brightness.dark),
      title: const Text('Big Sur'),
    ),
    toolbar: GlassToolbar(items: _editing ? _tools : _viewing),
    child: Image(image: Photo.coast.image, fit: BoxFit.cover),
  );
}
// #enddocregion

const demo = Demo(child: PhotoPage(), frame: DemoFrame.phone);
