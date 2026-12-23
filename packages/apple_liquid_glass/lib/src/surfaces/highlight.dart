import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/surfaces/renderer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/foundation.dart' show GlassOutline;
export 'package:apple_liquid_glass/motion/animation.dart'
    show MotionClock, MotionTraits;
export 'package:liquid_glass_renderer/painting.dart'
    show
        LiquidOval,
        LiquidRoundedRectangle,
        LiquidRoundedSuperellipse,
        LiquidShape;

/// The one rule by which every interactive part shows the keyboard focus
/// and the pointer over it: a glass body through its renderer, a part that
/// is not glass (a list row, a page control's platter, a clear button)
/// through the same painter ([GlassHighlight.paint], in the colors of a
/// [GlassHighlightLook]).
///
/// The focus ring is Flutter's Cupertino one (`CupertinoButton`'s focus
/// outline and `CupertinoFocusHalo`, with Cupertino's focus constants, which
/// [GlassHighlightLook] keeps): a stroke outside the body's shape in the
/// body's color at Cupertino's focus opacity, lightness and saturation; the
/// color of an untinted body, or of one without a hue (white, a gray, which
/// Cupertino's rule turns red), is derived from systemBlue, as Cupertino's
/// from `activeBlue`. It is an approximation of the platform pending a
/// measurement. Under Increase Contrast the ring is opaque and the tint takes
/// its increased contrast value: an approximation, not measured.
///
/// The hover response is a pressed body's wash at [hoverGain] of its
/// strength: the touch glow's wash offset added to every color channel
/// ([hoverColor]), eased in and out on the spring a press's glow fades on,
/// with no scale, lift or spot. It also lifts the content by the same
/// amount, where a press's wash lies under it. A part that is not glass
/// fills with [hoverGain] of its pressed fill instead. Both are
/// approximations, not measured on macOS. Under Reduce Motion the response
/// switches without motion. Only a mouse reports hover, so touch shows
/// none.
///
/// An app draws the rule at one of three levels: a widget that is not glass
/// wraps its part in a [GlassHighlightPaint], which resolves the colors
/// where it stands; a render object of its own keeps a [GlassHighlight] in
/// a [GlassHighlightLook] and paints it; a renderer of its own draws it on
/// glass in [GlassRenderer.buildHighlights].
///
/// See also:
///
///  * [GlassHighlightLook], the colors of the rule at a context.
///  * [GlassHighlightPaint], which draws it on a part that is not glass.
///  * [GlassHighlight], which follows a part's states.
abstract final class GlassHighlights() {
  /// The share of its pressed response a hovered part shows.
  static const double hoverGain = 0.5;

  /// The fill of a hovered part that is not glass: [pressed], its fill
  /// while pressed, at [hoverGain] of its opacity.
  static Color hoverFillOf(Color pressed) =>
      pressed.withValues(alpha: pressed.a * hoverGain);

  /// The factor a hovered part's fill or label opacity takes, where
  /// [pressed] is the factor it takes while pressed: [hoverGain] of the way
  /// from 1.
  static double hoverDimOf(double pressed) => 1 + (pressed - 1) * hoverGain;

  /// The color added to a hovered glass body by default: white at
  /// [hoverGain] of the touch glow's wash offset.
  static const Color hoverColor = Color.from(
    alpha: TouchGlowMotion.washOffset * hoverGain,
    red: 1,
    green: 1,
    blue: 1,
  );
}

/// Package-internal members of [GlassHighlights].
@internal
extension GlassHighlightsInternal on GlassHighlights {
  /// The ring color that draws no ring: a control whose focus shows by
  /// other means passes it as its focus color.
  static const Color noRing = Color(0x00000000);
}

