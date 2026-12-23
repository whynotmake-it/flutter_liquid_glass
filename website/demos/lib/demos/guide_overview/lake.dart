import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const LakePage({super.key}) extends StatefulWidget {
  @override
  State<LakePage> createState() => _LakePageState();
}

enum Walk(final String title, final String note) {
  shore('Shore', '4 km along the water, flat all the way.'),
  ridge('Ridge', '11 km, with 640 m of climbing.'),
  pass('Pass', '19 km. Start before seven.'),
}

class _LakePageState() extends State<LakePage> {
  var _walk = Walk.shore;
  var _saved = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      trailing: [
        GlassBarButton(
          icon: Icon(
            _saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
          ),
          semanticLabel: 'Save',
          onPressed: () => setState(() => _saved = !_saved),
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          menuChildren: [
            GlassMenuItem(
              title: 'Share',
              icon: const Icon(CupertinoIcons.share),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Open in Maps',
              icon: const Icon(CupertinoIcons.map),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Report a problem',
              icon: const Icon(CupertinoIcons.exclamationmark_bubble),
              onPressed: () {},
            ),
          ],
        ),
      ],
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: Photo.alpine.image, fit: BoxFit.cover),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            minimum: const EdgeInsets.all(16),
            child: GlassSurface(
              role: GlassRole.panel,
              shape: const LiquidRoundedSuperellipse(radius: 34),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    const Text(
                      'Lake Louise',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    GlassSegmentedControl<Walk>(
                      groupValue: _walk,
                      onChanged: (walk) => setState(() => _walk = walk),
                      segments: [
                        for (final walk in Walk.values)
                          GlassSegment(value: walk, label: Text(walk.title)),
                      ],
                    ),
                    Text(_walk.note),
                    GlassButton.prominent(
                      onPressed: () {},
                      child: const Text('Start walking'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
// #enddocregion

const demo = Demo(child: LakePage(), frame: DemoFrame.phone);
