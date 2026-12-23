@Tags(['golden'])
library;

import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_grid.dart';

typedef _Look = ({
  String label,
  Brightness brightness,
  GlassRenderer renderer,
  GlassTraitsOverrideData traits,
  TextDirection direction,
  TextScaler scaler,
});

_Look _look(
  String label,
  Brightness brightness, {
  GlassRenderer renderer = const LiquidGlassRenderer(),
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  TextDirection direction = TextDirection.ltr,
  TextScaler scaler = TextScaler.noScaling,
}) => (
  label: label,
  brightness: brightness,
  renderer: renderer,
  traits: traits,
  direction: direction,
  scaler: scaler,
);

final _light = _look('light', Brightness.light);
final _dark = _look('dark', Brightness.dark);

final _traitLooks = [
  _look(
    'contrast light',
    Brightness.light,
    traits: const GlassTraitsOverrideData(highContrast: true),
  ),
  _look(
    'contrast dark',
    Brightness.dark,
    traits: const GlassTraitsOverrideData(highContrast: true),
  ),
  _look(
    'no transparency light',
    Brightness.light,
    traits: const GlassTraitsOverrideData(reduceTransparency: true),
  ),
  _look(
    'no transparency dark',
    Brightness.dark,
    traits: const GlassTraitsOverrideData(reduceTransparency: true),
  ),
  _look('right to left', Brightness.light, direction: TextDirection.rtl),
  _look('AX3', Brightness.light, scaler: goldenAX3),
];

final _rendererLooks = [
  _look('fake light', Brightness.light, renderer: const FakeGlassRenderer()),
  _look('fake dark', Brightness.dark, renderer: const FakeGlassRenderer()),
  _look('flat light', Brightness.light, renderer: const FlatGlassRenderer()),
  _look('flat dark', Brightness.dark, renderer: const FlatGlassRenderer()),
];

GoldenCell _cell(
  _Look look, {
  required Widget child,
  GoldenAction? act,
  VoidCallback? verify,
}) => GoldenCell(
  brightness: look.brightness,
  renderer: look.renderer,
  traits: look.traits,
  textDirection: look.direction,
  textScaler: look.scaler,
  act: act,
  verify: verify,
  child: child,
);

void _expectLook(WidgetTester tester, Finder inside, _Look look) {
  final context = tester.element(inside.first);
  final traits = GlassTraits.of(context);
  expect(traits.brightness, look.brightness);
  expect(traits.highContrast, look.traits.highContrast ?? false);
  expect(traits.reduceTransparency, look.traits.reduceTransparency ?? false);
  expect(Directionality.of(context), look.direction);
  if (tester.renderObject(inside.first) case final RenderParagraph text) {
    final size = text.text.style!.fontSize!;
    final drawn = text.textScaler.scale(size);
    if (look.scaler == TextScaler.noScaling) {
      expect(drawn, size);
    } else {
      expect(drawn, greaterThan(size * 1.5));
    }
  }
}

void _expectWraps(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  expect(
    paragraph.size.height,
    greaterThan(
      2 * paragraph.textScaler.scale(paragraph.text.style!.fontSize!),
    ),
  );
}

void _noPress() {}

const _anchor = Key('anchor');
const _page = Key('page');

enum _Alert(final String label) {
  twoActions('two actions'),
  threeActions('three actions'),
  destructive('destructive, cancel'),
  held('finger on Delete'),
  actionSheet('action sheet'),
  popover('action sheet popover'),
}