/// The colors a part shows the keyboard focus and the pointer over it in,
/// resolved at a context by the rule of [GlassHighlights], and whether its
/// hover moves.
///
/// See also:
///
///  * [GlassHighlights], the rule it resolves.
///  * [GlassHighlightPaint], which paints a part in it.
@immutable
final class const GlassHighlightLook._(
  /// The ring's color; a transparent one draws no ring.
  final Color focusColor,

  /// The color the hover adds over a glass body, or fills under a part
  /// that is not glass.
  final Color hoverColor, {

  /// The motion preferences the hover eases under: under Reduce Motion it
  /// switches without motion.
  required final MotionTraits motionTraits,
}) {
  /// The look at [context]: the ring in [focusColor], or else the ring
  /// Cupertino derives from [tint] (systemBlue by default, and for a tint
  /// without a hue), opaque under Increase Contrast; the hover adds
  /// [hoverColor], by default [GlassHighlights.hoverColor].
  ///
  /// Dynamic colors resolve at [context].
  factory GlassHighlightLook.of(
    BuildContext context, {
    Color? focusColor,
    Color? hoverColor,
    Color? tint,
  }) {
    final traits = GlassTraits.of(context);
    return GlassHighlightLook._(
      _ringColor(focusColor, tint, traits),
      GlassDynamicColor.resolveWith(
        hoverColor ?? GlassHighlights.hoverColor,
        traits,
      ),
      motionTraits: MotionTraitsOverride.of(context),
    );
  }

  // `CupertinoButton`'s 3.5 point outside border (`cupertino_ui` 1.1.4,
  // `lib/src/button.dart:541`).
  static const double _ringWidth = 3.5;

  // `kCupertinoFocusColorOpacity` (`cupertino_ui` 1.1.4,
  // `lib/src/constants.dart:40`).
  static const double _ringOpacity = 0.8;

  // `kCupertinoFocusColorBrightness` (`lib/src/constants.dart:41`).
  static const double _ringLightness = 0.69;

  // `kCupertinoFocusColorSaturation` (`lib/src/constants.dart:42`).
  static const double _ringSaturation = 0.835;

  static const double _hueless = 0.05;

  static Color _ringColor(Color? given, Color? tint, GlassTraits traits) {
    final Color color;
    if (given != null) {
      color = GlassDynamicColor.resolveWith(given, traits);
    } else {
      var base = GlassDynamicColor.resolveWith(
        tint ?? GlassColors.systemBlue,
        traits,
      );
      if (HSLColor.fromColor(base).saturation < _hueless) {
        base = GlassDynamicColor.resolveWith(GlassColors.systemBlue, traits);
      }
      color = HSLColor.fromColor(base.withValues(alpha: _ringOpacity))
          .withLightness(_ringLightness)
          .withSaturation(_ringSaturation)
          .toColor();
    }
    return traits.highContrast && color.a > 0
        ? color.withValues(alpha: 1)
        : color;
  }

  @override
  bool operator ==(Object other) =>
      other is GlassHighlightLook &&
      other.focusColor == focusColor &&
      other.hoverColor == hoverColor &&
      other.motionTraits == motionTraits;

  @override
  int get hashCode => Object.hash(focusColor, hoverColor, motionTraits);

  @override
  String toString() =>
      'GlassHighlightLook(hoverColor: $hoverColor, focusColor: $focusColor, '
      'motionTraits: $motionTraits)';
}

