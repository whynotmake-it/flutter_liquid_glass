import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/presentations/toast.style.g.dart';

/// Builds the content of a toast, usually a [GlassToast]; [toast]
/// dismisses it, as its action does.
///
/// It takes the toast's entry rather than a details value: the entry
/// outlives the build, so the content can dismiss its toast later.
typedef GlassToastBuilder = Widget Function(
  BuildContext context,
  GlassToastEntry toast,
);

/// A toast [showGlassToast] showed.
///
/// See also:
///
///  * [showGlassToast], which gives it.
///  * [GlassToaster], where the toast shows.
final class GlassToastEntry._(
  var _GlassToasterState? _host,
  final GlassToastBuilder _builder,
  final Duration? _duration,
) {
  int _actions = 0;

  /// Whether the toast is still there: false from its dismissal on, while
  /// it leaves.
  bool get isShown => _host != null;

  /// Whether a [GlassToastAction] stands in the toast, which then stays while
  /// a screen reader navigates.
  bool get hasAction => _actions > 0;

  /// Dismisses the toast, which leaves on its spring.
  ///
  /// A toast already dismissed stays so: it is safe to call more than once, and
  /// after the toast timed out.
  void dismiss() {
    final host = _host;
    _host = null;
    host?._remove(this);
  }
}

/// Shows [builder]'s toast on the nearest [GlassToaster] above [context],
/// for [duration] or, when [duration] is null, until it is dismissed.
///
/// ```dart
/// showGlassToast(
///   context: context,
///   builder: (context, toast) => GlassToast(
///     title: const Text('Moved to Archive'),
///     action: GlassButton.plain(
///       onPressed: () {
///         toast.dismiss();
///         unarchive();
///       },
///       child: const Text('Undo'),
///     ),
///   ),
/// );
/// ```
///
/// Any context under the toaster works, a page's or its navigator's: the
/// toast belongs to the toaster and outlives the page that showed it. It
/// throws without a toaster.
///
/// See also:
///
///  * [GlassToaster], where its toasts show.
///  * [GlassToast], what they usually are.
///  * `ScaffoldMessenger.showSnackBar`, Flutter's way to the same.
GlassToastEntry showGlassToast({
  required BuildContext context,
  required GlassToastBuilder builder,
  Duration? duration = GlassToaster.duration,
}) {
  final scope = context.getInheritedWidgetOfExactType<_ToasterScope>();
  if (scope == null) {
    throw FlutterError.fromParts([
      ErrorSummary('showGlassToast found no GlassToaster.'),
      ErrorHint(
        'Put a GlassToaster above the navigator, such as in '
        'WidgetsApp.builder under the GlassScope.',
      ),
    ]);
  }
  return scope.state._show(context, builder, duration);
}

