import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NewAlbum({super.key}) extends StatefulWidget {
  @override
  State<NewAlbum> createState() => _NewAlbumState();
}

class _NewAlbumState() extends State<NewAlbum> {
  final _name = TextEditingController();
  final _hasName = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _name.addListener(() => _hasName.value = _name.text.trim().isNotEmpty);
  }

  @override
  void dispose() {
    _name.dispose();
    _hasName.dispose();
    super.dispose();
  }

  // #docregion look
  Future<void> _create() async {
    _name.clear();
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('New album'),
      message: const Text('Name it, you can change it later.'),
      textFields: [GlassAlertTextField(controller: _name, placeholder: 'Name')],
      actions: [
        const GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction(
          isDefaultAction: true,
          enabledListenable: _hasName,
          child: const Text('Create'),
        ),
      ],
    );
    if (chosen == null || chosen.isCancel) return;
    debugPrint('Created ${_name.text}.');
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) =>
      GlassButton(onPressed: _create, child: const Text('New album'));
}
// #enddocregion

const demo = Demo(
  child: NewAlbum(),
  backdrop: Backdrop.coast,
  height: 460,
  zoom: 1.5,
);
