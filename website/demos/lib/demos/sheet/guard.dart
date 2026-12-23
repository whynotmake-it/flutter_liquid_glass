import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NotesPage({super.key}) extends StatelessWidget {
  // #docregion look
  Future<void> _write(BuildContext context) => showGlassSheet<void>(
    context: context,
    isDismissible: false,
    onDismissAttempt: () => _askToDiscard(context),
    semanticLabel: 'New note',
    builder: (context) => const NoteDraft(),
  );

  Future<void> _askToDiscard(BuildContext context) async {
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('Discard this note?'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Keep')),
        GlassAlertAction.destructive(child: Text('Discard')),
      ],
    );
    if (chosen?.isDestructive ?? false) {
      if (context.mounted) Navigator.of(context).pop();
    }
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => _write(context),
      child: const Text('New note'),
    ),
  );
}

class const NoteDraft({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('New note'),
      trailing: [
        GlassBarItem.prominent(
          icon: const Icon(CupertinoIcons.checkmark),
          semanticLabel: 'Save',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: ListView(
      children: const [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Text(
            'The ferns by the north window have three new leaves. Move the '
            'smallest pot out of the draught before the weekend.\n\n'
            'Buy: clay pots, 2 bags of bark, a mister that works.',
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: NotesPage(),
  frame: DemoFrame.phone,
  backdrop: Backdrop.bloom,
  height: 660,
);