GoldenCell _alert(
  WidgetTester tester,
  _Alert kind,
  _Look look, {
  bool checkLayout = true,
}) {
  final navigator = GlobalKey<NavigatorState>();
  Offset at(String label) => tester.getCenter(find.text(label));
  void expectRow(String first, String second) {
    expect(at(first).dy, moreOrLessEquals(at(second).dy));
    expect(at(first).dx, lessThan(at(second).dx));
  }

  void expectColumn(List<String> labels) {
    for (final (i, label) in labels.indexed.skip(1)) {
      expect(at(label).dx, moreOrLessEquals(at(labels[i - 1]).dx));
      expect(at(label).dy, greaterThan(at(labels[i - 1]).dy));
    }
  }

  return _cell(
    look,
    child: _Page(
      navigator: navigator,
      child: kind == _Alert.popover
          ? const Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: 16),
                child: GlassButton(
                  key: _anchor,
                  onPressed: _noPress,
                  child: Text('Edit'),
                ),
              ),
            )
          : const SizedBox.shrink(),
    ),
    act: (tester) async {
      final context = navigator.currentContext!;
      unawaited(switch (kind) {
        _Alert.twoActions => showGlassAlert(
          context: context,
          title: const Text('Save the draft?'),
          message: const Text('It stays in Drafts.'),
          actions: const [
            GlassAlertAction(isDefaultAction: true, child: Text('Save')),
            GlassAlertAction.cancel(child: Text('Cancel')),
          ],
        ),
        _Alert.threeActions => showGlassAlert(
          context: context,
          title: const Text('Close the draft?'),
          actions: const [
            GlassAlertAction(isDefaultAction: true, child: Text('Save')),
            GlassAlertAction(child: Text('Discard')),
            GlassAlertAction.cancel(child: Text('Cancel')),
          ],
        ),
        _Alert.destructive || _Alert.held => showGlassAlert(
          context: context,
          title: const Text('Delete the note?'),
          message: const Text('It cannot be restored.'),
          actions: const [
            GlassAlertAction.destructive(child: Text('Delete')),
            GlassAlertAction.cancel(child: Text('Cancel')),
          ],
        ),
        _Alert.actionSheet => showGlassActionSheet(
          context: context,
          title: const Text('The photo'),
          actions: const [
            GlassAlertAction(child: Text('Duplicate')),
            GlassAlertAction.destructive(child: Text('Delete')),
            GlassAlertAction.cancel(child: Text('Cancel')),
          ],
        ),
        _Alert.popover => showGlassActionSheet(
          context: context,
          anchor: GlassAnchor.context(tester.element(find.byKey(_anchor))),
          title: const Text('The photo'),
          actions: const [
            GlassAlertAction(child: Text('Duplicate')),
            GlassAlertAction.destructive(child: Text('Delete')),
            GlassAlertAction.cancel(child: Text('Cancel')),
          ],
        ),
      });
      if (kind != _Alert.held) return null;
      await tester.settleMotion();
      return holdDown(tester, find.text('Delete'));
    },
    verify: () {
      final body = find.byType(GlassAlert);
      expect(body, findsOneWidget);
      _expectLook(
        tester,
        find.text('Delete').evaluate().isEmpty
            ? find.text('Save')
            : find.text('Delete'),
        look,
      );
      if (!checkLayout) return;
      switch (kind) {
        case _Alert.twoActions:
          expectRow('Cancel', 'Save');
        case _Alert.threeActions:
          expectColumn(['Save', 'Discard', 'Cancel']);
        case _Alert.destructive:
          expectRow('Cancel', 'Delete');
          Color? color(String label) => tester
              .renderObject<RenderParagraph>(find.text(label))
              .text
              .style
              ?.color;
          expect(color('Delete'), isNot(color('Cancel')));
        case _Alert.held:
          expect(tester.getSize(body).width, 320);
          expect(
            tester.getRect(find.byType(GlassSurface).last).width,
            greaterThan(320),
          );
        case _Alert.actionSheet:
          expectColumn(['Duplicate', 'Delete', 'Cancel']);
        case _Alert.popover:
          expect(find.text('Cancel'), findsNothing);
          expect(tester.getSize(body).width, 240);
          expectColumn(['Duplicate', 'Delete']);
      }
    },
  );
}

enum _Toast(final String label) {
  title('title'),
  subtitle('icon, subtitle'),
  action('action'),
  pressed('action pressed'),
  wrapped('wrapped title'),
}

const _wrappedTitle =
    'The photos could not be uploaded while the network is offline.';

