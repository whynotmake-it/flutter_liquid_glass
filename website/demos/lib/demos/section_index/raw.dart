import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TripYears(final Map<String, List<Photo>> years, {super.key})
    extends StatelessWidget {
  static const _strip = GlassSectionIndexMetrics(
    width: 64,
    titlePitch: 44,
    touchPitch: 44,
  );

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassSectionIndex(
    titles: [...years.keys],
    metrics: _strip,
    inset: 0,
    titleBuilder: (context, details) => Text(
      details.title,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
    backgroundBuilder: (context, details) => Center(
      child: SizedBox(
        width: 52,
        height: _strip.titlePitch * years.length + 16,
        child: GlassSurface(
          glass: details.states.contains(WidgetState.pressed)
              ? const Glass.regular(tint: Color(0x80FFB020))
              : const Glass.regular(),
          child: const SizedBox.expand(),
        ),
      ),
    ),
    child: _Photos(years),
  );
  // #enddocregion look
}

class const _Photos(final Map<String, List<Photo>> years)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      for (final photos in years.values)
        GlassSectionIndexTarget(
          sliver: SliverList.list(
            children: [
              for (final photo in photos)
                Image(image: photo.image, height: 240, fit: BoxFit.cover),
            ],
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: TripYears({
    "'22": [Photo.dunes, Photo.city],
    "'23": [Photo.coast, Photo.alpine],
    "'24": [Photo.bloom, Photo.dunes],
    "'25": [Photo.aurora, Photo.coast],
    "'26": [Photo.city, Photo.alpine, Photo.bloom],
  }),
  frame: DemoFrame.bare,
  width: 560,
  height: 400,
);
