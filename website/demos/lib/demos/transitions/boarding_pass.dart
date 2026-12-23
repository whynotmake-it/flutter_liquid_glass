import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BoardingPass({super.key}) extends StatefulWidget {
  @override
  State<BoardingPass> createState() => _BoardingPassState();
}

class _BoardingPassState() extends State<BoardingPass> {
  // #docregion look
  final _height = MotionValue<double>(70);
  late final _details = MotionSelection(
    () => Ramp.fraction(_height.value, 90, 190),
  );

  void _toggle() => withSpring(
    Spring.snappy,
    () => _height.target = _height.target == 70 ? 190 : 70,
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      GestureDetector(
        onTap: _toggle,
        child: MotionTransition(
          height: _height,
          borderRadius: BorderRadius.circular(20),
          child: _Pass(details: _details),
        ),
      ),
      const _Stub('Gate opens at 18:05'),
      const _Stub('Seat 14A, window'),
    ],
  );
  // #enddocregion look
}
// #enddocregion

const _white = Color(0xFFFFFFFF);
const _pale = Color(0xB3FFFFFF);

class const _Pass({required final MotionSelection<double> details})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => OverflowBox(
    alignment: Alignment.topCenter,
    minHeight: 190,
    maxHeight: 190,
    child: ColoredBox(
      color: const Color(0xFF1F5EFF),
      child: SizedBox(
        width: 290,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            spacing: 18,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _City('LIS', 'Lisbon'),
                  _City('OSL', 'Oslo', end: true),
                ],
              ),
              MotionTransition(opacity: details, child: const _Bars()),
            ],
          ),
        ),
      ),
    ),
  );
}

class const _City(
  final String code,
  final String name, {
  final bool end = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    children: [
      Text(
        code,
        style: const TextStyle(
          fontSize: 24,
          height: 1.1,
          fontWeight: FontWeight.w700,
          color: _white,
        ),
      ),
      Text(name, style: const TextStyle(fontSize: 12, color: _pale)),
    ],
  );
}

class const _Bars() extends StatelessWidget {
  static const _widths = '3122131223112213223112312231221321123';

  @override
  Widget build(BuildContext context) => Container(
    height: 92,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _white,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, width) in _widths.split('').indexed)
          Expanded(
            flex: int.parse(width),
            child: ColoredBox(
              color: i.isEven ? const Color(0xFF0A1B4D) : _white,
            ),
          ),
      ],
    ),
  );
}

class const _Stub(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 290,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF12357F),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(text, style: const TextStyle(fontSize: 14, color: _white)),
  );
}

const demo = Demo(
  child: FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.topCenter,
    child: SizedBox(
      width: 290,
      height: 300,
      child: Align(alignment: Alignment.topCenter, child: BoardingPass()),
    ),
  ),
  height: 480,
  zoom: 1.35,
);
