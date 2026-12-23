import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:flutter/widgets.dart';

/// A chat over a photo as an app writes it: a list whose rows paint a face
/// and a name beside the glass of their message and their button.
class const RowsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Greenhouse chat')),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Wallpaper.bloom.image, fit: BoxFit.cover),
        SafeArea(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: 90,
            itemBuilder: (context, index) => _Message(index),
          ),
        ),
      ],
    ),
  );
}

class const _Message(final int index) extends StatelessWidget {
  static const _faces = [
    Color(0xFFCC4488),
    Color(0xFF3366CC),
    Color(0xFF44AA66),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      spacing: 8,
      children: [
        DecoratedBox(
          decoration: ShapeDecoration(
            color: _faces[index % _faces.length],
            shape: const CircleBorder(),
          ),
          child: const SizedBox.square(dimension: 36),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text('Gardener $index'),
              GlassSurface(
                shape: const LiquidRoundedSuperellipse(radius: 18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Text('Watered ${index % 5 + 1} beds today'),
                ),
              ),
            ],
          ),
        ),
        GlassButton(onPressed: () {}, child: const Text('Reply')),
      ],
    ),
  );
}