/// Whether an interactive part shows the keyboard focus and how strongly it
/// shows the pointer over it, from its states, and how it paints both: the
/// hover strength eases on [PartPresence.hover].
///
/// A listener hears every change of either and of the [look], the hover
/// strength also in the frame's resolve phase; while nobody listens it
/// follows nothing.
///
/// See also:
///
///  * [GlassHighlights], the rule it follows.
///  * [GlassHighlightPaint], the widget that paints one.
final class GlassHighlight({
  required var GlassHighlightLook _look,
  var ValueListenable<Set<WidgetState>>? _states,
  var Set<WidgetState> _held = const {},
  MotionClock? clock,
}) implements Listenable {
  /// Follows [states], or else the states [held], in [look], easing the
  /// hover on [clock] ([MotionClock.instance] when null).
  this : _hover = PartPresence.hover(clock: clock) {
    _hover.traits = _look.motionTraits;
  }

  /// The states of the part, or null for a part that shows neither.
  ValueListenable<Set<WidgetState>>? get states => _states;
  set states(ValueListenable<Set<WidgetState>>? value) {
    if (identical(value, _states)) return;
    if (_listeners.isNotEmpty) _states?.removeListener(_changed);
    _states = value;
    if (_listeners.isNotEmpty) {
      value?.addListener(_changed);
      _changed();
    }
  }

  /// The states of a part whose owner builds it again when they change,
  /// followed while [states] is null.
  Set<WidgetState> get held => _held;
  set held(Set<WidgetState> value) {
    if (setEquals(value, _held)) return;
    _held = value;
    if (_listeners.isNotEmpty && _states == null) _changed();
  }

  /// The colors the part shows its highlights in.
  GlassHighlightLook get look => _look;
  set look(GlassHighlightLook value) {
    if (value == _look) return;
    _look = value;
    _hover.traits = value.motionTraits;
    _notify();
  }

  final Presence _hover;
  final _listeners = <VoidCallback>[];
  bool _focused = false;
  bool _pressed = false;

  bool _has(WidgetState state) => (_states?.value ?? _held).contains(state);

  bool get _showsFocus => _has(WidgetState.focused) && KeyboardUse.inUse;

  /// Whether the part shows the keyboard focus: it is focused while the
  /// keyboard is in use, so a text field a finger focused shows no ring.
  bool get focused => _focused;

  /// Whether the part is pressed.
  bool get pressed => _pressed;

  /// How strongly the part shows the pointer over it, 0 to 1.
  double get hovered => _hover.progressListenable.value.clamp(0.0, 1.0);

  @override
  void addListener(VoidCallback listener) {
    if (_listeners.isEmpty) {
      _states?.addListener(_changed);
      KeyboardUse.changes.addListener(_changed);
      _focused = _showsFocus;
      _pressed = _has(WidgetState.pressed);
      _hover.turn(
        _hover.clock.now,
        shown: _has(WidgetState.hovered),
        animated: false,
      );
    }
    _listeners.add(listener);
    _hover.progressListenable.addRenderListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
    _hover.progressListenable.removeRenderListener(listener);
    if (_listeners.isEmpty) {
      _states?.removeListener(_changed);
      KeyboardUse.changes.removeListener(_changed);
    }
  }

  void _changed() {
    final focused = _showsFocus;
    final pressed = _has(WidgetState.pressed);
    _hover.turn(_hover.clock.now, shown: _has(WidgetState.hovered));
    if (focused == _focused && pressed == _pressed) return;
    _focused = focused;
    _pressed = pressed;
    _notify();
  }

  void _notify() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  /// Paints the part's highlights over a part of [shape] at [body]: the hover's
  /// wash, then the ring outside the part, or inside it when [inside]; an
  /// [outline] gives the part's edge in place of the shape.
  ///
  /// Both fade by [opacity]. Without [wash] the hover is the caller's, a fill
  /// under the part.
  void paint(
    Canvas canvas, {
    required LiquidShape shape,
    required Rect body,
    GlassOutline? outline,
    bool inside = false,
    bool wash = true,
    double opacity = 1,
  }) {
    final hovered = this.hovered * opacity;
    final hover = _look.hoverColor;
    if (wash && hovered > 0 && hover.a > 0) {
      final paint = Paint();
      paint.blendMode = BlendMode.plus;
      paint.color = hover.withValues(alpha: hover.a * hovered);
      canvas.drawPath(outline?.path ?? shape.getOuterPath(body), paint);
    }
    final ring = _look.focusColor;
    if (!_focused || ring.a <= 0 || opacity <= 0 || body.isEmpty) return;
    final paint = Paint();
    paint.color = ring.withValues(alpha: ring.a * opacity);
    const width = GlassHighlightLook._ringWidth;
    if (outline != null) {
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = width * 2;
      canvas.save();
      var clip = outline.path;
      if (!inside) {
        clip = Path();
        clip.fillType = PathFillType.evenOdd;
        clip.addRect(outline.bounds.inflate(width + 1));
        clip.addPath(outline.path, Offset.zero);
      }
      canvas.clipPath(clip);
      canvas.drawPath(outline.path, paint);
      canvas.restore();
      return;
    }
    final edge = shape.getOuterPath(body);
    final offset = _edgeGrownBy(shape, body, inside ? -width : width);
    final path = inside || offset == null ? edge : offset;
    if (offset != null) path.addPath(inside ? offset : edge, Offset.zero);
    path.fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);
  }

  static Path? _edgeGrownBy(LiquidShape shape, Rect body, double by) {
    final box = body.inflate(by);
    if (box.isEmpty) return null;
    final drawn = glassCornerRadii(shape, body.size);
    double grown(double radius) => radius <= 0 ? 0 : math.max(0, radius + by);

    return switch (shape) {
      LiquidRoundedSuperellipse() => LiquidRoundedSuperellipse.vertical(
        top: grown(drawn.top),
        bottom: grown(drawn.bottom),
      ),
      LiquidRoundedRectangle() => LiquidRoundedRectangle(
        radius: grown(drawn.top),
      ),
      LiquidOval() => shape,
    }.getOuterPath(box);
  }
}

