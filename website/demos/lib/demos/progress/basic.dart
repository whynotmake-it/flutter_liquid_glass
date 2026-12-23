import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const OfflineMap({super.key}) extends StatefulWidget {
  @override
  State<OfflineMap> createState() => _OfflineMapState();
}

class _OfflineMapState() extends State<OfflineMap> {
  static const _size = 412.0;

  Timer? _chunks;
  var _loaded = 0.0;

  @override
  void dispose() {
    _chunks?.cancel();
    super.dispose();
  }

  void _download() {
    _chunks = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      setState(() => _loaded = (_loaded + 96).clamp(0, _size));
      if (_loaded == _size) timer.cancel();
    });
  }

  void _remove() {
    _chunks?.cancel();
    setState(() => _loaded = 0);
  }

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 26),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Row(
        spacing: 20,
        children: [
          Expanded(
            child: GlassProgressView(
              value: _loaded,
              total: _size,
              label: const Text('Sahara, offline'),
              currentValueLabel: Text('${_loaded.round()} of 412 MB'),
              semanticLabel: 'Offline map',
            ),
          ),
          GlassButton.prominent(
            onPressed: _loaded == 0 ? _download : _remove,
            child: Text(_loaded == 0 ? 'Get' : 'Remove'),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 400, child: OfflineMap()),
  backdrop: Backdrop.dunes,
  height: 320,
  zoom: 1.6,
);