GoldenCell _toast(
  WidgetTester tester,
  _Toast kind,
  _Look look, {
  bool checkLayout = true,
}) {
  final states = WidgetStatesController();
  addTearDown(states.dispose);
  return _cell(
    look,
    child: const SizedBox.expand(
      child: GlassToaster(child: SizedBox.expand(key: _page)),
    ),
    act: (tester) async {
      showGlassToast(
        context: tester.element(find.byKey(_page)),
        duration: null,
        builder: (context, toast) => switch (kind) {
          _Toast.title => const GlassToast(title: Text('Copied')),
          _Toast.subtitle => const GlassToast(
            icon: _Checkmark(),
            title: Text('Saved to Photos'),
            subtitle: Text('3 items'),
          ),
          _Toast.action || _Toast.pressed => GlassToast(
            title: const Text('Moved to Archive'),
            action: GlassButton.plain(
              onPressed: _noPress,
              statesController: states,
              child: const Text('Undo'),
            ),
          ),
          _Toast.wrapped => const GlassToast(title: Text(_wrappedTitle)),
        },
      );
      if (kind != _Toast.pressed) return null;
      await tester.settleMotion();
      return holdDown(tester, find.text('Undo'));
    },
    verify: () {
      final toast = find.byType(GlassToast);
      expect(toast, findsOneWidget);
      _expectLook(
        tester,
        find.descendant(of: toast, matching: find.byType(RichText)),
        look,
      );
      if (!checkLayout) return;
      switch (kind) {
        case _Toast.title:
          expect(find.text('Copied'), findsOneWidget);
        case _Toast.subtitle:
          expect(find.byType(_Checkmark), findsOneWidget);
          expect(find.text('3 items'), findsOneWidget);
        case _Toast.action:
          expect(states.value, isEmpty);
        case _Toast.pressed:
          expect(states.value, {WidgetState.pressed});
        case _Toast.wrapped:
          _expectWraps(tester, find.text(_wrappedTitle));
      }
    },
  );
}

enum _Tooltip(final String label) {
  message('message'),
  shortcut('message, shortcut'),
  long('long message'),
  above('above its anchor'),
  disabled('disabled'),
}

const _longMessage =
    'Search the notes of every folder, their attachments and the notes '
    'shared with you';

GoldenCell _tooltip(
  WidgetTester tester,
  _Tooltip kind,
  _Look look, {
  bool show = true,
  bool checkLayout = true,
}) {
  final message = kind == _Tooltip.long ? _longMessage : 'Search';
  return _cell(
    look,
    child: _Page(
      child: Align(
        alignment: kind == _Tooltip.above
            ? Alignment.bottomCenter
            : Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: GlassTooltip(
            message: message,
            shortcut: kind == _Tooltip.shortcut ? const Text('Ctrl F') : null,
            enabled: kind != _Tooltip.disabled,
            child: const GlassButton(
              key: _anchor,
              onPressed: _noPress,
              child: GlassSearchIcon(),
            ),
          ),
        ),
      ),
    ),
    act: show
        ? (tester) async {
            final mouse = await tester.showGlassTooltip(find.byKey(_anchor));
            return () => mouse.moveTo(Offset.zero);
          }
        : null,
    verify: () {
      final hint = find.text(message);
      _expectLook(tester, find.byKey(_anchor), look);
      if (!show || kind == _Tooltip.disabled) {
        expect(hint, findsNothing);
        return;
      }
      expect(hint, findsOneWidget);
      _expectLook(tester, hint, look);
      if (!checkLayout) return;
      final anchor = tester.getRect(find.byKey(_anchor));
      final text = tester.getRect(hint);
      if (kind == _Tooltip.above) {
        expect(text.bottom, lessThan(anchor.top));
      } else {
        expect(text.top, greaterThan(anchor.bottom));
      }
      switch (kind) {
        case _Tooltip.shortcut:
          expect(find.text('Ctrl F'), findsOneWidget);
        case _Tooltip.long:
          _expectWraps(tester, hint);
        case _Tooltip.message || _Tooltip.above || _Tooltip.disabled:
          break;
      }
    },
  );
}

Map<String, List<GoldenCell>> _byLook(
  List<_Look> looks,
  Map<String, GoldenCell Function(_Look look)> columns,
) => {
  for (final look in looks)
    look.label: [for (final cell in columns.values) cell(look)],
};