/// Draws the focus ring and hover response of the glass body [child] that
/// follows [frame]: the hover over the body, the ring outside it, both where
/// the frame draws the body and faded with it, in the colors of the traits
/// and theme where it stands.
///
/// Plain painting after the body's own, so it reads nothing behind the glass.
@internal
class const GlassHighlightBox({
  /// The body's frames.
  required final ValueListenable<GlassFrame> frame,

  /// The body's states.
  required final ValueListenable<Set<WidgetState>> states,
  required super.child,

  /// The focus ring's color, or null for one derived from [tint].
  final Color? focusColor,

  /// The hover's color, or null for the default.
  final Color? hoverColor,

  /// The body's tint, which the ring is derived from.
  final Color? tint,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Draws the highlights of the body [child].
  this;

  GlassHighlightLook _lookOf(BuildContext context) => GlassHighlightLook.of(
    context,
    focusColor: focusColor,
    hoverColor: hoverColor,
    tint: tint,
  );

  @override
  RenderGlassHighlight createRenderObject(BuildContext context) =>
      RenderGlassHighlight(
        frame: frame,
        highlight: GlassHighlight(
          look: _lookOf(context),
          states: states,
          clock: MotionClockScope.of(context),
        ),
      )..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderGlassHighlight renderObject,
  ) {
    renderObject.frame = frame;
    renderObject.highlight.states = states;
    renderObject.highlight.look = _lookOf(context);
    renderObject.following = followsMotion(context);
  }
}

/// Paints a glass body's highlights over it; see [GlassHighlightBox].
@internal
class RenderGlassHighlight({
  required var ValueListenable<GlassFrame> _frame,

  /// Whether the body shows focus and hover, and in what.
  required final GlassHighlight highlight,
}) extends RenderProxyBox with RenderMotionFollowMixin {
  /// Paints the highlights of a body that follows [frame].
  this {
    _hear();
  }

  /// The frames the body follows.
  ValueListenable<GlassFrame> get frame => _frame;
  set frame(ValueListenable<GlassFrame> value) {
    if (value == _frame) return;
    _frame = value;
    _hear();
    markNeedsPaint();
  }

  void _hear() => motionFollow.hear([
    (_frame, _framed),
    (highlight, markNeedsPaint),
  ]);

  bool get _shows => highlight.focused || highlight.hovered > 0;

  void _framed() {
    if (_shows) markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    if (!_shows) return;
    final frame = _frame.value;
    final opacity = frame.drawnOpacity;
    if (opacity <= 0) return;
    final body = GlassBody.of(frame, size);
    final canvas = context.canvas;
    if (body.outline case final outline?) {
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      highlight.paint(
        canvas,
        shape: body.shape,
        body: body.drawnRect,
        outline: outline,
        opacity: opacity,
      );
      canvas.restore();
      return;
    }
    body.paintIn(
      canvas,
      offset,
      (canvas) => highlight.paint(
        canvas,
        shape: body.shape,
        body: body.bounds,
        opacity: opacity,
      ),
    );
  }
}

