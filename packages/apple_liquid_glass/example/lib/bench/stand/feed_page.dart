import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A feed: photo cards on a plain page, each with a glass caption over its
/// photo and a glass button in its corner, which scroll with it.
class const FeedPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Garden feed')),
    child: GlassContentScroll(
      child: ListView.builder(
        padding:
            const EdgeInsets.symmetric(horizontal: 16) +
            MediaQuery.paddingOf(context),
        itemCount: 40,
        itemBuilder: (context, index) => _Post(index),
      ),
    ),
  );
}

class const _Post(final int index) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: 300,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(
              image: Wallpaper.values[index % Wallpaper.values.length].image,
              fit: BoxFit.cover,
            ),
            Positioned(
              top: 12,
              right: 12,
              child: GlassButton(
                onPressed: () {},
                child: const Icon(CupertinoIcons.heart),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: GlassSurface(
                shape: const LiquidRoundedSuperellipse(radius: 18),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text('Bed ${index + 1}, this morning'),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
