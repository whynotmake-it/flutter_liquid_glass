import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

/// What the pages of this area search.
enum Place(final String label, final String note, final Photo photo) {
  chebbi('Erg Chebbi', 'Morocco, April', Photo.dunes),
  morell('Cala Morell', 'Spain, May', Photo.coast),
  louise('Lake Louise', 'Canada, July', Photo.alpine),
  osaka('Dotonbori', 'Japan, May', Photo.city),
  tromso('Kvaloya', 'Norway, December', Photo.aurora),
  lisse('Keukenhof', 'Netherlands, May', Photo.bloom);

  bool matches(String query) =>
      '$label $note'.toLowerCase().contains(query.trim().toLowerCase());
}

class const PlaceCard(final Place place, {super.key}) extends StatelessWidget {
  static const _shade = [Shadow(blurRadius: 18)];

  @override
  Widget build(BuildContext context) => Container(
    height: 250,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      image: DecorationImage(image: place.photo.image, fit: BoxFit.cover),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassDefaultTextStyle(
          role: GlassTextRole.title2,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontWeight: FontWeight.w700,
            shadows: _shade,
          ),
          child: Text(place.label),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.subheadline,
          style: const TextStyle(color: Color(0xFFFFFFFF), shadows: _shade),
          child: Text(place.note),
        ),
      ],
    ),
  );
}
