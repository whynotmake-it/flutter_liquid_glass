import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/motion_laws/anchored_placement.dart'
    show AnchoredPlacement;
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/presentations/tooltip.style.g.dart';

/// Builds the panel of a [GlassTooltip] from [GlassTooltipDetails].
typedef GlassTooltipBuilder = Widget Function(
  BuildContext context,
  GlassTooltipDetails details,
);

/// What a [GlassTooltip] gives the builder of its panel.
///
/// See also:
///
///  * [GlassTooltipStyle.builder], which takes them.
@immutable
final class const GlassTooltipDetails({
  /// What the hint says: the message of the region the mouse rests on
  /// ([GlassTooltipConfiguration.message]), or the tooltip's own.
  required final String message,

  /// The tooltip's geometry: the tooltip places the panel by its
  /// [GlassTooltipMetrics.gap], [GlassTooltipMetrics.margin] and
  /// [GlassTooltipMetrics.maxWidth], and the panel draws by the rest.
  required final GlassTooltipMetrics metrics,

  /// What follows [message], such as the keys of the command, or null for
  /// none ([GlassTooltip.shortcut]).
  final Widget? shortcut,
}) {
  /// Details of a panel that says [message].
  this;
}

/// What a [GlassTooltip] shows over one region of its child: a message and
/// the rect the hint stands by.
///
/// UIKit: `UIToolTipConfiguration`, which a tool tip interaction's delegate
/// gives for a point (`configurationAtPoint:`).
///
/// See also:
///
///  * [GlassTooltip.configurationAt], which gives one for a point.
@immutable
final class const GlassTooltipConfiguration(
  /// What the hint says over the region.
  final String message, {

  /// The region in the child's own box, which the hint stands under, or
  /// over where the room under it runs out; null for the whole box. UIKit:
  /// the configuration's `sourceRect`.
  final Rect? rect,
}) {
  /// A hint that says [message] by [rect].
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassTooltipConfiguration &&
      other.message == message &&
      other.rect == rect;

  @override
  int get hashCode => Object.hash(message, rect);

  @override
  String toString() => 'GlassTooltipConfiguration($message, rect: $rect)';
}

