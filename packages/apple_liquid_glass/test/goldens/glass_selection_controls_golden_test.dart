@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

enum _State() {
  rest,
  pressed,
  disabled,
  focused,
}

typedef _Setting = ({
  Brightness brightness,
  GlassRenderer renderer,
  GlassTraitsOverrideData traits,
  TextDirection direction,
  TextScaler scaler,
});

_Setting _plain(
  Brightness brightness, [
  GlassRenderer renderer = const LiquidGlassRenderer(),
]) => (
  brightness: brightness,
  renderer: renderer,
  traits: const GlassTraitsOverrideData(),
  direction: TextDirection.ltr,
  scaler: TextScaler.noScaling,
);

const _sliderWidth = 200.0;
const _segmentLabels = ['Day', 'Week', 'Month', 'Year'];
const _restingThumb = 37.0;
const _stepperMax = 10.0;

GoldenCell _cell(
  _Setting setting, {
  required Widget child,
  required _State state,
  required WidgetStatesController states,
  required VoidCallback verify,
  GoldenAction? press,
  Set<WidgetState> base = const {},
}) {
  addTearDown(states.dispose);
  return GoldenCell(
    brightness: setting.brightness,
    renderer: setting.renderer,
    traits: setting.traits,
    textDirection: setting.direction,
    textScaler: setting.scaler,
    child: child,
    act: switch (state) {
      _State.pressed => press,
      _State.focused => showKeyboardFocus,
      _State.rest || _State.disabled => null,
    },
    verify: () {
      expect(states.value, {
        ...base,
        ...switch (state) {
          _State.rest => const <WidgetState>{},
          _State.pressed => {WidgetState.pressed},
          _State.disabled => {WidgetState.disabled},
          _State.focused => {WidgetState.focused},
        },
      });
      verify();
    },
  );
}

GoldenAction _holdAt(Offset Function(WidgetTester tester) at) =>
    (tester) async {
      final finger = await tester.startGesture(at(tester));
      return finger.up;
    };

Matcher _lift(_State state, {bool lifts = true}) =>
    closeTo(state == _State.pressed && lifts ? 1 : 0, 0.01);

GoldenCell _switch(
  WidgetTester tester,
  _State state,
  _Setting setting, {
  required bool on,
}) {
  final states = WidgetStatesController();
  return _cell(
    setting,
    state: state,
    states: states,
    base: {if (on) WidgetState.selected},
    child: GlassSwitch(
      value: on,
      onChanged: state == _State.disabled ? null : (_) {},
      statesController: states,
      autofocus: state == _State.focused,
    ),
    press: (tester) => holdDown(tester, find.byType(GlassSwitch)),
    verify: () {
      final details = tester
          .widget<GlassSwitchThumb>(find.byType(GlassSwitchThumb))
          .details;
      expect(details.progress.value, on ? 1 : 0);
      expect(details.thumb.value.lift, _lift(state));
    },
  );
}

GlassSliderDetails _sliderDetails(WidgetTester tester) =>
    tester.widget<GlassSliderThumb>(find.byType(GlassSliderThumb)).details;

Offset _sliderThumb(WidgetTester tester) =>
    tester.getTopLeft(find.byType(GlassSlider)) +
    _sliderDetails(tester).thumb.value.rect!.center;

GoldenCell _slider(
  WidgetTester tester,
  _State state,
  _Setting setting, {
  required double value,
}) {
  final states = WidgetStatesController();
  return _cell(
    setting,
    state: state,
    states: states,
    child: SizedBox(
      width: _sliderWidth,
      child: GlassSlider(
        value: value,
        onChanged: state == _State.disabled ? null : (_) {},
        statesController: states,
        autofocus: state == _State.focused,
      ),
    ),
    press: _holdAt(_sliderThumb),
    verify: () {
      final thumb = _sliderDetails(tester).thumb.value;
      final start = setting.direction == TextDirection.ltr
          ? thumb.rect!.center.dx
          : _sliderWidth - thumb.rect!.center.dx;
      expect(
        (start - _restingThumb / 2) / (_sliderWidth - _restingThumb),
        closeTo(value, 0.01),
      );
      expect(thumb.lift, _lift(state));
    },
  );
}

