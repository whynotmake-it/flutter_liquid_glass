@Tags(['golden'])
library;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

enum _State(final String label) {
  placeholder('placeholder'),
  text('text'),
  keyboardFocus('keyboard focus'),
  editing('editing'),
  disabled('disabled'),
  pressed('pressed');

  bool get hasText => this == text || this == editing;

  bool get focused => this == keyboardFocus || this == editing;

  Set<WidgetState> get widgetStates => switch (this) {
    placeholder || text => const {},
    keyboardFocus || editing => const {WidgetState.focused},
    disabled => const {WidgetState.disabled},
    pressed => const {WidgetState.pressed},
  };
}

const _states = [
  _State.placeholder,
  _State.text,
  _State.keyboardFocus,
  _State.editing,
  _State.disabled,
];

const _text = 'Glass';

typedef _Case = ({Widget child, GoldenAction? act, VoidCallback verify});

/// Focus drawn as a finger leaves it, the caret alone, whatever input the
/// test binding last saw, until the capture is done.
Future<AsyncCallback?> _showTouchFocus(WidgetTester tester) async {
  final focus = FocusManager.instance;
  final strategy = focus.highlightStrategy;
  focus.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
  return () async => focus.highlightStrategy = strategy;
}

GoldenAction? _focusAction(_State state) => switch (state) {
  _State.keyboardFocus => showKeyboardFocus,
  _State.editing => _showTouchFocus,
  _ => null,
};

TextEditingController _controller(_State state) {
  final controller = TextEditingController.fromValue(
    state.hasText
        ? const TextEditingValue(
            text: _text,
            selection: TextSelection.collapsed(offset: _text.length),
          )
        : const TextEditingValue(
            selection: TextSelection.collapsed(offset: 0),
          ),
  );
  addTearDown(controller.dispose);
  return controller;
}

FocusNode _focus() {
  final focus = FocusNode();
  addTearDown(focus.dispose);
  return focus;
}

WidgetStatesController _widgetStates() {
  final states = WidgetStatesController();
  addTearDown(states.dispose);
  return states;
}

void _expectInput(
  WidgetTester tester,
  _State state, {
  required TextEditingController controller,
  required FocusNode focus,
  required bool clears,
}) {
  expect(focus.hasFocus, state.focused);
  expect(controller.text, state.hasText ? _text : isEmpty);
  expect(find.byType(GlassClearButton), clears ? findsOneWidget : findsNothing);
  if (!state.focused) return;
  expect(
    tester
        .state<EditableTextState>(find.byType(EditableText))
        .cursorCurrentlyVisible,
    isTrue,
  );
  expect(
    controller.selection,
    TextSelection.collapsed(offset: controller.text.length),
  );
  expect(
    FocusManager.instance.highlightMode,
    state == _State.keyboardFocus
        ? FocusHighlightMode.traditional
        : FocusHighlightMode.touch,
  );
}

_Case _textField(
  WidgetTester tester,
  _State state, {
  required GlassTextFieldBorderStyle border,
  required double width,
  String? error,
}) {
  assert(state != _State.pressed, 'A text field has no pressed look.');
  final controller = _controller(state);
  final focus = _focus();
  final states = _widgetStates();
  return (
    child: SizedBox(
      width: width,
      child: GlassTextField(
        controller: controller,
        focusNode: focus,
        statesController: states,
        placeholder: 'Name',
        errorText: error,
        clearButtonMode: GlassClearButtonMode.whileEditing,
        enabled: state != _State.disabled,
        autofocus: state.focused,
        style: GlassTextFieldStyle(borderStyle: border),
      ),
    ),
    act: _focusAction(state),
    verify: () {
      expect(states.value, {
        ...state.widgetStates,
        if (error != null) WidgetState.error,
      });
      _expectInput(
        tester,
        state,
        controller: controller,
        focus: focus,
        clears: state == _State.editing,
      );
    },
  );
}

_Case _searchField(WidgetTester tester, _State state, {required double width}) {
  final controller = _controller(state);
  final focus = _focus();
  final states = _widgetStates();
  return (
    child: SizedBox(
      width: width,
      child: GlassSearchField(
        controller: controller,
        focusNode: focus,
        statesController: states,
        enabled: state != _State.disabled,
        autofocus: state.focused,
      ),
    ),
    act: state == _State.pressed
        ? (tester) => holdDown(tester, find.byType(GlassSearchIcon))
        : _focusAction(state),
    verify: () {
      expect(states.value, state.widgetStates);
      _expectInput(
        tester,
        state,
        controller: controller,
        focus: focus,
        clears: state.hasText,
      );
      final lift = tester
          .widget<GlassSurface>(find.byType(GlassSurface))
          .frame
          ?.value
          .scaleX;
      if (state == _State.pressed) {
        expect(lift, greaterThan(1));
      } else if (lift != null) {
        expect(lift, 1);
      }
    },
  );
}

