import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/hold_button.dart';
import 'package:apple_liquid_glass_example/looks/water_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const ButtonPage({super.key}) extends StatefulWidget {
  @override
  State<ButtonPage> createState() => _ButtonPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios(
    'iOS',
    'GlassButton as it ships, in each of its kinds of glass. Under X-ray it '
        'is drawn from its public parts.',
  ),
  style(
    'Style',
    'GlassButton.styleFrom: a tint, a corner, a font and more room, with '
        "iOS's press.",
  ),
  parts(
    'Parts',
    'GlassButtonStyle.builder: the stock GlassButtonLabel over a tank that '
        'fills a little with every press.',
  ),
  raw(
    'Raw',
    'RawGlassButton with a ring that fills while a finger holds it. Let go '
        'early and nothing happens.',
  ),
}

enum _Part(
  @override final Color color,
  @override final String tag,
  @override final String title,
  @override final String replaced,
) implements BenchPart {
  body(
    Color(0xFF0A84FF),
    'body',
    'GlassSurface.live',
    'the frames of the press; its tint and shape: Style',
  ),
  label(
    Color(0xFFFF9F0A),
    'label',
    'GlassButtonLabel',
    'the text, its padding and the spinner; kept at Parts',
  ),
}

enum _Kind(final String title) {
  glass('Glass'),
  prominent('Prominent'),
  clear('Clear'),
  tinted('Tinted'),
}

class _ButtonPageState() extends State<ButtonPage> {
  var _kind = _Kind.glass;
  var _size = GlassControlSize.large;
  var _icon = false;
  var _enabled = true;
  var _loading = false;
  var _rounded = false;
  var _subtitle = false;
  var _autorepeat = false;
  var _poured = 2;
  final _tank = MotionValue<double>(0.4);
  var _sort = 'Thirst';
  var _place = 'Kitchen';
  final _lit = <int>{1};

  static const _white = Color(0xFFFFFFFF);
  static const _moss = Color(0xFF2F7D4F);

  void _pour() {
    setState(() => _poured++);
    withSpring(Spring.bouncy, () => _tank.target = (_poured % 6) / 5);
  }

  VoidCallback? get _onPressed => _enabled ? _pour : null;

  Widget get _label =>
      _icon ? const Icon(CupertinoIcons.drop_fill) : const Text('Water now');

  GlassButtonStyle get _plainStyle => GlassButton.styleFrom(
    controlSize: _size,
    shape: _rounded ? const LiquidRoundedSuperellipse(radius: 10) : null,
  );

  Widget _button(
    GlassButtonStyle style, [
    _Kind kind = _Kind.glass,
  ]) {
    final make = switch (kind) {
      _Kind.glass => GlassButton.new,
      _Kind.prominent => GlassButton.prominent,
      _Kind.clear => GlassButton.clear,
      _Kind.tinted => GlassButton.prominentClear,
    };
    return make(
      onPressed: _onPressed,
      semanticLabel: 'Water now',
      style: style,
      loading: _loading,
      autorepeat: _autorepeat,
      subtitle: _subtitle ? Text('$_poured poured') : null,
      child: _label,
    );
  }

  static const _bold = TextStyle(
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
  );
  static const _room = EdgeInsets.symmetric(horizontal: 24, vertical: 15);

  GlassButtonStyle get _mossStyle => GlassButton.styleFrom(
    controlSize: _size,
    shape: LiquidRoundedSuperellipse(radius: _rounded ? 10 : 18),
    backgroundColor: _moss,
    foregroundColor: _white,
    textStyle: _bold,
    padding: _room,
  );

  // The button drawn from its public parts, as [style] would draw it.
  GlassButtonStyle _xrayed(
    GlassButtonStyle style, {
    required Glass glass,
    required Color label,
    TextStyle? text,
    EdgeInsets? padding,
  }) => style.copyWith(
    builder: (context, details) => XrayPart(
      part: _Part.body,
      child: GlassSurface.live(
        frame: details.body,
        states: details.statesListenable,
        glass: glass,
        child: XrayPart(
          part: _Part.label,
          tagAt: XrayTag.none,
          child: GlassButtonLabel(
            foregroundColor: label,
            textStyle: text,
            padding: padding,
            controlSize: _size,
            loading: _loading,
            child: details.label,
          ),
        ),
      ),
    ),
  );