GoldenCell _segmented(
  WidgetTester tester,
  _State state,
  _Setting setting, {
  required int count,
  int held = 0,
}) {
  final states = WidgetStatesController();
  final labels = _segmentLabels.take(count).toList();
  return _cell(
    setting,
    state: state,
    states: states,
    child: SizedBox(
      width: 40.0 + 60 * count,
      child: GlassSegmentedControl<String>(
        segments: [
          for (final label in labels)
            GlassSegment(value: label, label: Text(label)),
        ],
        groupValue: labels.first,
        onChanged: state == _State.disabled ? null : (_) {},
        statesController: states,
        autofocus: state == _State.focused,
      ),
    ),
    press: (tester) => holdDown(tester, find.text(labels[held])),
    verify: () {
      final details = tester
          .widget<GlassSelectorLens>(find.byType(GlassSelectorLens))
          .details;
      expect(details.selectedIndex, 0);
      expect(details.lens.value.lift, _lift(state, lifts: held == 0));
    },
  );
}

GoldenCell _stepper(
  WidgetTester tester,
  _State state,
  _Setting setting, {
  double value = _stepperMax / 2,
  GlassStepperHalf held = GlassStepperHalf.increment,
}) {
  final states = WidgetStatesController();
  final heldRight =
      (held == GlassStepperHalf.increment) ==
      (setting.direction == TextDirection.ltr);
  return _cell(
    setting,
    state: state,
    states: states,
    child: GlassStepper(
      value: value,
      max: _stepperMax,
      onChanged: state == _State.disabled ? null : (_) {},
      statesController: states,
      autofocus: state == _State.focused,
    ),
    press: _holdAt((tester) {
      final box = tester.getRect(find.byType(GlassStepper));
      return Offset(
        box.left + box.width * (heldRight ? 0.75 : 0.25),
        box.center.dy,
      );
    }),
    verify: () {
      final details = tester
          .widget<GlassStepperPlatter>(find.byType(GlassStepperPlatter))
          .details;
      expect(details.pressed, state == _State.pressed ? held : isNull);
      expect(details.canDecrement, value > 0);
      expect(details.canIncrement, value < _stepperMax);
    },
  );
}

const _traits = <(String, _Setting)>[
  (
    'contrast light',
    (
      brightness: Brightness.light,
      renderer: LiquidGlassRenderer(),
      traits: GlassTraitsOverrideData(highContrast: true),
      direction: TextDirection.ltr,
      scaler: TextScaler.noScaling,
    ),
  ),
  (
    'contrast dark',
    (
      brightness: Brightness.dark,
      renderer: LiquidGlassRenderer(),
      traits: GlassTraitsOverrideData(highContrast: true),
      direction: TextDirection.ltr,
      scaler: TextScaler.noScaling,
    ),
  ),
  (
    'no transparency light',
    (
      brightness: Brightness.light,
      renderer: LiquidGlassRenderer(),
      traits: GlassTraitsOverrideData(reduceTransparency: true),
      direction: TextDirection.ltr,
      scaler: TextScaler.noScaling,
    ),
  ),
  (
    'no transparency dark',
    (
      brightness: Brightness.dark,
      renderer: LiquidGlassRenderer(),
      traits: GlassTraitsOverrideData(reduceTransparency: true),
      direction: TextDirection.ltr,
      scaler: TextScaler.noScaling,
    ),
  ),
  (
    'right to left',
    (
      brightness: Brightness.light,
      renderer: LiquidGlassRenderer(),
      traits: GlassTraitsOverrideData(),
      direction: TextDirection.rtl,
      scaler: TextScaler.noScaling,
    ),
  ),
  (
    'AX3',
    (
      brightness: Brightness.light,
      renderer: LiquidGlassRenderer(),
      traits: GlassTraitsOverrideData(),
      direction: TextDirection.ltr,
      scaler: goldenAX3,
    ),
  ),
];

const _brightnesses = [Brightness.light, Brightness.dark];

