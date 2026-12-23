import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
enum ReaderTheme(final Brightness? brightness) {
  system(null),
  light(Brightness.light),
  dark(Brightness.dark),
}

class const ReaderLook({super.key}) extends StatefulWidget {
  @override
  State<ReaderLook> createState() => _ReaderLookState();
}

class _ReaderLookState() extends State<ReaderLook> {
  var _theme = ReaderTheme.system;
  var _tint = 0.0;

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: GlassTraitsOverrideData(
      brightness: _theme.brightness,
      glassSliderPosition: _tint,
    ),
    // #enddocregion look
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const PageTools(),
        GlassSurface(
          shape: const LiquidRoundedSuperellipse(radius: 28),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 14,
              children: [
                GlassSegmentedControl<ReaderTheme>(
                  groupValue: _theme,
                  onChanged: (theme) => setState(() => _theme = theme),
                  segments: const [
                    GlassSegment(
                      value: ReaderTheme.system,
                      label: Text('System'),
                    ),
                    GlassSegment(
                      value: ReaderTheme.light,
                      label: Text('Light'),
                    ),
                    GlassSegment(value: ReaderTheme.dark, label: Text('Dark')),
                  ],
                ),
                GlassSlider(
                  value: _tint,
                  semanticLabel: 'Glass',
                  minimumValueLabel: const Text('Clear'),
                  maximumValueLabel: const Text('Tinted'),
                  onChanged: (tint) => setState(() => _tint = tint),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class const PageTools({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (final (icon, label) in const [
        (CupertinoIcons.chevron_back, 'Back'),
        (CupertinoIcons.textformat_size, 'Text size'),
        (CupertinoIcons.search, 'Search'),
        (CupertinoIcons.bookmark, 'Bookmark'),
      ])
        GlassButton(
          onPressed: () {},
          semanticLabel: label,
          style: const GlassButtonStyle(controlSize: GlassControlSize.large),
          child: Icon(icon),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 340, child: ReaderLook()),
  backdrop: Backdrop.alpine,
  height: 420,
  zoom: 1.6,
);