  Widget _build(BuildContext context, _Level level) {
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    final accent = GlassDynamicColor.resolve(
      GlassTheme.primaryColorOf(context) ?? GlassColors.systemBlue,
      context,
    );
    final xray = XrayPart.isOn(context);
    return switch (level) {
      _Level.ios => _button(
        xray
            ? _xrayed(
                _plainStyle,
                glass: switch (_kind) {
                  _Kind.glass => const Glass.regular(),
                  _Kind.prominent => Glass.regular(tint: accent),
                  _Kind.clear => const Glass.clear(),
                  _Kind.tinted => Glass.clear(tint: accent),
                },
                label: switch (_kind) {
                  _Kind.glass || _Kind.clear => label,
                  _Kind.prominent || _Kind.tinted => _white,
                },
              )
            : _plainStyle,
        _kind,
      ),
      _Level.style => _button(
        xray
            ? _xrayed(
                _mossStyle,
                glass: const Glass.regular(tint: _moss),
                label: _white,
                text: _bold,
                padding: _room,
              )
            : _mossStyle,
      ),
      _Level.parts => _button(
        _plainStyle.copyWith(
          builder: (context, details) => XrayPart(
            part: _Part.body,
            child: WaterBody(
              details: details,
              level: _tank,
              controlSize: _size,
              loading: _loading,
            ),
          ),
        ),
      ),
      _Level.raw => _hold(context, 76),
    };
  }

  Widget _hold(BuildContext context, double diameter) => HoldButton(
    semanticLabel: 'Empty the pot',
    color: GlassDynamicColor.resolve(GlassColors.systemRed, context),
    diameter: diameter,
    enabled: _enabled,
    onConfirmed: () {
      setState(() => _poured = 0);
      withSpring(Spring.smooth, () => _tank.target = 0);
      showGlassToast(
        context: context,
        builder: (context, toast) =>
            const GlassToast(title: Text('The pot is empty')),
      );
    },
    child: const Icon(CupertinoIcons.trash),
  );