/// Draws the press, focus ring and hover response of a part that is not
/// glass (a list row, a page control, a clear button) by the rule of
/// [GlassHighlights]: [pressColor] fills the part's [shape] under it while
/// it is pressed; the hover color fills the shape at the hover's strength,
/// under the part, or is added over it as a glass body's wash when [wash];
/// the ring follows the shape outside the part, or inside it when [inside],
/// around [focusFillColor] where it is given.
///
/// The press fill follows [pressed], a strength from 0 to 1 such as
/// `GlassListRowDetails.highlight` with UIKit's row timing, or else the
/// part's [WidgetState.pressed], which switches it at once, as a
/// `RawGlassButton` reports it. A hover under a pressed part gives way to
/// the press.
///
/// The colors resolve where it stands ([GlassHighlightLook.of]): the ring in
/// [focusColor], or derived from [tint]; the hover in [hoverColor], or else
/// [GlassHighlights.hoverGain] of [pressColor] on a part that is not washed,
/// or the glass wash.
///
/// See also:
///
///  * [GlassHighlights], the rule it draws by.
///  * [GlassHighlightLook], the colors it takes.
class GlassHighlightPaint extends SingleChildRenderObjectWidget {
  /// Draws the highlights of the part [child], following its [states].
  const GlassHighlightPaint({
    required this.states,
    this.focusColor,
    this.hoverColor,
    this.tint,
    this.shape = LiquidRoundedSuperellipse.capsule,
    this.inside = false,
    this.wash = false,
    this.pressColor,
    this.pressed,
    this.focusFillColor,
    super.child,
    super.key,
  }) : heldStates = const {};

  /// Draws the highlights of the part [child] in [heldStates], for an owner
  /// that builds it again as its states change.
  const GlassHighlightPaint.held({
    required this.heldStates,
    this.focusColor,
    this.hoverColor,
    this.tint,
    this.shape = LiquidRoundedSuperellipse.capsule,
    this.inside = false,
    this.wash = false,
    this.pressColor,
    this.pressed,
    this.focusFillColor,
    super.child,
    super.key,
  }) : states = null;

  /// The part's states as they change, or null for a part that shows
  /// neither focus nor hover, and where [heldStates] are its states.
  final ValueListenable<Set<WidgetState>>? states;

  /// The part's states as its owner built it, where [states] is null.
  final Set<WidgetState> heldStates;

  /// The ring's color, or null for the one derived from [tint].
  final Color? focusColor;

  /// The hover's color, or null for the default described above.
  final Color? hoverColor;

  /// The tint of the part, which the ring derives from when [focusColor] is
  /// null; the system blue when null.
  final Color? tint;

  /// The part's shape in its box.
  final LiquidShape shape;

  /// Whether the ring lies inside the part, for a part clipped at its
  /// edge.
  final bool inside;

  /// Whether the hover adds to the part's colors over it, as a glass
  /// body's does, rather than filling under it.
  final bool wash;

  /// What fills the part's shape under it while it is pressed, or null for
  /// no press fill.
  final Color? pressColor;

  /// How strongly the part shows its press, 0 to 1, or null to follow the
  /// pressed state of its states.
  final ValueListenable<double>? pressed;

  /// What fills the part's shape under it while it shows the keyboard
  /// focus, inside its ring, or null for no focus fill: a UIKit list cell
  /// takes its tint at 0.12.
  final Color? focusFillColor;

  GlassHighlightLook _lookOf(BuildContext context, Color? press) =>
      GlassHighlightLook.of(
        context,
        focusColor: focusColor,
        hoverColor:
            hoverColor ??
            (press == null || wash ? null : GlassHighlights.hoverFillOf(press)),
        tint: tint,
      );

  @override
  RenderObject createRenderObject(BuildContext context) {
    final press = GlassDynamicColor.maybeResolve(pressColor, context);
    return RenderGlassHighlightPaint(
      highlight: GlassHighlight(
        look: _lookOf(context, press),
        states: states,
        held: heldStates,
        clock: MotionClockScope.of(context),
      ),
      shape: shape,
      inside: inside,
      wash: wash,
      pressColor: press,
      pressed: pressed,
      focusFillColor: GlassDynamicColor.maybeResolve(focusFillColor, context),
    )..following = followsMotion(context);
  }

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final press = GlassDynamicColor.maybeResolve(pressColor, context);
    (renderObject as RenderGlassHighlightPaint)
      ..highlight.states = states
      ..highlight.held = heldStates
      ..highlight.look = _lookOf(context, press)
      ..shape = shape
      ..inside = inside
      ..wash = wash
      ..pressColor = press
      ..pressed = pressed
      ..focusFillColor = GlassDynamicColor.maybeResolve(
        focusFillColor,
        context,
      )
      ..following = followsMotion(context);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<ValueListenable<Set<WidgetState>>>(
          'states',
          states,
          defaultValue: null,
        ),
      )
      ..add(
        IterableProperty<WidgetState>(
          'heldStates',
          heldStates,
          defaultValue: const <WidgetState>{},
        ),
      )
      ..add(ColorProperty('focusColor', focusColor, defaultValue: null))
      ..add(ColorProperty('hoverColor', hoverColor, defaultValue: null))
      ..add(ColorProperty('tint', tint, defaultValue: null))
      ..add(DiagnosticsProperty<LiquidShape>('shape', shape))
      ..add(FlagProperty('inside', value: inside, ifTrue: 'inside'))
      ..add(FlagProperty('wash', value: wash, ifTrue: 'wash'))
      ..add(ColorProperty('pressColor', pressColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<ValueListenable<double>>(
          'pressed',
          pressed,
          defaultValue: null,
        ),
      )
      ..add(
        ColorProperty('focusFillColor', focusFillColor, defaultValue: null),
      );
  }
}

