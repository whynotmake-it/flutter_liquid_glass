import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/looks/sprout_refresh.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const BedsPage({super.key}) extends StatelessWidget {
  static const _beds = [
    (Photo.bloom, 'Cut flowers', 'In bloom, 31% moist'),
    (Photo.coast, 'Sea kale', 'Two leaves up, 44% moist'),
    (Photo.alpine, 'Rock garden', 'Asleep, 18% moist'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Beds')),
    child: GlassContentScroll(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SproutRefreshControl(
            onRefresh: () =>
                Future<void>.delayed(const Duration(milliseconds: 2300)),
          ),
          SliverSafeArea(
            top: false,
            sliver: SliverList.list(
              children: [
                for (final (photo, name, state) in _beds)
                  _BedCard(photo, name, state),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class const _BedCard(final Photo photo, final String name, final String state)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: GlassDynamicColor.resolve(
          GlassColors.secondarySystemGroupedBackground,
          context,
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(24),
            child: Image(
              image: photo.image,
              width: double.infinity,
              height: 130,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlassDefaultTextStyle(
                  role: GlassTextRole.headline,
                  child: Text(name),
                ),
                GlassDefaultTextStyle(
                  role: GlassTextRole.subheadline,
                  child: Text(state),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: BedsPage(), frame: DemoFrame.phone);
