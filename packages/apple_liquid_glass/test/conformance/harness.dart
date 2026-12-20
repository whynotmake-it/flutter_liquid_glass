import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/windows.dart';

/// The root every entry is built under. The package's root widget is
/// changing shape; this is the one place to adapt.
Widget glassRoot(
  GlassTraitsOverrideData traits,
  Widget child, {
  GlassRenderer renderer = const FlatGlassRenderer(),
}) => MotionHapticScope(
  player: FeedbackLog._recording,
  child: GlassScope(renderer: renderer, traits: traits, child: child),
);

/// What a registry entry is, which decides the checks that apply to it.
enum Kind() {
  /// Activates on tap, Space and Enter: a button.
  pressable,

  /// Flips between two states on activation: a switch.
  toggle,

  /// Holds a value between ends, stepped by arrows and assistive increase
  /// and decrease: a slider, a stepper, a page control.
  value,

  /// Selects one of several items: a segmented control, a tab bar.
  selection,

  /// Picks one of many items laid out in rows, as Flutter's
  /// `CalendarDatePicker` picks a day: the arrows move the focus an item
  /// along the reading order and a row up or down, mirrored in
  /// right-to-left, without picking; Space and Enter pick the focused
  /// item; the items are one Tab stop, entered at the picked one.
  grid,

  /// Takes text.
  textInput,

  /// A control whose activation presents an overlay: a menu button.
  opener,

  /// An overlay presented by a function such as `showGlassAlert`.
  overlay,

  /// Adds actions to a child, as swipe actions do.
  actions,

  /// Shows something and takes no input: an activity indicator, a badge.
  display,
}

/// Records what a subject did, so a check can compare two ways of doing it.
final class Probe() {
  /// Callbacks the subject ran, in order.
  final List<String> events = [];

  /// The subject's current value or selected index, for value and selection
  /// entries.
  Object? value;

  /// The states a raw core last handed its builder.
  Set<WidgetState>? states;

  /// Records [event].
  void add(String event) => events.add(event);
}

/// One public interactive widget under the conformance checks.
final class const Entry(
  /// The stable name used in `known_failures.txt`.
  final String id, {

  /// The public API names this entry holds to the bar.
  required final List<String> covers,

  /// What the entry is.
  required final Kind kind,

  /// Builds the subject in its smallest sensible form.
  required final Widget Function(Probe probe, {required bool enabled}) build,

  /// The width the checks lay the subject out in, when it takes its width
  /// from its parent; the `unbounded` check lays it out without.
  final double? width,

  /// The height the checks lay the subject out in, likewise.
  final double? height,

  /// The text a display announces, in a label or a value of its nodes;
  /// null for a display that announces nothing, as a decorative glyph.
  final String? announces,

  /// The axes along which the subject needs its parent to bound it, by
  /// contract, each with the reason, as Flutter's `TextField` needs a
  /// bounded width; along the others the `unbounded` check lays it out
  /// unbounded.
  final Map<Axis, String> bounded = const {},

  /// Why the subject has no disabled form, when it has none: its UIKit
  /// counterpart has no disabled state, and an app leaves it out instead.
  /// Every other entry builds its disabled form from `enabled: false`.
  final String? noDisabledForm,

  /// How many Tab stops the subject should take when enabled.
  final int focusStops = 1,

  /// Finds content that is on screen only while the overlay is presented.
  final Finder? marker,

  /// Finds a tappable part inside the overlay that adds `inside` to the
  /// probe.
  final Finder? inside,

  /// Whether a tap outside the overlay closes it, so its barrier needs a
  /// label.
  final bool dismissible = true,

  /// Whether a secondary click should open a context menu.
  final bool contextMenu = false,

  /// Whether the subject declares that the mouse wheel steps it.
  final bool wheel = false,

  /// The gesture that presents an opener's overlay.
  final OpenGesture openGesture = OpenGesture.tap,

  /// Finds the part a pointer check aims at, when that is not the middle of
  /// the subject.
  final Finder? part,

  /// The label of a node that should be announced as a header.
  final String? header,

  /// Whether the arrow keys swap in right-to-left; false where the control
  /// keeps its left-to-right layout on purpose.
  final bool mirrors = true,

  /// The axis the arrow keys step along: horizontal for a row of items,
  /// vertical for a list, where Down steps forward in either direction.
  final Axis arrowAxis = Axis.horizontal,

  /// Who draws the subject: the control, or the app's builder.
  final Look look = Look.own,

  /// Whether the app's home page is a glass page route too, as a glass
  /// page needs one below it to show a back button.
  final bool glassRoutes = false,

  /// Whether an arrow past a grid's edge turns to the neighbouring page of
  /// items and moves the focus there, as a calendar turns its month.
  final bool pages = false,

  /// The checks this control fails on purpose, each with the reviewed
  /// reason: a deviation that matches a measured iOS value, or a rule that
  /// does not fit the control.
  final Map<String, Exemption> exempt = const {},

  /// For a `reference.bad.*` control: the checks it breaks on purpose,
  /// each with the reason the check must give, so every check is seen to
  /// catch what it is for.
  final Map<String, String> fails = const {},
}) {
  /// An entry named [id] standing for the public names in [covers].
  this;

  /// Whether the subject has a disabled form.
  bool get canDisable => noDisabledForm == null;

  /// Whether the subject presents an overlay.
  bool get presents => kind == Kind.overlay || kind == Kind.opener;

  /// Whether the subject runs a callback when activated.
  bool get activates =>
      kind == Kind.pressable ||
      kind == Kind.toggle ||
      kind == Kind.opener ||
      kind == Kind.grid;
}

