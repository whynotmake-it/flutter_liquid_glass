import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const AlbumActions({super.key}) extends StatefulWidget {
  @override
  State<AlbumActions> createState() => _AlbumActionsState();
}

class _AlbumActionsState() extends State<AlbumActions> {
  var _playing = false;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      GlassButton(
        onPressed: () => setState(() => _playing = true),
        child: const Text('Shuffle'),
      ),
      GlassButton.prominent(
        onPressed: () => setState(() => _playing = !_playing),
        child: Text(_playing ? 'Pause' : 'Play'),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: AlbumActions(),
  backdrop: Backdrop.aurora,
  height: 300,
  zoom: 2,
);
