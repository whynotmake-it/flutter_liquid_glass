import 'package:apple_liquid_glass_example/looks/hold_button.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const KayakLock({super.key}) extends StatefulWidget {
  @override
  State<KayakLock> createState() => _KayakLockState();
}

class _KayakLockState() extends State<KayakLock> {
  var _locked = true;

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(-0.45, 0),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // #docregion look
        HoldButton(
          semanticLabel: _locked ? 'Unlock kayak 12' : 'Lock kayak 12',
          color: _locked ? const Color(0xFFE8483F) : const Color(0xFF1FAF5A),
          diameter: 84,
          onConfirmed: () => setState(() => _locked = !_locked),
          child: Icon(
            _locked ? CupertinoIcons.lock_fill : CupertinoIcons.lock_open_fill,
          ),
        ),
        // #enddocregion look
        const SizedBox(height: 14),
        const PhotoText('Kayak 12', size: 19, weight: FontWeight.w700),
        const SizedBox(height: 2),
        PhotoText(
          _locked ? 'Hold to unlock' : 'Unlocked, 2 h left',
          weight: FontWeight.w500,
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: KayakLock(),
  backdrop: Backdrop.coast,
  height: 380,
  zoom: 2.1,
  padding: EdgeInsets.all(12),
);
