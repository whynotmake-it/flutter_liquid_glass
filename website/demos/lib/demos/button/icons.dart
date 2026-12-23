import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Transport({super.key}) extends StatefulWidget {
  @override
  State<Transport> createState() => _TransportState();
}

class _TransportState() extends State<Transport> {
  var _playing = false;

  // #docregion look
  Widget _round(IconData icon, String label, VoidCallback onPressed) =>
      GlassButton(
        onPressed: onPressed,
        semanticLabel: label,
        style: GlassButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(48),
        ),
        child: Icon(icon),
      );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      _round(CupertinoIcons.backward_fill, 'Previous', () {}),
      _round(
        _playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
        _playing ? 'Pause' : 'Play',
        () => setState(() => _playing = !_playing),
      ),
      _round(CupertinoIcons.forward_fill, 'Next', () {}),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Transport(),
  backdrop: Backdrop.city,
  height: 260,
  zoom: 2.2,
);