/// Where the toasts of [showGlassToast] show: over [child], at the top
/// center of its safe area.
///
/// UIKit has no toast; this is the package's own. Flutter:
/// `ScaffoldMessenger` with its `SnackBar`s.
///
/// Put it above the navigator, under the `GlassScope` and the theme its
/// toasts draw with, as in `WidgetsApp.builder`. It stacks the toasts down
/// from the top, newest first, at most [maxShown]: a newer one dismisses
/// the oldest that leaves on its own, and a toast that stays until it is
/// dismissed goes only when every older one stays too. Each toast leaves
/// on its own after its duration, unless a mouse rests on it or a finger
/// holds it; a toast with an action ([GlassToastAction]) stays while a
/// screen reader navigates (`MediaQuery.accessibleNavigationOf`), as a
/// `SnackBar` does. A swipe up dismisses a toast. A toast shown or
/// dismissed from a build or a layout, or dismissed from a dispose, counts at
/// once and shows or leaves in the next frame drawn. A State's own context
/// finds no toaster any more in its dispose, so a toast is not shown there.
///
/// The stack keeps the theme's [GlassToastMetrics.margin] from the safe
/// area's edges and its [GlassToastMetrics.gap] between two toasts, and a
/// toast grows at most to its [GlassToastMetrics.maxWidth]: the
/// [GlassToastStyle] of the `GlassTheme` above the toaster places them, and
/// a toast's own style does not.
///
/// The toasts are not modal: they take no focus, and touches beside them
/// reach the app. Tab moves between the root navigator's top page and a
/// toast's action, as if the toasts lay among its routes. Screen readers
/// hear a toast as it shows (a live region) and can dismiss it. With no
/// toast the toaster adds nothing to [child]: no layer, no frame.
///
/// Fidelity. Nothing is measured: iOS shows its own notices, such as a
/// paste's, as glass capsules at the top, and the toast follows that look;
/// the sizes, springs and durations are this package's.
///
/// See also:
///
///  * [showGlassToast], which shows toasts on it.
///  * [GlassToast], the usual toast.
class const GlassToaster({
  /// The app under the toasts.
  required final Widget child,

  /// Where the toast stack aligns inside the padded area.
  final AlignmentGeometry alignment = Alignment.topCenter,

  /// The most toasts shown at once; 3 by default.
  final int maxShown = 3,
  super.key,
}) extends StatefulWidget {
  /// Creates a toaster over [child].
  this : assert(maxShown > 0, 'maxShown must be positive.');

  /// How long a toast shows by default.
  static const Duration duration = Duration(seconds: 5);

  @override
  State<GlassToaster> createState() => _GlassToasterState();
}

class _GlassToasterState() extends State<GlassToaster> {
  final _entries = <GlassToastEntry>[];
  FocusScopeNode? _routesScope;
  bool _rebuildQueued = false;

  GlassToastEntry _show(
    BuildContext context,
    GlassToastBuilder builder,
    Duration? duration,
  ) {
    final entry = GlassToastEntry._(this, builder, duration);
    final routes = Navigator.maybeOf(context, rootNavigator: true);
    _change(() {
      _entries.insert(0, entry);
      _routesScope = routes?.focusNode.enclosingScope ?? _routesScope;
    });
    final shown = [
      for (final entry in _entries)
        if (entry.isShown) entry,
    ];
    while (shown.length > widget.maxShown) {
      final oldest = shown
          .skip(1)
          .lastWhere(
            (entry) => entry._duration != null,
            orElse: () => shown.last,
          );
      shown.remove(oldest);
      oldest.dismiss();
    }
    return entry;
  }

  void _remove(GlassToastEntry entry) {
    if (mounted) _change(() => _entries.remove(entry));
  }

