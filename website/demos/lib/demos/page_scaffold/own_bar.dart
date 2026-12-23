import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const ArticlePage({super.key}) extends StatelessWidget {
  static const _paragraphs = [
    'The dunes at Merzouga move about three meters a year. The camp moves '
        'with them, a little behind.',
    'You walk up the lee side after four, when the sand has given its heat '
        'back, and you sit down before you think you should.',
    'The light goes orange, then a color nobody has agreed on a name for. '
        'It takes eleven minutes. Nobody says anything.',
    'On the way down the sand sounds like a plane that never lands. The '
        'guides say the grains are all of one size.',
    'At night the stars reach the ground on every side, which they do not do '
        'at home, and the tea is too sweet and exactly right.',
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Sand')),
    toolbar: const PreferredSize(
      preferredSize: Size.fromHeight(62),
      child: ReadingBar(),
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.dunes.image, height: 260, fit: BoxFit.cover),
          for (final (index, paragraph) in _paragraphs.indexed) ...[
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                paragraph,
                style: const TextStyle(fontSize: 19, height: 1.45),
              ),
            ),
            if (index == 1)
              Image(image: Photo.aurora.image, height: 300, fit: BoxFit.cover),
          ],
        ],
      ),
    ),
  );
}

// #docregion look
class const ReadingBar({super.key}) extends StatelessWidget {
  static double _read(MotionScroll scroll) => switch (scroll.metrics) {
    final metrics? when metrics.maxScrollExtent > 0 =>
      (metrics.pixels / metrics.maxScrollExtent).clamp(0.0, 1.0),
    _ => 0,
  };

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 0, 28, 14),
    child: GlassSurface(
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: ValueListenableBuilder(
            valueListenable: GlassContentScroll.maybeFollowedOf(context)!,
            builder: (context, scroll, _) => scroll == null
                ? const SizedBox()
                : ValueListenableBuilder(
                    valueListenable: scroll.select(_read),
                    builder: (context, read, _) => Row(
                      spacing: 14,
                      children: [
                        Expanded(child: GlassProgressView(value: read)),
                        Text('${(4 - 4 * read).ceil()} min left'),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}
// #enddocregion look
// #enddocregion

const demo = Demo(child: ArticlePage(), frame: DemoFrame.phone);
