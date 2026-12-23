import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TrashButton({super.key}) extends StatelessWidget {
  // #docregion look
  void _ask(BuildContext button) => showGlassActionSheet(
    context: button,
    anchor: GlassAnchor.context(button),
    message: const Text('Remove "Slow tide"?'),
    actions: const [
      GlassAlertAction(child: Text('Remove download')),
      GlassAlertAction.destructive(child: Text('Delete from library')),
      GlassAlertAction.cancel(child: Text('Cancel')),
    ],
  );

  @override
  Widget build(BuildContext context) => Builder(
    builder: (button) => GlassButton(
      semanticLabel: 'Remove',
      onPressed: () => _ask(button),
      child: const Icon(CupertinoIcons.trash),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: Align(alignment: Alignment(0, 0.9), child: TrashButton()),
  backdrop: Backdrop.aurora,
  height: 460,
  zoom: 1.4,
);
