import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DeleteTrip({super.key}) extends StatelessWidget {
  // #docregion look
  Future<void> _ask(BuildContext context) async {
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('Delete this trip?'),
      message: const Text('Its 48 photos stay in your library.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction.destructive(child: Text('Delete')),
      ],
    );
    if (chosen?.isDestructive ?? false) debugPrint('The trip is gone.');
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => _ask(context),
    child: const Text('Delete trip'),
  );
}
// #enddocregion

const demo = Demo(
  child: DeleteTrip(),
  backdrop: Backdrop.alpine,
  height: 420,
  zoom: 1.5,
);