  // A level's card fits any size of the button the knobs set.
  Widget _preview(BuildContext context, _Level level) => level == _Level.raw
      ? _hold(context, 48)
      : FittedBox(fit: BoxFit.scaleDown, child: _build(context, level));

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassButton',
    summary:
        'A capsule of glass that lifts and glows under the finger, leans '
        'after it and springs back.',
    ground: BenchGround.coast,
    stageHeight: 170,
    levels: _Level.values,
    builder: _build,
    preview: _preview,
    parts: _Part.values,
    onReset: () => setState(() {
      _kind = _Kind.glass;
      _size = GlassControlSize.large;
      _icon = false;
      _enabled = true;
      _loading = false;
      _rounded = false;
      _subtitle = false;
      _autorepeat = false;
    }),
    knobs: [
      BenchChoice<_Kind>(
        'Kind',
        value: _kind,
        options: {for (final kind in _Kind.values) kind: kind.title},
        onChanged: (kind) => setState(() => _kind = kind),
      ),
      BenchChoice<GlassControlSize>(
        'Size',
        value: _size,
        options: const {
          GlassControlSize.small: 'Small',
          GlassControlSize.medium: 'Medium',
          GlassControlSize.large: 'Large',
        },
        onChanged: (size) => setState(() => _size = size),
      ),
      BenchToggle(
        'Icon',
        icon: CupertinoIcons.drop_fill,
        value: _icon,
        onChanged: (on) => setState(() => _icon = on),
      ),
      BenchToggle(
        'Loading',
        icon: CupertinoIcons.slowmo,
        value: _loading,
        onChanged: (on) => setState(() => _loading = on),
      ),
      BenchToggle(
        'Subtitle',
        icon: CupertinoIcons.text_badge_plus,
        value: _subtitle,
        onChanged: (on) => setState(() => _subtitle = on),
      ),
      BenchToggle(
        'Square',
        semanticLabel: 'Corners of 10 points',
        icon: CupertinoIcons.app,
        value: _rounded,
        onChanged: (on) => setState(() => _rounded = on),
      ),
      BenchToggle(
        'Repeats',
        semanticLabel: 'Repeats when held',
        icon: CupertinoIcons.repeat,
        value: _autorepeat,
        onChanged: (on) => setState(() => _autorepeat = on),
      ),
      BenchToggle(
        'Enabled',
        icon: CupertinoIcons.hand_point_right_fill,
        value: _enabled,
        onChanged: (on) => setState(() => _enabled = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It follows the finger',
        icon: CupertinoIcons.hand_draw,
        'Hold it and drag: the glass leans and stretches toward the finger '
            'with a glow under it, and springs back when let go.',
      ),
      BenchNote(
        'It forgives',
        icon: CupertinoIcons.scope,
        'A release within 70 points of the button still presses it, and a '
            'small one takes a touch anywhere in 44 by 44.',
      ),
    ],
    uses: [
      BenchUse(
        'It grows into a menu',
        'Inside a GlassMenuAnchor a tap opens the menu out of the button, '
            'and the finger can slide straight on to an item.',
        child: Stage(
          backdrop: Wallpaper.dunes,
          height: 96,
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _sortButton(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _addButton(),
            ],
          ),
        ),
      ),
      BenchUse(
        'A pop-up button',
        'GlassPopUpButton shows the value chosen and opens a menu of the '
            'others. Its builder takes any button.',
        child: Stage(
          backdrop: Wallpaper.coast,
          height: 96,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final gray in const [false, true])
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _roomButton(gray: gray),
                  ),
                ),
            ],
          ),
        ),
      ),
      BenchUse(
        'Toggles on a photo',
        'isSelected keeps a button on, and a round RawGlassButton fills with '
            'its color.',
        child: Stage(
          backdrop: Wallpaper.aurora,
          height: 110,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (index, (name, icon, color)) in const [
                ('Light', CupertinoIcons.sun_max_fill, 0xFFFFD60A),
                ('Favorite', CupertinoIcons.heart_fill, 0xFFFF375F),
                ('Water', CupertinoIcons.drop_fill, 0xFF0A84FF),
                ('Mute', CupertinoIcons.bell_slash_fill, 0xFFFF9F0A),
              ].indexed)
                _toggle(index, name, icon, Color(color)),
            ],
          ),
        ),
      ),
      BenchUse(
        'Without glass',
        "UIKit's gray, tinted and filled buttons, for a button inside "
            'content.',
        child: Stage(
          height: 96,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (make, title) in [
                (GlassButton.gray, 'Gray'),
                (GlassButton.tinted, 'Tinted'),
                (GlassButton.filled, 'Filled'),
              ])
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: make(
                      onPressed: _onPressed,
                      style: _plainStyle,
                      loading: _loading,
                      child: Text(title),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _sortButton() => GlassMenuAnchor(
    menuChildren: [
      GlassMenuSection(
        singleSelection: true,
        children: [
          for (final sort in const ['Thirst', 'Name', 'Room'])
            GlassMenuItem(
              title: sort,
              state: sort == _sort
                  ? GlassMenuItemState.on
                  : GlassMenuItemState.off,
              onPressed: () => setState(() => _sort = sort),
            ),
        ],
      ),
    ],
    builder: (context, controller, child) => GlassButton(
      onPressed: controller.open,
      child: Text('Sort by $_sort'),
    ),
  );

  Widget _addButton() => GlassMenuAnchor(
    menuChildren: [
      for (final (title, icon) in const [
        ('Plant', CupertinoIcons.tree),
        ('Room', CupertinoIcons.house),
        ('Reminder', CupertinoIcons.bell),
      ])
        GlassMenuItem(title: title, icon: Icon(icon), onPressed: () {}),
    ],
    builder: (context, controller, child) => GlassButton.prominent(
      onPressed: controller.open,
      semanticLabel: 'Add',
      child: const Icon(CupertinoIcons.plus),
    ),
  );

  Widget _roomButton({required bool gray}) => GlassPopUpButton<String>(
    value: _place,
    menuChildren: const [
      GlassPopUpItem(value: 'Kitchen', title: 'Kitchen'),
      GlassPopUpItem(value: 'Bedroom', title: 'Bedroom'),
      GlassPopUpItem(value: 'Balcony', title: 'Balcony'),
    ],
    builder: gray
        ? (context, details) => GlassButton.gray(
            onPressed: details.onPressed,
            child: details.label,
          )
        : null,
    onChanged: _enabled ? (room) => setState(() => _place = room) : null,
  );

  Widget _toggle(int index, String name, IconData icon, Color color) {
    final lit = _lit.contains(index);
    return SizedBox.square(
      dimension: 62,
      child: RawGlassButton(
        onPressed: () => setState(() {
          if (!_lit.remove(index)) _lit.add(index);
        }),
        isSelected: lit,
        shape: const LiquidOval(),
        semanticLabel: name,
        builder: (context, details) => GlassSurface.live(
          frame: details.body,
          glass: Glass.clear(tint: lit ? color : null),
          child: Center(child: details.label),
        ),
        child: Icon(icon, color: _white, size: 26),
      ),
    );
  }
}
