import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PhotoViewer({super.key}) extends StatefulWidget {
  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState() extends State<PhotoViewer> {
  final _photos = [Photo.coast, Photo.bloom, Photo.dunes, Photo.alpine];

  void _delete() {
    final photo = _photos.first;
    setState(() => _photos.remove(photo));
    showGlassToast(
      context: context,
      builder: (context, toast) => GlassToast(
        icon: const Icon(CupertinoIcons.trash),
        title: const Text('Photo deleted'),
        action: GlassButton.plain(
          onPressed: () {
            toast.dismiss();
            setState(() => _photos.insert(0, photo));
          },
          child: const Text('Undo'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: SizedBox.expand(
          key: ValueKey(_photos.first),
          child: Image(image: _photos.first.image, fit: BoxFit.cover),
        ),
      ),
      Align(
        alignment: const Alignment(0, 0.9),
        child: GlassButton(
          onPressed: _photos.length > 1 ? _delete : null,
          semanticLabel: 'Delete photo',
          child: const Icon(CupertinoIcons.trash),
        ),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: PhotoViewer(), frame: DemoFrame.phone);
