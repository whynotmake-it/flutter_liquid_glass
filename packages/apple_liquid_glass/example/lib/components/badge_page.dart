import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassBadge` on the bench, over an icon.
class const BadgePage({super.key}) extends StatefulWidget {
  @override
  State<BadgePage> createState() => _BadgePageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassBadge as it ships.'),
  style(
    'Style',
    'GlassBadgeStyle: the fill and the text in color, a weight of your own.',
  ),
  dot(
    'Dot',
    'GlassBadgeStyle.indicatorOnly: small enough for a corner, while a '
        'screen reader still reads the count.',
  ),
}

enum _Kind() {
  count,
  text,
  dot,
}

class _BadgePageState() extends State<BadgePage> {
  static const _sun = Color(0xFFFFCC00);
  static const _ink = Color(0xFF2B2F4A);

  var _kind = _Kind.count;
  var _count = 3.0;

  Widget _badge(_Level level) {
    final style = switch (level) {
      _Level.ios => null,
      _Level.style => const GlassBadgeStyle(
        backgroundColor: _sun,
        foregroundColor: _ink,
        textStyle: TextStyle(fontWeight: FontWeight.w800),
      ),
      _Level.dot => const GlassBadgeStyle(
        indicatorOnly: true,
        indicatorSize: 12,
      ),
    };
    return switch (_kind) {
      _Kind.count => GlassBadge.count(_count.round(), style: style),
      _Kind.text => GlassBadge.text('New', style: style),
      _Kind.dot => GlassBadge.indicator(style: style),
    };
  }

  Widget _on(IconData icon, Widget badge, {double size = 40}) => Stack(
    clipBehavior: Clip.none,
    children: [
      Icon(icon, size: size),
      Positioned(left: size * 0.62, top: -size * 0.14, child: badge),
    ],
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassBadge',
    summary: 'A count, a word or a dot that asks for a look.',
    stageHeight: 150,
    levels: _Level.values,
    builder: (context, level) =>
        _on(CupertinoIcons.bell_fill, _badge(level), size: 56),
    preview: (context, level) => _badge(level),
    onReset: () => setState(() {
      _kind = _Kind.count;
      _count = 3;
    }),
    knobs: [
      BenchChoice<_Kind>(
        'Kind',
        value: _kind,
        options: const {
          _Kind.count: 'Count',
          _Kind.text: 'Text',
          _Kind.dot: 'Dot',
        },
        onChanged: (kind) => setState(() => _kind = kind),
      ),
      BenchAmount(
        'Count',
        value: _count,
        max: 120,
        shows: (count) => '${count.round()}',
        onChanged: (count) => setState(() => _count = count),
      ),
    ],
    notes: const [
      BenchNote(
        'Zero shows nothing',
        icon: CupertinoIcons.eye_slash_fill,
        'A count of zero and an empty text draw no badge, so an app passes '
            'the number it has.',
      ),
    ],
    uses: [
      BenchUse(
        'In a list',
        'At the end of a row, or over its icon. A tab of a GlassTabBar and a '
            'GlassBarButton take one as their badge.',
        flush: true,
        child: GlassListSection(
          children: [
            GlassListRow(
              leading: const SettingsIcon(
                icon: CupertinoIcons.tray_fill,
                color: GlassColors.systemBlue,
              ),
              title: const Text('Inbox'),
              accessories: [
                GlassListAccessory.custom(GlassBadge.count(_count.round())),
              ],
            ),
            GlassListRow(
              leading: _on(
                CupertinoIcons.leaf_arrow_circlepath,
                const GlassBadge.indicator(
                  style: GlassBadgeStyle(indicatorSize: 10),
                ),
                size: 28,
              ),
              title: const Text('Compost'),
            ),
          ],
        ),
      ),
    ],
  );
}
