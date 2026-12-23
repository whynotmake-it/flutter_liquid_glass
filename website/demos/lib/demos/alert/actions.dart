import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const CloseDrawing({super.key}) extends StatelessWidget {
  void _save() {}

  void _discard() {}

  // #docregion look
  void _ask(BuildContext context) => showGlassAlert(
    context: context,
    title: const Text('Save the drawing?'),
    message: const Text('You changed it 3 minutes ago.'),
    actions: [
      GlassAlertAction(
        isDefaultAction: true,
        onPressed: _save,
        child: const Text('Save'),
      ),
      GlassAlertAction.destructive(
        onPressed: _discard,
        child: const Text('Discard changes'),
      ),
      const GlassAlertAction.cancel(child: Text('Keep drawing')),
    ],
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => _ask(context),
    child: const Text('Close'),
  );
}
// #enddocregion

const demo = Demo(
  child: CloseDrawing(),
  backdrop: Backdrop.bloom,
  height: 460,
  zoom: 1.4,
);
