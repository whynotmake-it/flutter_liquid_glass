import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/day_track.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

/// A tab bar whose lens takes the color of the season it slides over.
///
/// A `GlassTabBarStyle.builder` swaps the lens alone: the body, the drag, the
/// magnified tabs and the semantics stay the bar's.
class const SeasonBar({
  required final GlassSelectorDetails details,

  /// How many tabs the bar has.
  required final int tabs,
  super.key,
}) extends StatelessWidget {
  static const _seasons = [
    Color(0xFF2FA866),
    Color(0xFFF5A623),
    Color(0xFFE5533D),
    Color(0xFF4A7BD9),
    Color(0xFF9B59D0),
  ];

  /// The style that puts it into a bar of [tabs].
  static GlassTabBarStyle styleFor(int tabs) => GlassTabBarStyle(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const Color(0xFFFFFFFF)
          : null,
    ),
    builder: (context, details) => SeasonBar(details: details, tabs: tabs),
  );

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final seasons = _seasons.sublist(0, tabs);
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned.fill(child: GlassSelectorBody(details: details)),
          Positioned.fill(
            child: CustomPaint(
              painter: _SeasonPainter(
                lens: details.lens,
                seasons: seasons,
                direction: direction,
              ),
            ),
          ),
          details.items(
            lens: GlassSurface.live(
              role: GlassRole.lens,
              lensContent: details.lensContent,
              frame: MotionSelection(() {
                final lens = details.lens.value;
                return lens.copyWith(
                  tint: _seasonOf(lens, box.biggest, seasons, direction),
                );
              }),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

Color _seasonOf(
  GlassFrame lens,
  Size size,
  List<Color> seasons,
  TextDirection direction,
) => colorAlong(
  seasons,
  lensPosition(lens, size, seasons.length, direction),
);

// The season under a lifted lens, which is clear glass and wears no tint of
// its own: the lens bends the color's edge as it bends the tabs.
class const _SeasonPainter({
  required final ValueListenable<GlassFrame> lens,
  required final List<Color> seasons,
  required final TextDirection direction,
}) extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = lens.value;
    final rect = frame.rect;
    if (rect == null || frame.lift <= 0) return;
    final season = rect.deflate(5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(season, Radius.circular(season.height / 2)),
      Paint()
        ..color = _seasonOf(
          frame,
          size,
          seasons,
          direction,
        ).withValues(alpha: 0.8 * frame.lift.clamp(0, 1)),
    );
  }

  @override
  bool shouldRepaint(_SeasonPainter oldDelegate) =>
      lens != oldDelegate.lens ||
      seasons != oldDelegate.seasons ||
      direction != oldDelegate.direction;
}
