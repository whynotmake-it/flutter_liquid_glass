import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

/// A page of photos in as many columns as fit.
class const PhotoGrid(final String title, {final int from = 0, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(largeTitle: Text(title)),
    child: GlassContentScroll(
      child: GridView.extent(
        maxCrossAxisExtent: 230,
        mainAxisSpacing: 3,
        crossAxisSpacing: 3,
        children: [
          for (var i = 0; i < 24; i++)
            Image(
              image: Photo.values[(from + i * 5) % Photo.values.length].image,
              fit: BoxFit.cover,
              alignment: Alignment((i % 3) - 1.0, (i % 2) - 0.5),
            ),
        ],
      ),
    ),
  );
}
