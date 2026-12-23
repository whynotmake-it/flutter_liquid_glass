import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A packet of seeds, as [SeedPackets] lays it out.
class const SeedPacket(
  final String name,
  final String when,
  final Color color,
);

/// A list of paper packets to put in the order they are sown in: each is a
/// `RawGlassListRow`, and `RawGlassList` moves them under a finger.
class const SeedPackets({
  required final List<SeedPacket> packets,
  required final void Function(int from, int to) onReorder,
  required final ValueChanged<SeedPacket> onPressed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomScrollView(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    clipBehavior: Clip.none,
    slivers: [
      RawGlassList(
        ids: [for (final packet in packets) packet.name],
        onReorderItem: onReorder,
        itemBuilder: (context, id) {
          final packet = packets.firstWhere((packet) => packet.name == id);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: _Packet(packet, () => onPressed(packet)),
          );
        },
      ),
    ],
  );
}

class const _Packet(final SeedPacket packet, final VoidCallback onPressed)
    extends StatelessWidget {
  static const _paper = Color(0xFFFBF3E2);
  static const _ink = Color(0xFF4A3B2A);

  @override
  Widget build(BuildContext context) => RawGlassListRow(
    onPressed: onPressed,
    builder: (context, details) {
      final lift = RawGlassList.liftOf(context);
      return AnimatedBuilder(
        animation: Listenable.merge([details.highlight, lift]),
        builder: (context, child) {
          final lifted = lift?.value ?? 0;
          final pressed = details.highlight.value;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.rotationZ(-0.025 * lifted)
              ..scaleByDouble(
                1 + 0.04 * lifted - 0.02 * pressed,
                1 + 0.04 * lifted - 0.02 * pressed,
                1,
                1,
              ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                boxShadow: [
                  BoxShadow(
                    color: _ink.withValues(alpha: 0.16 + 0.14 * lifted),
                    blurRadius: 6 + 14 * lifted,
                    offset: Offset(0, 2 + 8 * lifted),
                  ),
                ],
              ),
              child: child,
            ),
          );
        },
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 60,
                  child: ColoredBox(
                    color: packet.color,
                    child: const Icon(
                      CupertinoIcons.tree,
                      color: _paper,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        packet.name,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        packet.when,
                        style: TextStyle(
                          color: _ink.withValues(alpha: 0.65),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                RawGlassReorderHandle(
                  semanticLabel: 'Move ${packet.name}',
                  child: SizedBox.square(
                    dimension: 52,
                    child: Center(
                      child: GlassListRowMark.reorder(
                        color: _ink.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