/// A reviewed deviation: a check an entry fails, and why that is right.
final class const Exemption(
  /// What the check reports, as the suite records a failure.
  final String observed, {

  /// Why the deviation is right, with its source, in words a reviewer can
  /// check: a measurement on iOS, a system colour, a rule that does not
  /// apply.
  required final String because,
}) {
  /// The check reports [observed]; [because] says why the control is right.
  this;
}

/// Who draws a subject.
enum Look() {
  /// The control draws its default look; checks compare what it paints.
  own,

  /// A raw core: the app's builder draws, so checks read the states the
  /// core hands the builder, and skip the look's contrast.
  builder,
}

/// How an opener presents its overlay.
enum OpenGesture() {
  /// A primary tap.
  tap,

  /// A long press.
  longPress,
}

/// Finds the `Semantics` widget labelled [label].
Finder semanticsWidget(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

/// Finds the subject of the current test.
final Finder subject = find.byKey(subjectKey);

/// Finds the home page the subject sits on.
final Finder home = find.byKey(homeKey);

/// The key of the subject's root.
const Key subjectKey = ValueKey<String>('conformance subject');

/// The key of the home page.
const Key homeKey = ValueKey<String>('conformance home');

const _screenKey = ValueKey<String>('conformance screen');

/// The label of the overlay entries' opener.
const String openerLabel = 'Open';

/// The label of the content behind an overlay.
const String behindLabel = 'Behind content';

/// The text inside an overlay entry's content.
const String overlayText = 'Overlay content';

/// The phone the checks run on: an iPhone's window without its safe area,
/// so an entry has the whole screen.
const phone = iPhoneWithoutSafeArea;

/// Builds [entry] on the conformance root; [wrap], such as an accessibility
/// setting's, wraps the navigator under the root. The subject takes the
/// entry's width and height, or [box]; with [unbounded] it takes neither and
/// lies in a row or a column that leaves it unbounded along that axis.
Widget app(
  Entry entry,
  Probe probe, {
  bool enabled = true,
  Brightness brightness = Brightness.light,
  TextDirection direction = TextDirection.ltr,
  double textScale = 1,
  Map<ShortcutActivator, Intent>? shortcuts,
  Size? box,
  Axis? unbounded,
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  GlassRenderer renderer = const FlatGlassRenderer(),
  Widget Function(Widget child)? wrap,
}) {
  final built = entry.build(probe, enabled: enabled);
  final body = KeyedSubtree(
    key: subjectKey,
    child: unbounded != null || (entry.width == null && entry.height == null)
        ? built
        : SizedBox(width: entry.width, height: entry.height, child: built),
  );
  final placed = switch (unbounded) {
    null => box == null ? body : SizedBox.fromSize(size: box, child: body),
    Axis.horizontal => Row(mainAxisSize: MainAxisSize.min, children: [body]),
    Axis.vertical => Column(mainAxisSize: MainAxisSize.min, children: [body]),
  };
  return RepaintBoundary(
    key: _screenKey,
    child: WidgetsApp(
      color: const Color(0xFF000000),
      shortcuts: shortcuts,
      pageRouteBuilder: entry.glassRoutes
          ? <T>(settings, builder) =>
                GlassPageRoute<T>(builder: builder, settings: settings)
          : <T>(settings, builder) => PageRouteBuilder<T>(
              settings: settings,
              pageBuilder: (context, animation, secondary) => builder(context),
            ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: direction,
          child: glassRoot(
            traits.copyWith(brightness: brightness),
            wrap == null ? child! : wrap(child!),
            renderer: renderer,
          ),
        ),
      ),
      home: _Background(
        key: homeKey,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              child: Semantics(
                label: behindLabel,
                container: true,
                child: const SizedBox(width: 4, height: 4),
              ),
            ),
            Positioned.fill(child: Center(child: placed)),
          ],
        ),
      ),
    ),
  );
}

