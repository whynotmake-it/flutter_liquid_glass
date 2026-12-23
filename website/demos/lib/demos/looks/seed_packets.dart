import 'package:apple_liquid_glass_example/looks/seed_packets.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SowingOrder({super.key}) extends StatefulWidget {
  @override
  State<SowingOrder> createState() => _SowingOrderState();
}

class _SowingOrderState() extends State<SowingOrder> {
  final _packets = [
    const SeedPacket('Sweet pea', 'Soak, then sow in March', Color(0xFF8E5AA8)),
    const SeedPacket('Cosmos', 'Under glass from April', Color(0xFFD96C8A)),
    const SeedPacket('Basil', 'After the last frost', Color(0xFF5B9A4B)),
    const SeedPacket('Squash', 'Straight outside in May', Color(0xFFE0903A)),
  ];

  @override
  Widget build(BuildContext context) => SeedPackets(
    packets: _packets,
    onReorder: (from, to) => setState(
      () => _packets.insert(to, _packets.removeAt(from)),
    ),
    onPressed: (packet) {},
  );
}
// #enddocregion

const demo = Demo(
  child: SowingOrder(),
  backdrop: Backdrop.color(Color(0xFFB98A5E), dark: Color(0xFF3A2A1E)),
  height: 520,
  zoom: 1.65,
  padding: EdgeInsets.symmetric(horizontal: 36, vertical: 12),
);
