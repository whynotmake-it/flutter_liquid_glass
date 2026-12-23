import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CameraRollPage({super.key}) extends StatefulWidget {
  @override
  State<CameraRollPage> createState() => _CameraRollPageState();
}

class _CameraRollPageState() extends State<CameraRollPage> {
  static const _albums = {
    Photo.coast: 'Big Sur',
    Photo.alpine: 'Dolomites',
    Photo.dunes: 'Merzouga',
    Photo.bloom: 'Garden',
  };

  var _photo = Photo.coast;

  void _show(Photo photo) => setState(() => _photo = photo);

  void _next() {
    final photos = _albums.keys.toList();
    _show(photos[(photos.indexOf(_photo) + 1) % photos.length]);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    // #docregion look
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.square_stack),
          semanticLabel: 'Albums',
          menuChildren: [
            for (final MapEntry(key: photo, value: name) in _albums.entries)
              GlassMenuItem(
                title: name,
                state: photo == _photo
                    ? GlassMenuItemState.on
                    : GlassMenuItemState.off,
                onPressed: () => _show(photo),
              ),
          ],
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.forward_end),
          semanticLabel: 'Next photo',
          onPressed: _next,
          menuChildren: [
            GlassMenuItem(
              title: 'Back to the first',
              icon: const Icon(CupertinoIcons.backward_end),
              onPressed: () => _show(_albums.keys.first),
            ),
            GlassMenuItem(
              title: 'Play as slides',
              icon: const Icon(CupertinoIcons.play),
              onPressed: () {},
            ),
          ],
        ),
      ],
    ),
    // #enddocregion look
    child: Image(image: _photo.image, fit: BoxFit.cover),
  );
}
// #enddocregion

const demo = Demo(
  child: CameraRollPage(),
  frame: DemoFrame.phone,
  height: 480,
);