class const _Background({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GlassTraits.of(context).brightness == Brightness.light
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF000000),
    child: child,
  );
}

/// The frames the checks pump for an entry's motion to play out: a count,
/// not a wait for rest, as an entry that spins never rests.
const entryFrames = 60;

/// Unmounts what a check pumped and lets its timers and motion run out, ten
/// seconds of one-second frames, so none reaches the next test.
Future<void> drainEntry(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Runs [body], with semantics on unless [semantics] is false, then
/// [drainEntry]; the reason of the first error it throws or reports to
/// [FlutterError], or null when there is none.
Future<String?> guarded(
  WidgetTester tester,
  Future<void> Function() body, {
  bool semantics = true,
}) async {
  final errors = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) => errors.add(reasonOf(details.exception));
  final handle = semantics ? tester.ensureSemantics() : null;
  try {
    await body();
  } on Object catch (error) {
    errors.add(reasonOf(error));
  } finally {
    try {
      await drainEntry(tester);
    } on Object catch (error) {
      errors.add(reasonOf(error));
    }
    FlutterError.onError = previous;
    handle?.dispose();
  }
  return errors.firstOrNull;
}

/// Pumps [entry] at phone size and lets it settle.
Future<Probe> pumpEntry(
  WidgetTester tester,
  Entry entry, {
  bool enabled = true,
  Brightness brightness = Brightness.light,
  TextDirection direction = TextDirection.ltr,
  double textScale = 1,
  Map<ShortcutActivator, Intent>? shortcuts,
  GlassTraitsOverrideData traits = const GlassTraitsOverrideData(),
  GlassRenderer renderer = const FlatGlassRenderer(),
  Widget Function(Widget child)? wrap,
  Axis? unbounded,
}) async {
  phone.apply(tester);
  final probe = Probe();
  await tester.pumpWidget(
    app(
      entry,
      probe,
      enabled: enabled,
      brightness: brightness,
      direction: direction,
      textScale: textScale,
      shortcuts: shortcuts,
      traits: traits,
      renderer: renderer,
      wrap: wrap,
      unbounded: unbounded,
    ),
  );
  await tester.pumpMotionFrames(entryFrames);
  return probe;
}