GoldenCell _cell(
  _Case input, {
  Brightness brightness = Brightness.light,
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) => GoldenCell(
  brightness: brightness,
  renderer: renderer,
  traits: traits,
  textDirection: textDirection,
  textScaler: textScaler,
  act: input.act,
  verify: input.verify,
  child: input.child,
);

const _cellSize = Size(160, 72);
const _fieldWidth = 136.0;

void main() {
  setUpAll(loadGoldenFont);
  setUp(() {
    EditableText.debugDeterministicCursor = true;
  });
  tearDown(() {
    EditableText.debugDeterministicCursor = false;
  });

  testWidgets(
    "each field's states in light and dark, on liquid glass",
    (tester) async {
      const brightnesses = [Brightness.light, Brightness.dark];
      const fields = {
        'field none': (GlassTextFieldBorderStyle.none, null),
        'field roundedRect': (GlassTextFieldBorderStyle.roundedRect, null),
        'field roundedRect error': (
          GlassTextFieldBorderStyle.roundedRect,
          'Required',
        ),
        'field filled': (GlassTextFieldBorderStyle.filled, null),
      };
      await expectGoldenGrid(
        tester,
        'goldens/glass_text_input_states.png',
        cellSize: _cellSize,
        columns: [
          for (final brightness in brightnesses)
            for (final state in _states) '${brightness.name} ${state.label}',
        ],
        rows: {
          for (final MapEntry(key: name, value: (border, error))
              in fields.entries)
            name: [
              for (final brightness in brightnesses)
                for (final state in _states)
                  _cell(
                    _textField(
                      tester,
                      state,
                      border: border,
                      error: error,
                      width: _fieldWidth,
                    ),
                    brightness: brightness,
                  ),
            ],
          'search': [
            for (final brightness in brightnesses)
              for (final state in _states)
                _cell(
                  _searchField(tester, state, width: _fieldWidth),
                  brightness: brightness,
                ),
          ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the fields under Increase Contrast, Reduce Transparency, right to left '
    'and AX3 text',
    (tester) async {
      const columns = [
        (
          'contrast light',
          Brightness.light,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'contrast dark',
          Brightness.dark,
          GlassTraitsOverrideData(highContrast: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency light',
          Brightness.light,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'no transparency dark',
          Brightness.dark,
          GlassTraitsOverrideData(reduceTransparency: true),
          TextDirection.ltr,
          TextScaler.noScaling,
        ),
        (
          'right to left',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.rtl,
          TextScaler.noScaling,
        ),
        (
          'AX3',
          Brightness.light,
          GlassTraitsOverrideData(),
          TextDirection.ltr,
          goldenAX3,
        ),
      ];
      const width = 194.0;
      final rows = <String, _Case Function()>{
        'field placeholder': () => _textField(
          tester,
          _State.placeholder,
          border: GlassTextFieldBorderStyle.roundedRect,
          width: width,
        ),
        'field editing error': () => _textField(
          tester,
          _State.editing,
          border: GlassTextFieldBorderStyle.roundedRect,
          error: 'Required',
          width: width,
        ),
        'search placeholder': () =>
            _searchField(tester, _State.placeholder, width: width),
        'search editing': () =>
            _searchField(tester, _State.editing, width: width),
      };
      await expectGoldenGrid(
        tester,
        'goldens/glass_text_input_traits.png',
        cellSize: const Size(210, 112),
        columns: [for (final (label, _, _, _, _) in columns) label],
        rows: {
          for (final MapEntry(key: name, value: build) in rows.entries)
            name: [
              for (final (_, brightness, traits, direction, scaler) in columns)
                _cell(
                  build(),
                  brightness: brightness,
                  traits: traits,
                  textDirection: direction,
                  textScaler: scaler,
                ),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'a field and the search field on liquid, fake and flat glass',
    (tester) async {
      const columns = [
        ('liquid', LiquidGlassRenderer(), Brightness.light),
        ('liquid', LiquidGlassRenderer(), Brightness.dark),
        ('fake', FakeGlassRenderer(), Brightness.light),
        ('fake', FakeGlassRenderer(), Brightness.dark),
        ('flat', FlatGlassRenderer(), Brightness.light),
        ('flat', FlatGlassRenderer(), Brightness.dark),
      ];
      final rows = <String, _Case Function()>{
        'field editing': () => _textField(
          tester,
          _State.editing,
          border: GlassTextFieldBorderStyle.roundedRect,
          width: _fieldWidth,
        ),
        for (final state in [
          _State.placeholder,
          _State.pressed,
          _State.editing,
          _State.disabled,
        ])
          'search ${state.label}': () =>
              _searchField(tester, state, width: _fieldWidth),
      };
      await expectGoldenGrid(
        tester,
        'goldens/glass_text_input_renderers.png',
        cellSize: const Size(176, 72),
        columns: [
          for (final (name, _, brightness) in columns)
            '$name ${brightness.name}',
        ],
        rows: {
          for (final MapEntry(key: name, value: build) in rows.entries)
            name: [
              for (final (_, renderer, brightness) in columns)
                _cell(build(), brightness: brightness, renderer: renderer),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );
}
