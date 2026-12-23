import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SyncButton({super.key}) extends StatefulWidget {
  @override
  State<SyncButton> createState() => _SyncButtonState();
}

class _SyncButtonState() extends State<SyncButton> {
  var _syncing = false;

  // #docregion look
  Future<void> _sync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _syncing = false);
  }

  @override
  Widget build(BuildContext context) => GlassButton.prominent(
    onPressed: _sync,
    loading: _syncing,
    child: Text(_syncing ? 'Syncing' : 'Sync now'),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SyncButton(),
  backdrop: Backdrop.alpine,
  height: 240,
  zoom: 2.4,
);