/// Paints the highlights of a part that is not glass; see
/// [GlassHighlightPaint].
@internal
class RenderGlassHighlightPaint({
  /// Whether the part shows focus and hover, and in what.
  required final GlassHighlight highlight,
  required var LiquidShape _shape,
  required var bool _inside,
  required var bool _wash,
  var Color? _pressColor,
  var ValueListenable<double>? _pressed,
  var Color? _focusFillColor,
}) extends RenderProxyBox with RenderMotionFollowMixin {
  /// Paints the highlights a part's [highlight] shows.
  this {
    _hear();
  }

  /// The part's shape in its box.
  LiquidShape get shape => _shape;
  set shape(LiquidShape value) {
    if (value == _shape) return;
    _shape = value;
    markNeedsPaint();
  }

  /// Whether the ring lies inside the part.
  bool get inside => _inside;
  set inside(bool value) {
    if (value == _inside) return;
    _inside = value;
    markNeedsPaint();
  }

  /// Whether the hover adds to the part's colors over it.
  bool get wash => _wash;
  set wash(bool value) {
    if (value == _wash) return;
    _wash = value;
    markNeedsPaint();
  }

  /// What fills the part under it while it is pressed.
  Color? get pressColor => _pressColor;
  set pressColor(Color? value) {
    if (value == _pressColor) return;
    _pressColor = value;
    markNeedsPaint();
  }

  /// What fills the part under it while it shows the keyboard focus. A new
  /// fill repaints only a focused part: the tint it comes from dims under
  /// every presentation, and an unfocused part draws none of it.
  Color? get focusFillColor => _focusFillColor;
  set focusFillColor(Color? value) {
    if (value == _focusFillColor) return;
    _focusFillColor = value;
    if (highlight.focused) markNeedsPaint();
  }

  /// How strongly the part shows its press, or null for its pressed state.
  ValueListenable<double>? get pressed => _pressed;
  set pressed(ValueListenable<double>? value) {
    if (identical(value, _pressed)) return;
    _pressed = value;
    _hear();
    markNeedsPaint();
  }

  void _hear() => motionFollow.hear([
    (highlight, markNeedsPaint),
    if (_pressed case final pressed?) (pressed, markNeedsPaint),
  ]);

  double get _press {
    if (_pressColor == null) return 0;
    final pressed = _pressed;
    if (pressed == null) return highlight.pressed ? 1 : 0;
    return pressed.value.clamp(0.0, 1.0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final body = offset & size;
    final press = _press;
    final hovered = highlight.hovered * (1 - press);
    final hover = highlight.look.hoverColor;
    Path? outline;
    if (hovered > 0 && !_wash && hover.a > 0) {
      final paint = Paint();
      paint.color = hover.withValues(alpha: hover.a * hovered);
      context.canvas.drawPath(outline ??= _shape.getOuterPath(body), paint);
    }
    if (_focusFillColor case final fill? when highlight.focused && fill.a > 0) {
      context.canvas.drawPath(
        outline ??= _shape.getOuterPath(body),
        Paint()..color = fill,
      );
    }
    if (_pressColor case final fill? when press > 0 && fill.a > 0) {
      final paint = Paint();
      paint.color = fill.withValues(alpha: fill.a * press);
      context.canvas.drawPath(outline ?? _shape.getOuterPath(body), paint);
    }
    super.paint(context, offset);
    highlight.paint(
      context.canvas,
      shape: _shape,
      body: body,
      inside: _inside,
      wash: _wash,
    );
  }
}