/// Whether [finder] finds an ancestor of, or the element of, [context].
bool isInside(BuildContext? context, Finder finder) {
  if (context == null) return false;
  final roots = finder.evaluate().toSet();
  if (roots.isEmpty) return false;
  if (roots.contains(context)) return true;
  var found = false;
  context.visitAncestorElements((element) {
    if (roots.contains(element)) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// Whether [node] belongs to the subject: its context is under the
/// subject, or outside the home page and not one of its ancestors, as the
/// bars a page scaffold hosts above the page are.
bool ownsFocus(FocusNode node) {
  final context = node.context;
  if (context == null) return false;
  if (isInside(context, subject)) return true;
  if (isInside(context, home)) return false;
  final homes = home.evaluate();
  if (homes.isEmpty) return false;
  return !isInside(homes.first, find.byElementPredicate((e) => e == context));
}

/// Presses Tab up to [limit] times and returns the distinct focus nodes of
/// the subject it reached, in order.
Future<List<FocusNode>> tabStops(WidgetTester tester, {int limit = 24}) async {
  final reached = <FocusNode>[];
  final seen = <FocusNode>{};
  for (var i = 0; i < limit; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final node = FocusManager.instance.primaryFocus;
    if (node == null) continue;
    if (!seen.add(node)) {
      if (reached.isNotEmpty && node == reached.first) break;
      continue;
    }
    if (ownsFocus(node)) reached.add(node);
  }
  return reached;
}

/// Every node of the semantics tree, root first.
List<SemanticsNode> semanticsNodes(WidgetTester tester) {
  final root =
      tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode;
  final nodes = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    nodes.add(node);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  if (root != null) visit(root);
  return nodes;
}

/// The rectangle of [node] in logical pixels of the screen.
Rect globalRect(WidgetTester tester, SemanticsNode node) {
  var rect = node.rect;
  SemanticsNode? current = node;
  while (current != null) {
    final transform = current.transform;
    if (transform != null) rect = MatrixUtils.transformRect(transform, rect);
    current = current.parent;
  }
  final ratio = tester.view.devicePixelRatio;
  return Rect.fromLTRB(
    rect.left / ratio,
    rect.top / ratio,
    rect.right / ratio,
    rect.bottom / ratio,
  );
}

/// Whether [node] takes a tap from assistive technology.
bool isTappable(SemanticsNode node) {
  final data = node.getSemanticsData();
  return data.hasAction(SemanticsAction.tap) &&
      !data.flagsCollection.isHidden &&
      data.label != openerLabel;
}

/// The nodes of the subject's semantics, without the harness's own nodes.
List<SemanticsNode> subjectNodes(WidgetTester tester) => [
  for (final node in semanticsNodes(tester))
    if (!node.isInvisible &&
        node.label != openerLabel &&
        node.label != behindLabel &&
        !node.isMergedIntoParent)
      node,
];

/// Opens the overlay of [entry] and lets it settle, or fails.
Future<void> present(WidgetTester tester, Entry entry, Probe probe) async {
  if (entry.kind == Kind.overlay) {
    Focus.of(tester.element(find.text(openerLabel))).requestFocus();
    await tester.pump();
    await tester.tap(find.text(openerLabel));
  } else if (entry.openGesture == OpenGesture.longPress) {
    await hold(tester, tester.getCenter((entry.part ?? subject).first));
  } else {
    await tester.tap(entry.part ?? subject, warnIfMissed: false);
  }
  await tester.pumpMotionFrames(90);
  if (entry.marker != null && entry.marker!.evaluate().isEmpty) {
    throw TestFailure('the overlay did not open');
  }
}

/// Holds a finger at [at] long enough for a context menu, frame by frame.
Future<void> hold(WidgetTester tester, Offset at) async {
  final gesture = await tester.startGesture(at);
  await tester.pumpMotionFrames(entryFrames);
  await gesture.up();
}

/// Closes a presented overlay: Escape, then the entry's own way out.
Future<void> close(WidgetTester tester, Entry entry) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpMotionFrames(90);
  if (entry.marker != null && entry.marker!.evaluate().isNotEmpty) {
    await tester.tapAt(const Offset(8, 860));
    await tester.pumpMotionFrames(90);
  }
}

/// A raw RGBA image of the whole screen at one pixel per logical pixel.
Future<Uint8List> screenshot(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_screenKey),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

/// Whether two screenshots differ.
bool differs(Uint8List a, Uint8List b) {
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return true;
  }
  return false;
}

/// Counts the haptics the entries [glassRoot] builds play and the system
/// sounds the platform is asked to play.
final class FeedbackLog(
  /// The tester whose channel is mocked.
  final WidgetTester tester,
) {
  /// Starts counting the haptics of the entries built from now on and the
  /// sounds on [tester]'s platform channel.
  this {
    _recording = _haptics;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemSound.play') _sounds++;
        return null;
      },
    );
  }

  static MotionHapticRecorder? _recording;

  final _haptics = MotionHapticRecorder();
  var _sounds = 0;

  /// How many feedback calls were made since the log started or was last
  /// cleared.
  int get count => _haptics.played.length + _sounds;

  /// Forgets the calls counted so far.
  void clear() {
    _haptics.clear();
    _sounds = 0;
  }

  /// Stops counting.
  void dispose() {
    _recording = null;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  }
}

