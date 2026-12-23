import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const JournalPage({super.key}) extends StatefulWidget {
  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState() extends State<JournalPage> {
  // #docregion look
  final _write = MotionSource();

  void _compose() => Navigator.of(context).push(
    GlassPageRoute<void>(
      source: _write,
      builder: (context) => const EntryPage(),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Journal')),
    toolbar: GlassToolbar(
      items: [
        const GlassBarSpacer.flexible(),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.square_pencil),
          semanticLabel: 'Write',
          zoomSource: _write,
          onPressed: _compose,
        ),
      ],
    ),
    child: const Entries(),
  );
  // #enddocregion look
}

class const Entries({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassContentScroll(
    child: ListView(
      children: [
        for (final (photo, day) in const [
          (Photo.coast, 'Sunday'),
          (Photo.bloom, 'Saturday'),
          (Photo.alpine, 'Friday'),
        ])
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(22),
                  child: Image(
                    image: photo.image,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                Text(day),
              ],
            ),
          ),
      ],
    ),
  );
}

class const EntryPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Monday')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.dunes.image, height: 240, fit: BoxFit.cover),
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Up the dune before breakfast. The sand was still cold.',
              style: TextStyle(fontSize: 22, height: 1.4),
            ),
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(child: JournalPage(), frame: DemoFrame.phone, height: 620);