/// The geometry of a [GlassTooltip]: its panel and where the panel stands.
///
/// The tooltip places the panel by [gap], [margin] and [maxWidth]; the
/// default panel draws with [radius], [padding] and [shortcutGap], and a
/// panel of the app's own ([GlassTooltipStyle.builder]) reads them from its
/// [GlassTooltipDetails].
///
/// Fidelity. Not measured on iOS: the defaults are stand-ins.
///
/// See also:
///
///  * [GlassTooltipStyle.metrics], which holds them.
@immutable
final class const GlassTooltipMetrics({
  /// The radius of the panel's corners, 10 by default.
  final double radius = 10,

  /// The space around the panel's text, 10 across and 6 down by default.
  final EdgeInsets padding = const EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 6,
  ),

  /// The space between the message and the shortcut, 12 by default.
  final double shortcutGap = 12,

  /// The widest the panel grows, 320 by default.
  final double maxWidth = 320,

  /// The space between the child and the panel, 6 by default.
  final double gap = 6,

  /// The least space between the panel and the edges of the safe area, 8
  /// by default.
  final double margin = 8,
}) with Diagnosticable {
  /// Describes a tooltip's geometry; a field left out takes its default.
  this;

  /// These metrics with the given fields replaced.
  GlassTooltipMetrics copyWith({
    double? radius,
    EdgeInsets? padding,
    double? shortcutGap,
    double? maxWidth,
    double? gap,
    double? margin,
  }) => GlassTooltipMetrics(
    radius: radius ?? this.radius,
    padding: padding ?? this.padding,
    shortcutGap: shortcutGap ?? this.shortcutGap,
    maxWidth: maxWidth ?? this.maxWidth,
    gap: gap ?? this.gap,
    margin: margin ?? this.margin,
  );

  /// The metrics between [a] and [b] at [t]; a null end jumps to the other
  /// at the middle.
  static GlassTooltipMetrics? lerp(
    GlassTooltipMetrics? a,
    GlassTooltipMetrics? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return GlassTooltipMetrics(
      radius: lerpDouble(a.radius, b.radius, t)!,
      padding: EdgeInsets.lerp(a.padding, b.padding, t)!,
      shortcutGap: lerpDouble(a.shortcutGap, b.shortcutGap, t)!,
      maxWidth: lerpDouble(a.maxWidth, b.maxWidth, t)!,
      gap: lerpDouble(a.gap, b.gap, t)!,
      margin: lerpDouble(a.margin, b.margin, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassTooltipMetrics &&
      other.radius == radius &&
      other.padding == padding &&
      other.shortcutGap == shortcutGap &&
      other.maxWidth == maxWidth &&
      other.gap == gap &&
      other.margin == margin;

  @override
  int get hashCode =>
      Object.hash(radius, padding, shortcutGap, maxWidth, gap, margin);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('radius', radius))
      ..add(DiagnosticsProperty<EdgeInsets>('padding', padding))
      ..add(DoubleProperty('shortcutGap', shortcutGap))
      ..add(DoubleProperty('maxWidth', maxWidth))
      ..add(DoubleProperty('gap', gap))
      ..add(DoubleProperty('margin', margin));
  }
}

/// The look of a [GlassTooltip]; a null field leaves it to the theme's
/// style, then the default.
///
/// Flutter: `TooltipThemeData`.
///
/// See also:
///
///  * [GlassTooltip], the tooltip it styles.
///  * [GlassTooltipMetrics], its geometry.
@immutable
class const GlassTooltipStyle({
  /// The tint of the panel's glass, or null for untinted glass, the
  /// default.
  final Color? backgroundColor,

  /// The panel's text, the message and the shortcut, over the theme's
  /// footnote style, 13 points regular; its color is the message's.
  ///
  /// It merges before the text size setting resolves the role, so a weight
  /// given here draws on the system font's weight axis.
  final TextStyle? textStyle,

  /// The shortcut; the secondary label of [GlassTheme.colorsOf] by default.
  final Color? shortcutColor,

  /// How long a mouse is over the child, moving or still, before the hint
  /// shows, half a second by default.
  final Duration? waitDuration,

  /// The geometry of the panel and of its place; null leaves it to the
  /// theme, then the defaults of [GlassTooltipMetrics].
  final GlassTooltipMetrics? metrics,

  /// Builds the panel in place of the default glass panel, or null for the
  /// default.
  ///
  /// The tooltip calls it inside its `GlassPresentationBoundary`, so the
  /// panel starts afresh as the default panel does, and places what it
  /// gives as it places its own: by [metrics], taking no pointer and no
  /// focus, and not read by screen readers. [backgroundColor], [textStyle]
  /// and [shortcutColor] are the default panel's.
  final GlassTooltipBuilder? builder,
}) extends GlassStyle<GlassTooltipStyle> with _$GlassTooltipStyle {
  /// Creates a style.
  this;
}

/// A hint that names [child] while a mouse is over it.
///
/// UIKit: `UIToolTipInteraction`. SwiftUI: `help(_:)`. Flutter: `Tooltip`.
///
/// ```dart
/// GlassTooltip(
///   message: 'New letter',
///   child: GlassButton(
///     onPressed: compose,
///     child: const Icon(CupertinoIcons.square_pencil),
///   ),
/// )
/// ```
///
/// Once a mouse has been over [child], moving or still, for the style's
/// [GlassTooltipStyle.waitDuration], half a second by default, the hint
/// shows [message] in footnote text, and [shortcut] after it, on a small
/// glass panel below [child] and centered on it, or above it where the room
/// below runs out, inside the screen's safe area (a window's buttons are
/// not in it, `GlassWindowControls`); the style's
/// [GlassTooltipStyle.metrics] give the gap, 6 points by default, the
/// margin, 8, and the widest the panel grows, 320. It follows
/// [child] while it shows and leaves at once when the mouse leaves [child]
/// or presses a button, a scroll that carries [child] away from the mouse
/// included; after a press it waits for the mouse to come back. It is not
/// modal: it dims nothing, takes no focus and no pointer, so every click
/// reaches what lies under it, and it hears the mouse over [child] without
/// joining the gesture arena, so [child] gets every touch it would get
/// without it. A touch shows nothing.
///
/// A child that draws several things in one box, such as a chart or a
/// keyboard, names each of them through [configurationAt]: the hint says
/// the message of the region the mouse is over and stands by its rect,
/// and moving into another region hides it and starts the wait again.
///
/// [style] changes the panel's colors, its text, its geometry and the wait,
/// and its [GlassTooltipStyle.builder] draws a panel of the app's own in
/// place of the glass one.
///
/// Screen readers read [message] as the tooltip of [child], which names a
/// glyph button that has no label of its own: a glass button under it takes
/// the message into its own node, any other child has it on the node it
/// stands in; the hint itself is not read, nor are the regions'
/// messages.
///
/// The hint is laid out in the nearest `Overlay` from where [child] stands,
/// with no layer around [child] while it is closed or open, so glass beside
/// [child] keeps reading what lies under it the way it would without the
/// tooltip.
///
/// Fidelity. Not measured on iOS: the wait, the place, the type and the
/// panel are stand-ins, and so is a new wait between two regions; the hint
/// shows and leaves without a fade. A rebuild of the tooltip asks
/// [configurationAt] again where the mouse rests, and the hint shown or
/// waiting takes the region's new message and rect, or leaves; a region
/// that comes under a resting mouse as [child] moves without a rebuild
/// shows nothing until the mouse moves.
///
/// See also:
///
///  * `GlassButton`, whose glyph it can name.
///  * [GlassTooltipStyle], its look.
///  * `Tooltip`, Flutter's hint.
class const GlassTooltip({
  /// What the hint says, and what screen readers read as the tooltip of
  /// [child].
  required final String message,

  /// What the hint names.
  required final Widget child,

  /// What follows the message in the hint, such as the keys of the command,
  /// in the style's [GlassTooltipStyle.shortcutColor], the secondary label
  /// by default; null for none. It follows the message of every region
  /// [configurationAt] gives.
  final Widget? shortcut,

  /// Whether a resting mouse shows the hint; screen readers read [message]
  /// either way.
  final bool enabled = true,

  /// The look, over the theme's and the tooltip's defaults.
  final GlassTooltipStyle? style,

  /// The hint for the region of [child] at a mouse's position, in [child]'s
  /// own box, or null for no hint there; with no function the hint says
  /// [message] for the whole of [child].
  ///
  /// The position and the region's rect run left to right whatever the
  /// text direction: a [child] laid out right to left finds its first
  /// region at the right end.
  ///
  /// UIKit: `UIToolTipInteractionDelegate`'s `configurationAtPoint:`.
  final GlassTooltipConfiguration? Function(Offset position)? configurationAt,
  super.key,
}) extends StatefulWidget {
  /// Names [child] with [message].
  this;

  /// How long a mouse is over the child by default before the hint shows
  /// ([GlassTooltipStyle.waitDuration]).
  static const Duration waitDuration = Duration(milliseconds: 500);

  static GlassTooltipStyle _defaults(BuildContext context) => GlassTooltipStyle(
    shortcutColor: GlassTheme.colorsOf(context).secondaryLabel,
    waitDuration: waitDuration,
    metrics: const GlassTooltipMetrics(),
  );

  @override
  State<GlassTooltip> createState() => _GlassTooltipState();
}

class _GlassTooltipState() extends State<GlassTooltip> {
  final _portal = OverlayPortalController();
  final _claims = ValueNotifier(0);
  late final _follow = FollowInteraction(
    _HoverFollower(this),
    role: InteractionRole.observer,
  );
  late GlassTooltipStyle _look;
  VoidCallback? _cancelWait;
  GlassTooltipConfiguration? _at;
  // Where the mouse last rested over the child, in its box.
  Offset _position = Offset.zero;
  bool _pressed = false;

  bool get _active => _portal.isShowing || _cancelWait != null;

  @override
  void didUpdateWidget(GlassTooltip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) {
      _drop();
    } else if (_active) {
      // The region under the mouse may say something else now, or be gone.
      final at = _configurationAt(_position);
      if (at == null) {
        _drop();
      } else {
        _at = at;
      }
    }
  }

  @override
  void dispose() {
    _cancelWait?.call();
    _claims.dispose();
    super.dispose();
  }

  GlassTooltipConfiguration? _configurationAt(Offset position) {
    final configurationAt = widget.configurationAt;
    return configurationAt == null
        ? GlassTooltipConfiguration(widget.message)
        : configurationAt(position);
  }

  void _hover(PointerHoverInput input) {
    if (!input.inside) {
      _pressed = false;
      _hide();
      return;
    }
    if (!widget.enabled || _pressed) return;
    _position = input.position;
    final at = _configurationAt(_position);
    if (_active && at == _at) return;
    _hide();
    if (at == null) return;
    _at = at;
    final clock = MotionClockScope.of(context);
    final wait =
        _look.waitDuration!.inMicroseconds / Duration.microsecondsPerSecond;
    _cancelWait = clock.schedule(clock.now + wait, (_) {
      _cancelWait = null;
      if (mounted && widget.enabled) _portal.show();
    });
  }

  void _down() {
    _pressed = true;
    _hide();
  }

  void _hide() {
    _cancelWait?.call();
    _cancelWait = null;
    if (_portal.isShowing) _portal.hide();
  }

  // Takes the hint away in a rebuild: it draws nothing from this frame on.
  void _drop() {
    _cancelWait?.call();
    _cancelWait = null;
    _at = null;
    if (!_portal.isShowing) return;
    // After the frame: a flag reset; the hint is gone from this frame, and
    // its portal cannot hide while the tree builds.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _at == null) _hide();
    });
  }

  @override
  Widget build(BuildContext context) {
    _look = GlassTheme.resolveStyle(
      context,
      widget.style,
      GlassTooltip._defaults(context),
    );
    return _TooltipSemantics(
      message: widget.message,
      claims: _claims,
      child: RawTooltipScope(
        message: widget.message,
        claims: _claims,
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: _portal,
          overlayChildBuilder: _tip,
          child: InputRegion(interactions: [_follow], child: widget.child),
        ),
      ),
    );
  }

  Widget _tip(BuildContext context, OverlayChildLayoutInfo info) {
    final look = _look;
    final at = _at;
    if (at == null) return const SizedBox.shrink();
    final GlassTooltipConfiguration(:message, :rect) = at;
    final anchor = MatrixUtils.transformRect(
      info.childPaintTransform,
      rect ?? Offset.zero & info.childSize,
    );
    final details = GlassTooltipDetails(
      message: message,
      shortcut: widget.shortcut,
      metrics: look.metrics!,
    );
    final builder =
        look.builder ??
        (context, details) => _TooltipPanel(look: look, details: details);
    return GlassPresentationBoundary(
      level: null,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: ExcludeFocus(
            child: CustomSingleChildLayout(
              delegate: _TipLayout(
                anchor: anchor,
                padding: GlassInsets.overlayPaddingOf(
                  Overlay.of(context).context,
                  anchorPoint: anchor.center,
                ),
                metrics: details.metrics,
              ),
              child: Builder(builder: (context) => builder(context, details)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The default panel of a tooltip: [details]' message and shortcut in a
/// row on a small glass panel, in [look]'s colors and text.
class const _TooltipPanel({
  required final GlassTooltipStyle look,
  required final GlassTooltipDetails details,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final GlassTooltipDetails(:message, :shortcut, :metrics) = details;
    return GlassSurface(
      shape: LiquidRoundedSuperellipse(radius: metrics.radius),
      glass: Glass.regular(tint: look.backgroundColor),
      child: Padding(
        padding: metrics.padding,
        child: GlassDefaultTextStyle(
          role: GlassTextRole.footnote,
          style: look.textStyle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(message)),
              if (shortcut != null) ...[
                SizedBox(width: metrics.shortcutGap),
                DefaultTextStyle.merge(
                  style: TextStyle(
                    color: GlassDynamicColor.maybeResolve(
                      look.shortcutColor,
                      context,
                    ),
                  ),
                  child: shortcut,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hears the mouse come over a tooltip's child, move over it and leave it,
/// and the presses on it.
final class _HoverFollower(final _GlassTooltipState state)
    extends PointerFollower {
  @override
  void down(PointerDownInput input) => state._down();

  @override
  void move(PointerMoveInput input) {}

  @override
  void up(PointerUpInput input) {}

  @override
  void cancel(PointerCancelInput input) {}

  @override
  void hover(PointerHoverInput input) => state._hover(input);
}

/// Places a tooltip's hint under [anchor], or over it where the room under
/// it runs out, inside the overlay less [padding] and the [metrics]'
/// margin.
class _TipLayout({
  required final Rect anchor,
  required final EdgeInsets padding,
  required final GlassTooltipMetrics metrics,
}) extends SingleChildLayoutDelegate {
  Rect _room(Size size) => AnchoredPlacement.safeArea(
    size,
    padding,
    horizontalMargin: metrics.margin,
    verticalMargin: metrics.margin,
  );

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = _room(constraints.biggest);
    return BoxConstraints.loose(
      Size(math.max(0, math.min(room.width, metrics.maxWidth)), room.height),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final room = _room(size);
    final aboveBottom = anchor.top - metrics.gap;
    final placed = AnchoredPlacement.placeVertically(
      belowTop: anchor.bottom + metrics.gap,
      aboveBottom: aboveBottom,
      height: childSize.height,
      safe: room,
      forceBelow: aboveBottom - childSize.height < room.top,
    );
    return Offset(
      AnchoredPlacement.clampHorizontal(
        idealLeft: anchor.center.dx - childSize.width / 2,
        width: childSize.width,
        safe: room,
      ),
      math.max(
        room.top,
        math.min(placed.top, room.bottom - childSize.height),
      ),
    );
  }

  @override
  bool shouldRelayout(_TipLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      padding != oldDelegate.padding ||
      metrics != oldDelegate.metrics;
}

// Names the node [child] stands in with [message] while no control under
// it has taken the message as its own.
class const _TooltipSemantics({
  required final String message,
  required final ValueNotifier<int> claims,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderTooltipSemantics createRenderObject(BuildContext context) =>
      _RenderTooltipSemantics(message, claims);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTooltipSemantics renderObject,
  ) {
    renderObject
      ..message = message
      ..claims = claims;
  }
}

class _RenderTooltipSemantics(
  var String _message,
  var ValueNotifier<int> _claims,
) extends RenderProxyBox {
  String get message => _message;
  set message(String value) {
    if (value == _message) return;
    _message = value;
    markNeedsSemanticsUpdate();
  }

  ValueNotifier<int> get claims => _claims;
  set claims(ValueNotifier<int> value) {
    if (identical(value, _claims)) return;
    if (attached) {
      _claims.removeListener(markNeedsSemanticsUpdate);
      value.addListener(markNeedsSemanticsUpdate);
    }
    _claims = value;
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _claims.addListener(markNeedsSemanticsUpdate);
  }

  @override
  void detach() {
    _claims.removeListener(markNeedsSemanticsUpdate);
    super.detach();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (_claims.value == 0) config.tooltip = _message;
  }
}
