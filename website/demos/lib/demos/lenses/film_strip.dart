import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const FilmStrip({super.key}) extends StatefulWidget {
  @override
  State<FilmStrip> createState() => _FilmStripState();
}

class _FilmStripState() extends State<FilmStrip> {
  static const _shots = [
    ('Coast', Photo.coast),
    ('Bloom', Photo.bloom),
    ('Dunes', Photo.dunes),
    ('Aurora', Photo.aurora),
  ];
  static const _end = Radius.circular(38);
  var _shot = 0;

  @override
  // #docregion look
  Widget build(BuildContext context) => SizedBox(
    width: 340,
    child: RawGlassSelector(
      itemCount: _shots.length,
      selectedIndex: _shot,
      onChanged: (shot) => setState(() => _shot = shot),
      semanticLabel: 'Photo',
      itemLabels: [for (final (name, _) in _shots) name],
      layout: const SegmentedSelectorLayout(
        metrics: GlassSegmentedMetrics(height: 76, inset: 0, padding: 0),
      ),
      itemBuilder: (context, item) => ClipRRect(
        borderRadius: BorderRadius.horizontal(
          left: item.index == 0 ? _end : Radius.zero,
          right: item.index == _shots.length - 1 ? _end : Radius.zero,
        ),
        child: Image(
          image: _shots[item.index].$2.image,
          fit: BoxFit.cover,
          width: 85,
          height: 76,
          color: item.states.contains(WidgetState.selected)
              ? null
              : const Color(0x66000000),
          colorBlendMode: BlendMode.srcATop,
        ),
      ),
      builder: (context, details) => Stack(
        children: [
          Positioned.fill(
            child: GlassSurface.live(
              frame: details.body,
              child: const SizedBox.expand(),
            ),
          ),
          details.items(
            lens: GlassSurface.live(
              role: GlassRole.lens,
              lensContent: details.lensContent,
              frame: details.lens,
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: FilmStrip(),
  height: 260,
  zoom: 2,
);
