import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/looks/drop_stepper.dart';
import 'package:apple_liquid_glass_example/looks/hold_button.dart';
import 'package:apple_liquid_glass_example/looks/lamp_switch.dart';
import 'package:apple_liquid_glass_example/looks/mode_selector.dart';
import 'package:apple_liquid_glass_example/looks/pulled_drop.dart';
import 'package:apple_liquid_glass_example/looks/season_bar.dart';
import 'package:apple_liquid_glass_example/looks/sky_wheel.dart';
import 'package:apple_liquid_glass_example/looks/water_island.dart';
import 'package:apple_liquid_glass_example/looks/water_tube.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

import 'recorder.dart';

const boardGap = 14.0;
const _wide = 594.0;
const _narrow = 290.0;
const _first = 300.0;
const _low = 140.0;
const boardWidth = _first + _wide + boardGap;

/// A piece of a board: a widget on a photo, or on a page's background.
class const Tile({
  required final Size size,
  required final Widget child,
  final Wallpaper? wallpaper,
  final Alignment photo = Alignment.center,
  final Brightness brightness = Brightness.light,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: ClipRSuperellipse(
      borderRadius: const BorderRadius.all(Radius.circular(30)),
      child: GlassTraitsOverride(
        data: GlassTraitsOverrideData(brightness: brightness),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (wallpaper case final wallpaper?)
              Image(
                image: wallpaper.image,
                fit: BoxFit.cover,
                alignment: photo,
              )
            else
              ColoredBox(
                color: brightness == Brightness.light
                    ? const Color(0xFFF2F2F7)
                    : const Color(0xFF1C1C1E),
              ),
            Center(child: child),
          ],
        ),
      ),
    ),
  );
}

/// A widget with a value of its own.
class const Held<T>(
  final T initial, {
  required final Widget Function(T value, ValueChanged<T> onChanged) builder,
  super.key,
}) extends StatefulWidget {
  @override
  State<Held<T>> createState() => HeldState<T>();
}

class HeldState<T>() extends State<Held<T>> {
  late T _value = widget.initial;

  void set(T value) => setState(() => _value = value);

  @override
  Widget build(BuildContext context) => widget.builder(_value, set);
}

final query = TextEditingController();