/// A first line of [error] fit for a known-failures reason.
String reasonOf(Object error) {
  var text = error is TestFailure ? (error.message ?? '') : '$error';
  text = text.replaceAll(RegExp(r'#\d+'), '');
  text = text.replaceAll(RegExp(r'Rect\.fromLTRB\([^)]*\)'), 'Rect');
  final lines = text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty);
  var line = lines.isEmpty ? '${error.runtimeType}' : lines.first;
  line = line.replaceAll(RegExp(r'\s+'), ' ');
  return line.length > 110 ? '${line.substring(0, 107)}...' : line;
}

/// A reference button: Flutter's own building blocks, used as the overlay
/// opener and as content inside overlays.
class const ProbeButton({
  /// The text and semantic label.
  required final String label,

  /// Runs on activation.
  required final VoidCallback onPressed,
  super.key,
}) extends StatelessWidget {
  /// A button labelled [label] that runs [onPressed].
  this;

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          onPressed();
          return null;
        },
      ),
    },
    mouseCursor: SystemMouseCursors.click,
    child: Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox(
          width: 120,
          height: 44,
          child: Center(
            child: ExcludeSemantics(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 17,
                  color:
                      MediaQuery.platformBrightnessOf(context) ==
                          Brightness.light
                      ? const Color(0xFF0040DD)
                      : const Color(0xFF66AAFF),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// An opener that presents an overlay through [show].
class const Opener({
  /// Presents the overlay.
  required final void Function(BuildContext context) show,
  super.key,
}) extends StatelessWidget {
  /// An opener that calls [show] with its context.
  this;

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, -0.8),
    child: ProbeButton(label: openerLabel, onPressed: () => show(context)),
  );
}

/// Holds a value for a controlled subject and mirrors it into a probe.
class const Held<T>({
  /// The probe the value is mirrored into.
  required final Probe probe,

  /// The first value.
  required final T initial,

  /// Builds the subject from the value and a setter.
  required final Widget Function(
    BuildContext context,
    T value,
    ValueSetter<T> set,
  )
  builder,
  super.key,
}) extends StatefulWidget {
  /// Holds [initial] and builds with [builder].
  this;

  @override
  State<Held<T>> createState() => _HeldState<T>();
}

class _HeldState<T>() extends State<Held<T>> {
  late T _value = widget.initial;

  @override
  void initState() {
    super.initState();
    widget.probe.value = _value;
  }

  void _set(T value) {
    widget.probe.value = value;
    widget.probe.add('value $value');
    setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value, _set);
}
