import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Poem({super.key}) extends StatefulWidget {
  @override
  State<Poem> createState() => _PoemState();
}

class _PoemState() extends State<Poem> {
  static const _verses = [
    ('The lamp is out,', 0.04),
    ('the window pales,', 0.97),
    ('a kettle hums', 0.12),
    ('and it is day.', 0.9),
  ];

  final _scroll = ScrollController();
  final _luma = ValueNotifier<double>(_verses.first.$2);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_readLuma);
    // The indicator finds the list's scroll position when it is built again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _luma.dispose();
    super.dispose();
  }

  // #docregion look
  void _readLuma() {
    final position = _scroll.position;
    final along = (position.pixels / position.maxScrollExtent).clamp(0, 0.999);
    _luma.value = _verses[(along * _verses.length).floor()].$2;
  }

  @override
  Widget build(BuildContext context) => GlassScrollIndicator(
    controller: _scroll,
    luma: _luma,
    child: ListView(
      controller: _scroll,
      children: [
        for (final (line, luma) in _verses) _Verse(line, luma: luma),
      ],
    ),
  );
  // #enddocregion look
}

class const _Verse(final String line, {required final double luma})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 130,
    alignment: Alignment.center,
    color: Color.from(alpha: 1, red: luma, green: luma, blue: luma),
    child: Text(
      line,
      style: TextStyle(
        fontSize: 20,
        color: luma < 0.5 ? const Color(0xFFF2EDE4) : const Color(0xFF23201B),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: Poem(),
  frame: DemoFrame.bare,
  width: 560,
  height: 340,
  zoom: 2,
);