class const ControlsBoard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: boardGap,
    children: [
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: boardGap,
        children: [
          Tile(
            key: cellKey(0),
            size: const Size(_first, _low * 2 + boardGap),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(
                child: Held(
                  DateTime(2026, 12, 13),
                  builder: (date, onChanged) => GlassDatePicker(
                    value: date,
                    today: DateTime(2026, 12, 13),
                    onChanged: onChanged,
                  ),
                ),
              ),
            ),
          ),
          Tile(
            key: cellKey(1),
            size: const Size(_first, _low),
            wallpaper: Wallpaper.dunes,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 14,
              children: [
                GlassButton(
                  onPressed: () {},
                  style: GlassButton.styleFrom(
                    controlSize: GlassControlSize.large,
                  ),
                  child: const Text('Later'),
                ),
                GlassButton.prominent(
                  onPressed: () {},
                  style: GlassButton.styleFrom(
                    controlSize: GlassControlSize.large,
                  ),
                  child: const Text('Water'),
                ),
              ],
            ),
          ),
        ],
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: boardGap,
        children: [
          Tile(
            key: cellKey(2),
            size: const Size(_narrow, _low),
            wallpaper: Wallpaper.aurora,
            brightness: Brightness.dark,
            child: Held(
              false,
              builder: (on, onChanged) => Transform.scale(
                scale: 1.4,
                child: GlassSwitch(
                  value: on,
                  semanticLabel: 'Switch',
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
          Tile(
            key: cellKey(3),
            size: const Size(_narrow, _low),
            child: SizedBox(
              width: 226,
              child: Held(
                0.3,
                builder: (value, onChanged) => GlassSlider(
                  value: value,
                  semanticLabel: 'Slider',
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
          Tile(
            key: cellKey(4),
            size: const Size(_narrow, _low),
            wallpaper: Wallpaper.alpine,
            photo: Alignment.bottomCenter,
            brightness: Brightness.dark,
            child: SizedBox(
              width: 240,
              child: Held(
                0,
                builder: (picked, onChanged) => GlassSegmentedControl<int>(
                  segments: [
                    for (final (index, name) in const [
                      'Shade',
                      'Partial',
                      'Sun',
                    ].indexed)
                      GlassSegment(value: index, label: Text(name)),
                  ],
                  groupValue: picked,
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
        ],
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: boardGap,
        children: [
          Tile(
            key: cellKey(5),
            size: const Size(_narrow, _low),
            wallpaper: Wallpaper.coast,
            child: SizedBox(
              width: 240,
              child: GlassSearchField(
                controller: query,
                placeholder: 'Search plants',
              ),
            ),
          ),
          Tile(
            key: cellKey(6),
            size: const Size(_narrow, _low),
            brightness: Brightness.dark,
            child: Held<double>(
              3,
              builder: (plants, onChanged) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 18,
                children: [
                  SizedBox(
                    width: 84,
                    child: PhotoText(
                      '${plants.round()} plants',
                      size: 18,
                      weight: FontWeight.w600,
                    ),
                  ),
                  GlassStepper(
                    value: plants,
                    max: 40,
                    onChanged: onChanged,
                  ),
                ],
              ),
            ),
          ),
          Tile(
            key: cellKey(7),
            size: const Size(_narrow, _low),
            wallpaper: Wallpaper.city,
            brightness: Brightness.dark,
            child: Held(
              0.2,
              builder: (value, _) => SizedBox(
                width: 226,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 22,
                  children: [
                    const GlassActivityIndicator(
                      size: GlassActivityIndicatorSize.large,
                      style: GlassActivityIndicatorStyle(
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                    GlassProgressView(value: value),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class const LooksBoard({super.key}) extends StatelessWidget {
  static const _tabs = [
    ('Spring', CupertinoIcons.tree),
    ('Summer', CupertinoIcons.sun_max),
    ('Autumn', CupertinoIcons.wind),
    ('Winter', CupertinoIcons.snow),
  ];

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: boardGap,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: boardGap,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: boardGap,
            children: [
              Tile(
                key: cellKey(0),
                size: const Size(_first, _low * 2 + boardGap),
                wallpaper: Wallpaper.dunes,
                child: SizedBox(
                  width: 220,
                  child: Held(
                    6,
                    builder: (hour, onChanged) => SkyWheel(
                      hour: hour,
                      semanticLabel: 'Hour',
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ),
              Tile(
                key: cellKey(1),
                size: const Size(_first, _low),
                wallpaper: Wallpaper.bloom,
                brightness: Brightness.dark,
                child: HoldButton(
                  semanticLabel: 'Remove',
                  color: const Color(0xFFFF453A),
                  diameter: 76,
                  onConfirmed: () {},
                  child: const Icon(
                    CupertinoIcons.trash,
                    size: 28,
                    color: Color(0xFFFFFFFF),
                  ),
                ),
              ),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: boardGap,
            children: [
              Tile(
                key: cellKey(2),
                size: const Size(_wide, _low),
                wallpaper: Wallpaper.coast,
                brightness: Brightness.dark,
                child: const WaterIsland(),
              ),
              Row(
                spacing: boardGap,
                children: [
                  Tile(
                    key: cellKey(3),
                    size: const Size(_narrow, _low),
                    wallpaper: Wallpaper.city,
                    brightness: Brightness.dark,
                    child: Held(
                      false,
                      builder: (on, onChanged) => LampSwitch(
                        value: on,
                        diameter: 72,
                        semanticLabel: 'Lamp',
                        onChanged: onChanged,
                      ),
                    ),
                  ),
                  Tile(
                    key: cellKey(4),
                    size: const Size(_narrow, _low),
                    wallpaper: Wallpaper.alpine,
                    brightness: Brightness.dark,
                    child: Held<double>(
                      4,
                      builder: (value, onChanged) => DropStepper(
                        value: value,
                        semanticLabel: 'Drops',
                        onChanged: onChanged,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                spacing: boardGap,
                children: [
                  Tile(
                    key: cellKey(5),
                    size: const Size(_narrow, _low),
                    wallpaper: Wallpaper.dunes,
                    photo: Alignment.bottomCenter,
                    brightness: Brightness.dark,
                    child: SizedBox(
                      width: 226,
                      child: Held(
                        0.15,
                        builder: (value, _) => GlassProgressView(
                          value: value,
                          semanticLabel: 'Watered',
                          style: GlassProgressViewStyle(
                            builder: (context, details) =>
                                WaterTube(details: details, height: 34),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Tile(
                    key: cellKey(6),
                    size: const Size(_narrow, _low),
                    wallpaper: Wallpaper.aurora,
                    brightness: Brightness.dark,
                    child: Held(
                      0,
                      builder: (picked, onChanged) => Transform.scale(
                        scale: 0.86,
                        child: ModeSelector(
                          modes: const [
                            Mode(
                              CupertinoIcons.sun_max_fill,
                              'Day',
                              Color(0xFFFF9500),
                            ),
                            Mode(
                              CupertinoIcons.cloud_fill,
                              'Mist',
                              Color(0xFF30B0C7),
                            ),
                            Mode(
                              CupertinoIcons.moon_fill,
                              'Night',
                              Color(0xFF5E5CE6),
                            ),
                          ],
                          selected: picked,
                          semanticLabel: 'Mode',
                          onChanged: onChanged,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      Row(
        spacing: boardGap,
        children: [
          Tile(
            key: cellKey(7),
            size: const Size(_wide, 184),
            wallpaper: Wallpaper.alpine,
            photo: Alignment.bottomCenter,
            brightness: Brightness.dark,
            child: SizedBox(
              width: 400,
              child: Held(
                0,
                builder: (tab, onChanged) => GlassTabBar(
                  destinations: [
                    for (final (title, icon) in _tabs)
                      GlassTabDestination(icon: Icon(icon), label: Text(title)),
                  ],
                  selectedIndex: tab,
                  onDestinationSelected: onChanged,
                  style: SeasonBar.styleFor(_tabs.length),
                ),
              ),
            ),
          ),
          Tile(
            key: cellKey(8),
            size: const Size(_first, 184),
            wallpaper: Wallpaper.bloom,
            photo: Alignment.bottomCenter,
            child: const PulledDrop(glass: Glass.clear()),
          ),
        ],
      ),
    ],
  );
}

/// The same card under each renderer.
class const RenderersBoard({super.key}) extends StatelessWidget {
  static const renderers = [
    ('Liquid glass', LiquidGlassRenderer()),
    ('Fake glass', FakeGlassRenderer()),
    ('Flat', FlatGlassRenderer()),
  ];

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: boardGap,
    children: [
      for (final (index, (title, renderer)) in renderers.indexed)
        GlassRendererScope(
          renderer: renderer,
          child: Tile(
            key: cellKey(index),
            size: const Size((boardWidth - boardGap * 2) / 3, 300),
            wallpaper: Wallpaper.bloom,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 20,
              children: [
                PhotoText(title, size: 20, weight: FontWeight.w700),
                GlassSurface(
                  shape: const LiquidRoundedSuperellipse(radius: 28),
                  role: GlassRole.panel,
                  child: SizedBox(
                    width: 240,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        spacing: 18,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Daylight'),
                              Held(
                                true,
                                builder: (on, onChanged) => GlassSwitch(
                                  value: on,
                                  semanticLabel: 'Daylight',
                                  onChanged: onChanged,
                                ),
                              ),
                            ],
                          ),
                          Held(
                            0.35,
                            builder: (value, onChanged) => GlassSlider(
                              value: value,
                              semanticLabel: 'Light',
                              onChanged: onChanged,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                GlassButton(
                  onPressed: () {},
                  style: GlassButton.styleFrom(
                    controlSize: GlassControlSize.large,
                  ),
                  child: const Text('Water now'),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// A window whose width a script sets, on a desk of its own.
class const ResizedWindow({required final Widget child, super.key})
    extends StatefulWidget {
  static const desk = Size(1060, 640);
  static const height = 580.0;
  static const phone = 390.0;

  @override
  State<ResizedWindow> createState() => ResizedWindowState();
}

class ResizedWindowState() extends State<ResizedWindow> {
  final _width = MotionValue<double>(ResizedWindow.phone);

  void resize(double width) => withAnimation(
    const TimingCurve.easeInOut(duration: 1.1),
    () => _width.target = width,
  );

  @override
  Widget build(BuildContext context) => Tile(
    size: ResizedWindow.desk,
    wallpaper: Wallpaper.alpine,
    child: ListenableBuilder(
      listenable: _width,
      builder: (context, child) {
        final size = Size(_width.value, ResizedWindow.height);
        final regular = size.width >= GlassEnvironment.regularWidthFrom;
        return SizedBox.fromSize(
          size: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x59000000),
                  blurRadius: 40,
                  offset: Offset(0, 16),
                ),
              ],
            ),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(34),
              child: GlassEnvironmentOverride(
                formFactor: GlassFormFactor.tablet,
                horizontalSizeClass: regular
                    ? GlassSizeClass.regular
                    : GlassSizeClass.compact,
                verticalSizeClass: GlassSizeClass.regular,
                barColumn: GlassBarColumn.none,
                occlusions: const [],
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: size,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    viewPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: child!,
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    ),
  );
}