  void _change(VoidCallback change) {
    change();
    if (_rebuildQueued) return;
    _rebuildQueued = true;
    // A show or a dismissal can come from a build, a layout, a dependency
    // change or a dispose, in a frame or in the app's first build outside
    // one, where the toaster cannot rebuild. The list holds the change at
    // once, so the stack counts it; the rebuild waits for the end of the
    // running task, before the next frame draws.
    scheduleMicrotask(() {
      _rebuildQueued = false;
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry._host = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routes = _routesScope;
    final metrics =
        GlassTheme.styleOf<GlassToastStyle>(context)?.metrics ??
        const GlassToastMetrics();
    return _ToasterScope(
      state: this,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: Focus(
              parentNode: (routes?.context?.mounted ?? false) ? routes : null,
              canRequestFocus: false,
              skipTraversal: true,
              includeSemantics: false,
              child: _ToastStack(
                entries: List.of(_entries),
                alignment: widget.alignment,
                metrics: metrics,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _ToasterScope({
  required final _GlassToasterState state,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_ToasterScope oldWidget) => false;
}

class const _ToastStack({
  required final List<GlassToastEntry> entries,
  required final AlignmentGeometry alignment,
  required final GlassToastMetrics metrics,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final padding = GlassInsets.paddingAboveKeyboardOf(context);
    final GlassToastMetrics(:margin, :gap, :maxWidth) = metrics;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding.left + margin,
        padding.top + margin,
        padding.right + margin,
        padding.bottom + margin,
      ),
      child: Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          // The layout keeps one box whatever its toasts' sizes: a toast
          // that leaves and the toasts that stay move in it, not with it.
          child: SizedBox.expand(
            child: MotionLayout(
              planner: ToastMotion.planner,
              layoutBuilder: (context, children) => Align(
                alignment: alignment,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: children,
                ),
              ),
              children: [
                for (final entry in entries)
                  _ToastView(key: ObjectKey(entry), entry: entry, gap: gap),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _ToastView({
  required final GlassToastEntry entry,
  required final double gap,
  super.key,
}) extends StatefulWidget {
  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState() extends State<_ToastView> {
  MotionClock? _clock;
  late final MotionValue<double> _drag;
  late final List<Interaction> _interactions = [
    FollowInteraction(_Hold(this), role: InteractionRole.observer),
    DragInteraction(
      axis: Axis.vertical,
      contendsWithControls: true,
      global: true,
      onUpdate: _dragged,
      onEnd: _released,
      onCancel: (_) => _settle(),
    ),
    CommandInteraction(onDismiss: (_) => widget.entry.dismiss()),
  ];
  VoidCallback? _cancelTimer;
  bool _hovered = false;
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_clock != null) return;
    final clock = _clock = MotionClockScope.of(context);
    _drag = MotionValue<double>(0, clock: clock);
    _arm();
  }

  @override
  void dispose() {
    _cancelTimer?.call();
    super.dispose();
  }

  void _arm() {
    _cancelTimer?.call();
    _cancelTimer = null;
    final duration = widget.entry._duration;
    final clock = _clock;
    if (duration == null || clock == null || _hovered || _pressed) return;
    final seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;
    _cancelTimer = clock.schedule(clock.now + seconds, (_) {
      _cancelTimer = null;
      if (!mounted) return;
      final entry = widget.entry;
      if (entry.hasAction && MediaQuery.accessibleNavigationOf(context)) {
        return;
      }
      entry.dismiss();
    });
  }

  void _hold({bool? hovered, bool? pressed}) {
    _hovered = hovered ?? _hovered;
    _pressed = pressed ?? _pressed;
    if (_hovered || _pressed) {
      _cancelTimer?.call();
      _cancelTimer = null;
    } else if (_cancelTimer == null) {
      _arm();
    }
  }

  void _dragged(DragInteractionDetails details) =>
      _drag.target = ToastMotion.drag.apply(details.translation.dy);

  void _released(DragInteractionDetails details) {
    if (ToastMotion.dismisses(details.translation.dy, details.velocity.dy)) {
      widget.entry.dismiss();
      return;
    }
    _settle();
  }

  void _settle() => ToastMotion.settle(_drag);

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.gap),
        child: MotionTransition(
          translateY: _drag,
          child: InputRegion(
            interactions: _interactions,
            child: _ToastScope(
              entry: entry,
              child: Builder(
                builder: (context) => entry._builder(context, entry),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _Hold(final _ToastViewState _view) extends PointerFollower {
  @override
  void down(PointerDownInput input) => _view._hold(pressed: true);

  @override
  void move(PointerMoveInput input) {}

  @override
  void up(PointerUpInput input) => _view._hold(pressed: false);

  @override
  void cancel(PointerCancelInput input) => _view._hold(pressed: false);

  @override
  void hover(PointerHoverInput input) => _view._hold(hovered: input.inside);
}

class const _ToastScope({
  required final GlassToastEntry entry,
  required super.child,
}) extends InheritedWidget {
  static GlassToastEntry? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ToastScope>()?.entry;

  @override
  bool updateShouldNotify(_ToastScope oldWidget) => entry != oldWidget.entry;
}

/// The geometry of a [GlassToast] and of the stack a [GlassToaster] shows
/// toasts in.
///
/// A toast reads the body's fields from its [GlassToastStyle] over the
/// theme's. The toaster reads [margin], [gap] and [maxWidth] from the
/// theme's style alone, at its own context.
///
/// Fidelity. Nothing is measured: the defaults are this package's, after the
/// glass capsules iOS shows its own notices in.
///
/// See also:
///
///  * [GlassToastStyle.metrics], which holds them.
@immutable
final class const GlassToastMetrics({
  /// The radius of the body's corners, 22 by default: half the least height
  /// of a toast, so a toast of one line is a capsule.
  final double radius = 22,

  /// The size of the icon at the default text size, 20 by default; it
  /// grows with the text size setting as the title does.
  final double iconSize = 20,

  /// The space between the icon and the text, 10 by default.
  final double iconGap = 10,

  /// The space between the text and the action, 8 by default.
  final double actionGap = 8,

  /// The space before the text of a toast without an icon, 20 by default.
  final double leadingInset = 20,

  /// The space before the icon, 14 by default.
  final double leadingInsetWithIcon = 14,

  /// The space above and below the text of a toast without an action, 12 by
  /// default.
  final double verticalInset = 12,

  /// The space above, after and below the content of a toast with an
  /// action, 4 by default.
  final double actionInset = 4,

  /// The space after the text of a toast without an action, 20 by default.
  final double trailingInset = 20,

  /// The space between the safe area's edges and the stack, 8 by default.
  final double margin = 8,

  /// The space between two toasts of the stack, 8 by default.
  final double gap = 8,

  /// The widest a toast of the stack grows, 400 by default.
  final double maxWidth = 400,
}) with Diagnosticable {
  /// Describes a toast's geometry; a field left out takes its default.
  this;

  /// These metrics with the given fields replaced.
  GlassToastMetrics copyWith({
    double? radius,
    double? iconSize,
    double? iconGap,
    double? actionGap,
    double? leadingInset,
    double? leadingInsetWithIcon,
    double? verticalInset,
    double? actionInset,
    double? trailingInset,
    double? margin,
    double? gap,
    double? maxWidth,
  }) => GlassToastMetrics(
    radius: radius ?? this.radius,
    iconSize: iconSize ?? this.iconSize,
    iconGap: iconGap ?? this.iconGap,
    actionGap: actionGap ?? this.actionGap,
    leadingInset: leadingInset ?? this.leadingInset,
    leadingInsetWithIcon: leadingInsetWithIcon ?? this.leadingInsetWithIcon,
    verticalInset: verticalInset ?? this.verticalInset,
    actionInset: actionInset ?? this.actionInset,
    trailingInset: trailingInset ?? this.trailingInset,
    margin: margin ?? this.margin,
    gap: gap ?? this.gap,
    maxWidth: maxWidth ?? this.maxWidth,
  );

  /// The metrics between [a] and [b] at [t]; a null end jumps to the other
  /// at the middle.
  static GlassToastMetrics? lerp(
    GlassToastMetrics? a,
    GlassToastMetrics? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return GlassToastMetrics(
      radius: lerpDouble(a.radius, b.radius, t)!,
      iconSize: lerpDouble(a.iconSize, b.iconSize, t)!,
      iconGap: lerpDouble(a.iconGap, b.iconGap, t)!,
      actionGap: lerpDouble(a.actionGap, b.actionGap, t)!,
      leadingInset: lerpDouble(a.leadingInset, b.leadingInset, t)!,
      leadingInsetWithIcon: lerpDouble(
        a.leadingInsetWithIcon,
        b.leadingInsetWithIcon,
        t,
      )!,
      verticalInset: lerpDouble(a.verticalInset, b.verticalInset, t)!,
      actionInset: lerpDouble(a.actionInset, b.actionInset, t)!,
      trailingInset: lerpDouble(a.trailingInset, b.trailingInset, t)!,
      margin: lerpDouble(a.margin, b.margin, t)!,
      gap: lerpDouble(a.gap, b.gap, t)!,
      maxWidth: lerpDouble(a.maxWidth, b.maxWidth, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassToastMetrics &&
      other.radius == radius &&
      other.iconSize == iconSize &&
      other.iconGap == iconGap &&
      other.actionGap == actionGap &&
      other.leadingInset == leadingInset &&
      other.leadingInsetWithIcon == leadingInsetWithIcon &&
      other.verticalInset == verticalInset &&
      other.actionInset == actionInset &&
      other.trailingInset == trailingInset &&
      other.margin == margin &&
      other.gap == gap &&
      other.maxWidth == maxWidth;

  @override
  int get hashCode => Object.hash(
    radius,
    iconSize,
    iconGap,
    actionGap,
    leadingInset,
    leadingInsetWithIcon,
    verticalInset,
    actionInset,
    trailingInset,
    margin,
    gap,
    maxWidth,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('radius', radius))
      ..add(DoubleProperty('iconSize', iconSize))
      ..add(DoubleProperty('iconGap', iconGap))
      ..add(DoubleProperty('actionGap', actionGap))
      ..add(DoubleProperty('leadingInset', leadingInset))
      ..add(DoubleProperty('leadingInsetWithIcon', leadingInsetWithIcon))
      ..add(DoubleProperty('verticalInset', verticalInset))
      ..add(DoubleProperty('actionInset', actionInset))
      ..add(DoubleProperty('trailingInset', trailingInset))
      ..add(DoubleProperty('margin', margin))
      ..add(DoubleProperty('gap', gap))
      ..add(DoubleProperty('maxWidth', maxWidth));
  }
}

/// The look of a [GlassToast]; a null field leaves it to the theme's style,
/// then the default.
///
/// The theme's style also places the toaster's stack: its [metrics] give
/// the stack's margin, the gap between toasts and the widest a toast grows
/// ([GlassToaster]).
///
/// See also:
///
///  * [GlassToast], the toast it styles.
///  * [GlassToastMetrics], its geometry.
@immutable
class const GlassToastStyle({
  /// The tint of the toast's glass, or null for untinted glass, the
  /// default.
  final Color? backgroundColor,

  /// The icon and the title; the label of [GlassTheme.colorsOf] by default.
  /// A color in [titleTextStyle] wins over it for the title.
  final Color? foregroundColor,

  /// The subtitle; the secondary label of [GlassTheme.colorsOf] by default.
  /// A color in [subtitleTextStyle] wins over it.
  final Color? subtitleColor,

  /// The title, over the theme's subheadline style, 15 points; semibold by
  /// default.
  ///
  /// It merges before the text size setting resolves the role, so a weight
  /// given here draws on the system font's weight axis.
  final TextStyle? titleTextStyle,

  /// The subtitle, over the theme's footnote style, 13 points regular.
  final TextStyle? subtitleTextStyle,

  /// The geometry of the toast's body and, in the theme's style, of the
  /// toaster's stack; null leaves it to the theme, then the defaults of
  /// [GlassToastMetrics].
  final GlassToastMetrics? metrics,
}) extends GlassStyle<GlassToastStyle> with _$GlassToastStyle {
  /// Creates a style.
  this;
}

/// The look of a toast: an [icon], a [title] with a [subtitle] under it,
/// and an [action] at its end, on a body of glass.
///
/// The body is a capsule while the toast holds one line and rounds its
/// corners by its metrics' radius ([GlassToastMetrics.radius]) as its text
/// wraps. The title is subheadline semibold and the subtitle footnote in
/// the secondary label; the icon takes the label color, and an icon of its
/// own color, such as a red mark for a failure, keeps it. Give [action] a
/// `GlassButton.plain`: a glass button on glass reads as a second toast.
/// [style] changes the colors, the text and the geometry.
///
/// A toast with an [action] stays while a screen reader navigates: the
/// toast marks it with a [GlassToastAction].
///
/// See also:
///
///  * [GlassToaster], which stacks toasts.
///  * [showGlassToast], which shows one.
///  * [GlassToastStyle], its look.
class const GlassToast({
  /// What the toast says, usually a [Text].
  required final Widget title,

  /// What stands before the text, such as a symbol, or null for nothing.
  final Widget? icon,

  /// What the toast adds under its title, or null for nothing.
  final Widget? subtitle,

  /// The toast's action, such as an undo, or null for none.
  final Widget? action,

  /// The look, over the theme's and the toast's defaults.
  final GlassToastStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates the look of a toast.
  this;

  static GlassToastStyle _defaults(BuildContext context) {
    final GlassResolvedColorScheme(:label, :secondaryLabel) =
        GlassTheme.colorsOf(context);
    return GlassToastStyle(
      foregroundColor: label,
      subtitleColor: secondaryLabel,
      titleTextStyle: const TextStyle(fontWeight: FontWeight.w600),
      metrics: const GlassToastMetrics(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(context, style, _defaults(context));
    final metrics = look.metrics!;
    final icon = this.icon;
    final subtitle = this.subtitle;
    final action = this.action;
    final edge = action == null ? metrics.verticalInset : metrics.actionInset;
    return GlassSurface(
      shape: LiquidRoundedSuperellipse(radius: metrics.radius),
      glass: Glass.regular(tint: look.backgroundColor),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: 2 * metrics.radius),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            icon == null ? metrics.leadingInset : metrics.leadingInsetWithIcon,
            edge,
            action == null ? metrics.trailingInset : metrics.actionInset,
            edge,
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              color: GlassDynamicColor.maybeResolve(
                look.foregroundColor,
                context,
              ),
              size: GlassTextScale.of(
                context,
                role: GlassTextRole.subheadline,
              ).scaler.scale(metrics.iconSize),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[icon, SizedBox(width: metrics.iconGap)],
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassDefaultTextStyle(
                        role: GlassTextRole.subheadline,
                        style: TextStyle(
                          color: look.foregroundColor,
                        ).merge(look.titleTextStyle),
                        child: title,
                      ),
                      if (subtitle != null)
                        GlassDefaultTextStyle(
                          role: GlassTextRole.footnote,
                          style: TextStyle(
                            color: look.subtitleColor,
                          ).merge(look.subtitleTextStyle),
                          child: subtitle,
                        ),
                    ],
                  ),
                ),
                if (action != null) ...[
                  SizedBox(width: metrics.actionGap),
                  GlassToastAction(child: action),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks [child] as an action of the toast it stands in, such as an undo:
/// a toast with an action stays while a screen reader navigates
/// (`MediaQuery.accessibleNavigationOf`), so the reader's user can reach
/// it, as a `SnackBar` with an action does.
///
/// [GlassToast] marks its `action` with one; a toast body of the app's own
/// marks its action the same way. The toast holds while any of its marks
/// stands, and lets go when the last one leaves. Outside a toast it does
/// nothing.
///
/// ```dart
/// showGlassToast(
///   context: context,
///   builder: (context, toast) => MyNotice(
///     undo: GlassToastAction(
///       child: GlassButton.plain(
///         onPressed: toast.dismiss,
///         child: const Text('Undo'),
///       ),
///     ),
///   ),
/// );
/// ```
///
/// See also:
///
///  * [GlassToastEntry.hasAction], which tells whether a toast has one.
///  * [GlassToaster], which holds the toast.
class const GlassToastAction({
  /// The action, usually a `GlassButton.plain`.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Marks [child] as the action of the toast it stands in.
  this;

  @override
  State<GlassToastAction> createState() => _GlassToastActionState();
}

class _GlassToastActionState() extends State<GlassToastAction> {
  GlassToastEntry? _entry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final entry = _ToastScope.maybeOf(context);
    if (identical(entry, _entry)) return;
    _entry?._actions -= 1;
    entry?._actions += 1;
    _entry = entry;
  }

  @override
  void dispose() {
    _entry?._actions -= 1;
    _entry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
