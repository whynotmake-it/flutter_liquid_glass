import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Metronome({super.key}) extends StatefulWidget {
  @override
  State<Metronome> createState() => _MetronomeState();
}

class _MetronomeState() extends State<Metronome> {
  static const _slowest = 40;
  static final _tempos = [for (var bpm = _slowest; bpm <= 208; bpm++) '$bpm'];

  final _wheel = FixedExtentScrollController();
  var _bpm = 72;

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  // #docregion look
  Future<void> _turnTo(int bpm) async {
    await _wheel.animateToItem(
      bpm - _slowest,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOutCubic,
    );
    if (mounted) setState(() => _bpm = bpm);
  }

  Widget _picker() => GlassPicker(
    columns: [
      GlassPickerColumn(
        titles: _tempos,
        value: _bpm - _slowest,
        onChanged: (row) => setState(() => _bpm = _slowest + row),
        scrollController: _wheel,
        semanticLabel: 'Beats per minute',
      ),
    ],
  );
  // #enddocregion look

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _picker(),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 12,
        children: [
          for (final (name, bpm) in const [
            ('Adagio', 72),
            ('Andante', 92),
            ('Allegro', 132),
          ])
            GlassButton(onPressed: () => _turnTo(bpm), child: Text(name)),
        ],
      ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 340, child: Metronome()),
  height: 440,
  zoom: 1.3,
);