void main() {
  setUpAll(loadGoldenFont);

  final lightAndDark = [_light, _dark];

  testWidgets(
    "the alert's two actions in a row, destructive and cancel, and under a "
    'held finger, in light and dark, on liquid glass',
    (tester) async {
      const kinds = [_Alert.twoActions, _Alert.destructive, _Alert.held];
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_alert_states.png',
        cellSize: const Size(360, 220),
        columns: [for (final look in lightAndDark) look.label],
        rows: {
          for (final kind in kinds)
            kind.label: [
              for (final look in lightAndDark) _alert(tester, kind, look),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "the alert's three actions in a column, and the action sheet without an "
    'anchor and in a popover, in light and dark, on liquid glass',
    (tester) async {
      const kinds = [_Alert.threeActions, _Alert.actionSheet, _Alert.popover];
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_alert_column_states.png',
        cellSize: const Size(360, 300),
        columns: [for (final look in lightAndDark) look.label],
        rows: {
          for (final kind in kinds)
            kind.label: [
              for (final look in lightAndDark) _alert(tester, kind, look),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "the toast's forms in light and dark, on liquid glass",
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_toast_states.png',
        cellSize: const Size(360, 120),
        columns: [for (final look in lightAndDark) look.label],
        rows: {
          for (final kind in _Toast.values)
            kind.label: [
              for (final look in lightAndDark) _toast(tester, kind, look),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    "the tooltip's hint by its anchor in light and dark, on liquid glass",
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_tooltip_states.png',
        cellSize: const Size(360, 120),
        columns: [for (final look in lightAndDark) look.label],
        rows: {
          for (final kind in _Tooltip.values)
            kind.label: [
              for (final look in lightAndDark) _tooltip(tester, kind, look),
            ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the alert under Increase Contrast, Reduce Transparency, right to left '
    'and AX3 text',
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_alert_traits.png',
        cellSize: const Size(360, 440),
        columns: [for (final look in _traitLooks) look.label],
        rows: {
          _Alert.destructive.label: [
            for (final look in _traitLooks)
              _alert(tester, _Alert.destructive, look, checkLayout: false),
          ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the toast and the tooltip under Increase Contrast, Reduce Transparency, '
    'right to left and AX3 text',
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_toast_tooltip_traits.png',
        cellSize: const Size(360, 180),
        columns: [for (final look in _traitLooks) look.label],
        rows: {
          'toast ${_Toast.subtitle.label}': [
            for (final look in _traitLooks)
              _toast(tester, _Toast.subtitle, look),
          ],
          'tooltip ${_Tooltip.shortcut.label}': [
            for (final look in _traitLooks)
              _tooltip(tester, _Tooltip.shortcut, look),
          ],
        },
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the alert at rest and under a held finger, and the action sheet '
    'popover, on fake and flat glass',
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_alert_renderers.png',
        cellSize: const Size(360, 260),
        columns: const ['alert', 'finger on Delete', 'action sheet popover'],
        rows: _byLook(_rendererLooks, {
          'alert': (look) => _alert(tester, _Alert.destructive, look),
          'held': (look) => _alert(tester, _Alert.held, look),
          'popover': (look) => _alert(tester, _Alert.popover, look),
        }),
      );
    },
    skip: skipGlassGoldens,
  );

  testWidgets(
    'the toast at rest and with its action pressed, and the tooltip closed '
    'and shown, on fake and flat glass',
    (tester) async {
      await expectGoldenGrid(
        tester,
        'goldens/glass_alert_toast_tooltip_toast_tooltip_renderers.png',
        cellSize: const Size(360, 120),
        columns: const [
          'toast',
          'toast action pressed',
          'tooltip closed',
          'tooltip shown',
        ],
        rows: _byLook(_rendererLooks, {
          'toast': (look) => _toast(tester, _Toast.action, look),
          'pressed': (look) => _toast(tester, _Toast.pressed, look),
          'closed': (look) =>
              _tooltip(tester, _Tooltip.shortcut, look, show: false),
          'shown': (look) => _tooltip(tester, _Tooltip.shortcut, look),
        }),
      );
    },
    skip: skipGlassGoldens,
  );
}

/// A page that fills the cell, on a transparent first route of its own
/// navigator, so the cell's backdrop shows under what it presents.
class const _Page({
  required final Widget child,
  final GlobalKey<NavigatorState>? navigator,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: Navigator(
      key: navigator,
      onGenerateRoute: (settings) => PageRouteBuilder<void>(
        opaque: false,
        settings: settings,
        pageBuilder: (context, _, _) => child,
      ),
    ),
  );
}

/// A checkmark in the icon theme's color, as a toast's symbol.
class const _Checkmark() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    return SizedBox.square(
      dimension: icon.size,
      child: FittedBox(
        child: GlassMenuCheckmark(
          state: GlassMenuItemState.on,
          color: icon.color!,
        ),
      ),
    );
  }
}
