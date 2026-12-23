import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/looks/day_track.dart';
import 'package:apple_liquid_glass_example/looks/hold_button.dart';
import 'package:apple_liquid_glass_example/looks/lamp_switch.dart';
import 'package:apple_liquid_glass_example/looks/mode_selector.dart';
import 'package:apple_liquid_glass_example/looks/sky_track.dart';
import 'package:apple_liquid_glass_example/looks/water_button.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// How deep a control is made one's own.
enum Level(final String title) {
  ios('As iOS draws it'),
  style('Restyled'),
  parts('Redrawn in part'),
  raw('Built from scratch'),
}

/// The controls of a [LevelColumn], from its top.
enum Control() {
  slider,
  switcher,
  segmented,
  button,
}

/// A slider, a switch, a segmented control and a button at one [Level].
class const LevelColumn(final Level level, {super.key}) extends StatefulWidget {
  static const size = Size(204, 382);

  @override
  State<LevelColumn> createState() => _LevelColumnState();
}

class _LevelColumnState() extends State<LevelColumn> {
  static const _white = Color(0xFFFFFFFF);
  static const _mint = Color(0xFF2FB47C);
  static const _violet = Color(0xFF7A5AF8);
  static const _moss = Color(0xFF2E7D4F);
  static const _modes = [
    Mode(CupertinoIcons.sun_max_fill, 'Day', Color(0xFFFF9500)),
    Mode(CupertinoIcons.moon_fill, 'Night', Color(0xFF5E5CE6)),
  ];

  final _tank = MotionValue<double>(0.3);
  var _value = 0.35;
  var _on = false;
  var _picked = 0;

  void _slide(double value) => setState(() => _value = value);
  void _turn(bool on) => setState(() => _on = on);
  void _pick(int index) => setState(() => _picked = index);
  void _pour() => withSpring(Spring.smooth, () => _tank.target = 0.85);

  Widget _slider() {
    if (widget.level == Level.raw) {
      return RawGlassSlider(
        value: _value,
        semanticLabel: 'Slider',
        onChanged: _slide,
        builder: (context, details) => GlassSurface.live(
          frame: details.track,
          role: GlassRole.track,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: _value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: const ColoredBox(color: Color(0xE6FFFFFF)),
            ),
          ),
        ),
      );
    }
    return GlassSlider(
      value: _value,
      ticks: widget.level == Level.parts ? 5 : 0,
      snapsToTicks: false,
      semanticLabel: 'Slider',
      onChanged: _slide,
      style: switch (widget.level) {
        Level.style => GlassSlider.styleFrom(activeTrackColor: _mint),
        Level.parts => GlassSliderStyle(
          builder: (context, details) => Stack(
            children: [
              Positioned.fill(
                child: GlassSliderTrack(
                  details: details,
                  inactiveColor: const Color(0x4DFF9500),
                  activeColor: const Color(0xFFFF9500),
                  tickColor: const Color(0xFFFF9500),
                ),
              ),
              Positioned.fill(child: GlassSliderThumb(details: details)),
            ],
          ),
        ),
        Level.ios || Level.raw => null,
      },
    );
  }

  Widget _switcher() => widget.level == Level.raw
      ? LampSwitch(
          value: _on,
          diameter: 56,
          semanticLabel: 'Switch',
          onChanged: _turn,
        )
      : GlassSwitch(
          value: _on,
          semanticLabel: 'Switch',
          onChanged: _turn,
          style: switch (widget.level) {
            Level.style => GlassSwitch.styleFrom(activeTrackColor: _violet),
            Level.parts => GlassSwitchStyle(
              builder: (context, details) => Stack(
                children: [
                  Positioned.fill(child: SkyTrack(details: details)),
                  GlassSwitchThumb(details: details),
                ],
              ),
            ),
            Level.ios || Level.raw => null,
          },
        );

  Widget _segmented() => widget.level == Level.raw
      ? ModeSelector(
          modes: _modes,
          selected: _picked,
          height: 60,
          semanticLabel: 'Segments',
          onChanged: _pick,
        )
      : GlassSegmentedControl<int>(
          segments: [
            for (final (index, mode) in _modes.indexed)
              GlassSegment(value: index, label: Text(mode.title)),
          ],
          groupValue: _picked,
          onChanged: _pick,
          style: switch (widget.level) {
            Level.style => GlassSegmentedControl.styleFrom(
              backgroundColor: _violet.withValues(alpha: 0.3),
              thumbColor: _violet,
            ),
            Level.parts => GlassSegmentedControl.styleFrom(
              foregroundColor: _white,
              builder: (context, details) => Stack(
                children: [
                  Positioned.fill(
                    child: DayTrack(
                      details: details,
                      skies: [DayTrack.hours[1], DayTrack.hours.last],
                    ),
                  ),
                  details.items(
                    lens: GlassSelectorLens(
                      details: details,
                      color: const Color(0x47FFFFFF),
                    ),
                  ),
                ],
              ),
            ),
            Level.ios || Level.raw => null,
          },
        );

  Widget _button() => widget.level == Level.raw
      ? HoldButton(
          semanticLabel: 'Button',
          color: const Color(0xFFFF453A),
          diameter: 68,
          onConfirmed: () {},
          child: const Icon(
            CupertinoIcons.trash,
            size: 26,
            color: Color(0xFFFF6961),
          ),
        )
      : GlassButton(
          onPressed: _pour,
          style: switch (widget.level) {
            Level.style => GlassButton.styleFrom(
              controlSize: GlassControlSize.large,
              shape: const LiquidRoundedSuperellipse(radius: 16),
              backgroundColor: _moss,
              foregroundColor: _white,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Level.parts => GlassButtonStyle(
              controlSize: GlassControlSize.large,
              builder: (context, details) => WaterBody(
                details: details,
                level: _tank,
                controlSize: GlassControlSize.large,
              ),
            ),
            Level.ios || Level.raw => GlassButton.styleFrom(
              controlSize: GlassControlSize.large,
            ),
          },
          child: const Text('Water now'),
        );

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: LevelColumn.size,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          PhotoText(widget.level.title, size: 17, weight: FontWeight.w700),
          const SizedBox(height: 14),
          for (final (control, child, height) in [
            (Control.slider, _slider(), 64.0),
            (Control.switcher, _switcher(), 84.0),
            (Control.segmented, _segmented(), 84.0),
            (Control.button, _button(), 100.0),
          ])
            SizedBox(
              height: height,
              child: Center(
                child: KeyedSubtree(key: ValueKey(control), child: child),
              ),
            ),
        ],
      ),
    ),
  );
}

/// The photo the columns stand on.
class const LevelGround({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: const BorderRadius.all(Radius.circular(36)),
    child: DecoratedBox(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: Wallpaper.aurora.image,
          fit: BoxFit.cover,
        ),
      ),
      child: child,
    ),
  );
}
