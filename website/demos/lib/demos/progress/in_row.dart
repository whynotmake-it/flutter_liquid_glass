import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BackupRow({super.key}) extends StatefulWidget {
  @override
  State<BackupRow> createState() => _BackupRowState();
}

class _BackupRowState() extends State<BackupRow> {
  Timer? _backup;
  var _running = false;

  @override
  void dispose() {
    _backup?.cancel();
    super.dispose();
  }

  void _start() {
    _backup?.cancel();
    _backup = Timer(const Duration(seconds: 2), () {
      setState(() => _running = false);
    });
    setState(() => _running = true);
  }

  @override
  Widget build(BuildContext context) => GlassListSection(
    footer: const Text('Photos and notes, to your own server.'),
    children: [
      // #docregion look
      GlassListRow(
        leading: const Icon(CupertinoIcons.cloud_upload_fill),
        title: const Text('Back up now'),
        onPressed: _running ? null : _start,
        accessories: [
          GlassListAccessory.custom(
            GlassActivityIndicator(
              animating: _running,
              semanticLabel: 'Backing up',
            ),
          ),
        ],
      ),
      // #enddocregion look
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 380, child: BackupRow()),
  height: 260,
  zoom: 1.6,
);
