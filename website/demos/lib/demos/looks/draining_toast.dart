import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/draining_toast.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LetterBox({super.key}) extends StatefulWidget {
  @override
  State<LetterBox> createState() => _LetterBoxState();
}

class _LetterBoxState() extends State<LetterBox> {
  static const _stays = Duration(milliseconds: 3400);

  var _archived = false;

  void _archive() {
    setState(() => _archived = true);
    showGlassToast(
      context: context,
      duration: _stays,
      builder: (context, toast) => DrainingToast(
        message: 'Moved to Archive',
        action: 'Undo',
        duration: _stays,
        onAction: () {
          toast.dismiss();
          setState(() => _archived = false);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: _archived ? null : _archive,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        const Icon(CupertinoIcons.archivebox_fill, size: 20),
        Text(_archived ? 'Archived' : 'Archive the letter'),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, 0.5), child: LetterBox()),
  height: 380,
  zoom: 2,
);
