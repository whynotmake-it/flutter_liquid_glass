import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DocumentPage({super.key}) extends StatelessWidget {
  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      title: const Text('Lease 2027'),
      titleMenu: [
        GlassMenuItem(
          title: 'Rename',
          icon: const Icon(CupertinoIcons.pencil),
          onPressed: () {},
        ),
        GlassMenuItem(
          title: 'Move',
          icon: const Icon(CupertinoIcons.folder),
          onPressed: () {},
        ),
        GlassMenuItem(
          title: 'Print',
          icon: const Icon(CupertinoIcons.printer),
          onPressed: () {},
        ),
      ],
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.share),
          semanticLabel: 'Share',
          onPressed: () {},
        ),
      ],
    ),
    child: const GlassContentScroll(child: Paper()),
  );
  // #enddocregion look
}

class const Paper({super.key}) extends StatelessWidget {
  static const _clauses = [
    'The tenant keeps the garden as it was found, hedges included, and may '
        'plant what they like behind the shed.',
    'The key to the cellar stays with the landlord. There is a second key. '
        'It is under the third pot.',
    'The rent is due on the first. If the first is a Sunday, the second will '
        'do.',
    'The bathtub is older than this agreement and outlives it.',
  ];

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      Image(image: Photo.city.image, height: 200, fit: BoxFit.cover),
      for (final (index, clause) in _clauses.indexed)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Text(
            '${index + 1}. $clause',
            style: const TextStyle(fontSize: 17, height: 1.4),
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: DocumentPage(), frame: DemoFrame.phone, height: 480);