void main() {
  setUpAll(loadGoldenFont);

  testWidgets(
    "the switch's states off and on, in light and dark, on liquid glass",
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_selection_controls_switch.png',
        cellSize: const Size(120, 64),
        columns: [
          for (final brightness in _brightnesses)
            for (final on in [false, true])
              '${brightness.name} ${on ? 'on' : 'off'}',
        ],
        rows: {
          for (final state in _State.values)
            state.name: [
              for (final brightness in _brightnesses)
                for (final on in [false, true])
                  _switch(tester, state, _plain(brightness), on: on),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "the slider's states at 0, 0.5 and 1, in light and dark, on liquid glass",
    (tester) async {
      const values = [0.0, 0.5, 1.0];
      await expectGoldenGrid(
        tester,
        'goldens/glass_selection_controls_slider.png',
        cellSize: const Size(240, 64),
        columns: [
          for (final brightness in _brightnesses)
            for (final value in values) '${brightness.name} $value',
        ],
        rows: {
          for (final state in _State.values)
            state.name: [
              for (final brightness in _brightnesses)
                for (final value in values)
                  _slider(tester, state, _plain(brightness), value: value),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "the segmented control's states with 2 and 4 segments, the first "
    'selected, in light and dark, on liquid glass',
    (tester) async {
      const counts = [2, 4];
      const rows = <String, (_State, int)>{
        'rest': (_State.rest, 0),
        'selected held': (_State.pressed, 0),
        'other held': (_State.pressed, 1),
        'disabled': (_State.disabled, 0),
        'focused': (_State.focused, 0),
      };
      await expectGoldenGrid(
        tester,
        'goldens/glass_selection_controls_segmented.png',
        cellSize: const Size(320, 64),
        columns: [
          for (final brightness in _brightnesses)
            for (final count in counts) '${brightness.name} $count segments',
        ],
        rows: {
          for (final MapEntry(key: label, value: (state, held)) in rows.entries)
            label: [
              for (final brightness in _brightnesses)
                for (final count in counts)
                  _segmented(
                    tester,
                    state,
                    _plain(brightness),
                    count: count,
                    held: held,
                  ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "the stepper's states between its bounds and at each, in light and "
    'dark, on liquid glass',
    (tester) async {
      const rows = <String, (_State, double, GlassStepperHalf)>{
        'rest': (_State.rest, _stepperMax / 2, GlassStepperHalf.increment),
        'minus held': (
          _State.pressed,
          _stepperMax / 2,
          GlassStepperHalf.decrement,
        ),
        'plus held': (
          _State.pressed,
          _stepperMax / 2,
          GlassStepperHalf.increment,
        ),
        'at min': (_State.rest, 0, GlassStepperHalf.increment),
        'at max': (_State.rest, _stepperMax, GlassStepperHalf.increment),
        'disabled': (
          _State.disabled,
          _stepperMax / 2,
          GlassStepperHalf.increment,
        ),
        'focused': (
          _State.focused,
          _stepperMax / 2,
          GlassStepperHalf.increment,
        ),
      };
      await expectGoldenGrid(
        tester,
        'goldens/glass_selection_controls_stepper.png',
        cellSize: const Size(140, 64),
        columns: [for (final brightness in _brightnesses) brightness.name],
        rows: {
          for (final MapEntry(key: label, value: (state, value, held))
              in rows.entries)
            label: [
              for (final brightness in _brightnesses)
                _stepper(
                  tester,
                  state,
                  _plain(brightness),
                  value: value,
                  held: held,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  Map<String, GoldenCell Function(WidgetTester, _State, _Setting)>
  mainVariants() => {
    'switch on': (tester, state, setting) =>
        _switch(tester, state, setting, on: true),
    'slider 0.3': (tester, state, setting) =>
        _slider(tester, state, setting, value: 0.3),
    'segmented 3': (tester, state, setting) =>
        _segmented(tester, state, setting, count: 3),
    'stepper at min': (tester, state, setting) =>
        _stepper(tester, state, setting, value: 0),
  };

  testWidgets(
    'each control at rest and pressed under Increase Contrast, Reduce '
    'Transparency, right to left and AX3 text',
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_selection_controls_traits.png',
        cellSize: const Size(280, 64),
        columns: [for (final (label, _) in _traits) label],
        rows: {
          for (final MapEntry(key: name, value: build)
              in mainVariants().entries)
            for (final state in [_State.rest, _State.pressed])
              state == _State.rest ? name : '$name ${state.name}': [
                for (final (_, setting) in _traits)
                  build(tester, state, setting),
              ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'each control at rest and pressed on fake and flat glass',
    (tester) async {
      const renderers = [
        ('fake', FakeGlassRenderer()),
        ('flat', FlatGlassRenderer()),
      ];
      const states = [_State.rest, _State.pressed];
      await expectGoldenGrid(
        tester,
        'goldens/glass_selection_controls_renderers.png',
        cellSize: const Size(280, 64),
        columns: [
          for (final (name, _) in renderers)
            for (final brightness in _brightnesses)
              for (final state in states)
                '$name ${brightness.name} ${state.name}',
        ],
        rows: {
          for (final MapEntry(key: name, value: build)
              in mainVariants().entries)
            name: [
              for (final (_, renderer) in renderers)
                for (final brightness in _brightnesses)
                  for (final state in states)
                    build(tester, state, _plain(brightness, renderer)),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );
}
