import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SendLater({super.key}) extends StatefulWidget {
  @override
  State<SendLater> createState() => _SendLaterState();
}

class _SendLaterState() extends State<SendLater> {
  static const _grace = Duration(seconds: 4);

  Timer? _sending;
  DateTime? _tapped;

  @override
  void dispose() {
    _sending?.cancel();
    super.dispose();
  }

  void _send() {
    _sending = Timer(_grace, () => setState(() => _tapped = null));
    setState(() => _tapped = DateTime.now());
  }

  void _undo() {
    _sending?.cancel();
    setState(() => _tapped = null);
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: 20,
    children: [
      // #docregion look
      Expanded(
        child: switch (_tapped) {
          final tapped? => GlassProgressView.timer(
            start: tapped,
            end: tapped.add(_grace),
            label: const Text('Sending to Ines'),
            semanticLabel: 'Time left to undo',
          ),
          null => const Text('Dinner on Friday?'),
        },
      ),
      // #enddocregion look
      GlassButton(
        onPressed: _tapped == null ? _send : _undo,
        child: Text(_tapped == null ? 'Send' : 'Undo'),
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 340, height: 60, child: SendLater()),
  height: 220,
  zoom: 1.8,
);
