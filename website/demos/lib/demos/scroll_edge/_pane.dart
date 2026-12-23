import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// Pages side by side, each in a navigator of its own: the bars of one
/// navigator share their items.
class const Panes(final List<Widget> pages, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF8E9A97),
    child: Row(
      spacing: 2,
      children: [
        for (final page in pages)
          Expanded(
            child: ClipRect(
              child: HeroControllerScope.none(
                child: Navigator(
                  onGenerateInitialRoutes: (_, _) => [
                    GlassPageRoute<void>(builder: (context) => page),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
