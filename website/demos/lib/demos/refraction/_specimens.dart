import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

/// A row of glass over the same piece of [paper] each, with its value under
/// it: [child] is the row, whose glasses stand [tile] and [gap] apart.
class const Specimens({
  required final List<String> labels,
  required final Widget child,
  final Backdrop paper = Backdrop.grid,

  /// The paper under each glass, where they differ.
  final List<Backdrop>? papers,

  /// The paper as it is drawn whole, and the point of it, from its middle,
  /// that lies in the middle of every tile.
  final Size sheet = const Size(560, 400),
  final Offset at = Offset.zero,
  final Size tile = const Size(168, 168),
  final double gap = 12,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dark = GlassTraits.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        Backdrop.page.build(context),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: gap,
                        children: [
                          for (final (index, _) in labels.indexed)
                            _Tile(
                              paper: papers?[index] ?? paper,
                              sheet: sheet,
                              at: at,
                              size: tile,
                            ),
                        ],
                      ),
                      child,
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: gap,
                    children: [
                      for (final label in labels)
                        SizedBox(
                          width: tile.width,
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.25,
                              fontWeight: FontWeight.w500,
                              color: dark
                                  ? const Color(0xB3E6EFEB)
                                  : const Color(0xB310201C),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class const _Tile({
  required final Backdrop paper,
  required final Size sheet,
  required final Offset at,
  required final Size size,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final corner = size.center(Offset.zero) - sheet.center(Offset.zero) - at;
    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          children: [
            Positioned(
              left: corner.dx,
              top: corner.dy,
              width: sheet.width,
              height: sheet.height,
              child: paper.build(context),
            ),
          ],
        ),
      ),
    );
  }
}
