import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

const records = [
  (Photo.aurora, 'Polar Night', 'Vesterhav'),
  (Photo.bloom, 'Small Gardens', 'Ana Ruiz'),
  (Photo.city, 'Last Train', 'Kobo'),
  (Photo.coast, 'Tide Tables', 'The Harbours'),
  (Photo.dunes, 'Heat Maps', 'Sahel Trio'),
  (Photo.alpine, 'Thin Air', 'Lena Moos'),
];

/// A shelf of records, two in a row.
class const Records(final String title, {final int from = 0, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    child: GlassContentScroll(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 14),
            sliver: SliverToBoxAdapter(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 140),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.86,
              children: [
                for (var i = 0; i < 10; i++)
                  Record(records[(from + i) % records.length]),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class const Record(final (Photo, String, String) record, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (photo, title, artist) = record;
    return Container(
      padding: const EdgeInsets.all(14),
      alignment: Alignment.topLeft,
      decoration: ShapeDecoration(
        image: DecorationImage(image: photo.image, fit: BoxFit.cover),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 14,
          shadows: [Shadow(blurRadius: 16)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(artist),
          ],
        ),
      ),
    );
  }
}
