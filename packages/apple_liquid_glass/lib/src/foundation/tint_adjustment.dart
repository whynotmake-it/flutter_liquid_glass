import 'dart:math' as math;

import 'package:apple_liquid_glass/src/foundation/presentation_stack.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// How the tint shows at a place.
///
/// UIKit: `UIView.TintAdjustmentMode`, whose automatic mode is a place
/// without a [GlassTintAdjustment] of its own.
enum GlassTintAdjustmentMode() {
  /// The tint as it is.
  normal,

  /// The tint dimmed to grey ([GlassTintAdjustment.dim]), as a window shows
  /// it under an alert, an action sheet or a popover.
  dimmed,
}

/// Sets how the tint shows in [child], whatever is presented over it.
///
/// The tint of a window turns grey while an alert, an action sheet or a
/// popover is up over it, as iOS dims it: the presentation's content stands
/// in a [GlassTintDimming], and `GlassTheme.tintOf` reads the mode at its
/// place ([of]). A place without a [GlassTintAdjustment] of its own follows the
/// presentations: it is dimmed while one shown after it is up. A
/// presentation's `GlassPresentationBoundary` stands its content one deeper
/// than where it was shown, so a sheet shown from a popover keeps its accent
/// while the window under the popover is grey.
///
/// It is not a trait, as UIKit keeps it off the trait collection: as a
/// trait, every dynamic color would rebuild with it.
///
/// UIKit: `UIView.tintAdjustmentMode`.
class const GlassTintAdjustment({
  /// The mode in [child].
  required final GlassTintAdjustmentMode mode,

  /// The subtree the mode applies to.
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  /// Shows the tint in [child] as [mode] says.
  this;

  /// How the tint shows at [context]: the mode the nearest
  /// [GlassTintAdjustment] sets, else dimmed while a presentation shown
  /// after [context]'s own place is past half its way in.
  ///
  /// The widget at [context] rebuilds when it changes.
  static GlassTintAdjustmentMode of(BuildContext context) {
    final place = context.dependOnInheritedWidgetOfExactType<_Place>();
    if (place?.mode case final mode?) return mode;
    final depth = place?.depth ?? 0;
    final over = InheritedModel.inheritFrom<_Over>(
      context,
      aspect: depth,
    )?.depth;
    return over != null && over > depth
        ? GlassTintAdjustmentMode.dimmed
        : GlassTintAdjustmentMode.normal;
  }

  /// [tint] dimmed: the grey of its luminance, at 0.8 of its alpha.
  ///
  /// Measured on the iOS 27.2 simulator (colors passport, "Tint dimming").
  static Color dim(Color tint) {
    final grey = math
        .pow(tint.withValues(alpha: 1).computeLuminance(), 1 / 2.2)
        .toDouble();
    return Color.from(alpha: tint.a * 0.8, red: grey, green: grey, blue: grey);
  }

  @override
  Widget build(BuildContext context) {
    final place = context.dependOnInheritedWidgetOfExactType<_Place>();
    return _Place(
      depth: place?.depth ?? 0,
      mode: mode,
      stackHost: place?.stackHost,
      child: child,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(EnumProperty<GlassTintAdjustmentMode>('mode', mode));
  }
}

/// The content [child] of a presentation that dims the tint of what was
/// shown before it while its [progress], 0 to 1, is past half its way in.
///
/// The dimming lasts from the frame the presentation crosses half until
/// every such presentation is back under half, a switch each way, as iOS
/// switches the color of a label's text. What was shown before it reads
/// [GlassTintAdjustmentMode.dimmed] from [GlassTintAdjustment.of].
///
/// Place it inside the presentation's `GlassPresentationBoundary`, so that
/// the presentation's own content keeps its tint. Without a `GlassScope`
/// above nothing dims.
///
/// UIKit: a presented view controller's `.dimmed` tint adjustment of the
/// window under it.
class const GlassTintDimming({
  /// How far in the presentation is, 0 to 1.
  required final ValueListenable<double> progress,

  /// The presentation's content.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Dims the tint under the presentation [child] while [progress] is past
  /// half.
  this;

  @override
  State<GlassTintDimming> createState() => _GlassTintDimmingState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<ValueListenable<double>>('progress', progress),
    );
  }
}

class _GlassTintDimmingState() extends State<GlassTintDimming> {
  VoidCallback? _forget;
  int? _depth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final depth =
        context.dependOnInheritedWidgetOfExactType<_Place>()?.depth ?? 0;
    if (depth != _depth) _register(depth);
  }

  @override
  void didUpdateWidget(GlassTintDimming oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) _register(_depth!);
  }

  void _register(int depth) {
    _forget?.call();
    _depth = depth;
    _forget = context.findAncestorStateOfType<_WindowState>()?._add(
      widget.progress,
      depth,
    );
  }

  @override
  void dispose() {
    _forget?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Package-internal members of [GlassTintAdjustment].
@internal
extension GlassTintAdjustmentInternal on GlassTintAdjustment {
  /// The window whose presentations dim the tint of what lies under them
  /// ([GlassTintDimming]): an app's `GlassScope` puts it over [child].
  static Widget window({required Widget child}) => _Window(child: child);

  /// [child] as the content of a presentation shown from [context]: one
  /// deeper than its place, with the mode of no [GlassTintAdjustment]
  /// around it, and on [stackHost]; with none, on the stack of [context]'s
  /// place where it [keepsStack], else on no stack.
  static Widget presented(
    BuildContext context, {
    required GlassStackHost? stackHost,
    required bool keepsStack,
    required Widget child,
  }) {
    final place = context.dependOnInheritedWidgetOfExactType<_Place>();
    return _Place(
      depth: (place?.depth ?? 0) + 1,
      mode: null,
      stackHost: stackHost ?? (keepsStack ? place?.stackHost : null),
      child: child,
    );
  }

  /// The stack a presentation shown from [context] stands on, or null; read
  /// once, with no dependency, as the presentation is created.
  static GlassStackHost? maybeStackHostOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Place>()?.stackHost;
}

class const _Window({required final Widget child}) extends StatefulWidget {
  @override
  State<_Window> createState() => _WindowState();
}

class _WindowState() extends State<_Window> {
  final List<(ValueListenable<double>, int)> _dimmers = [];
  int _over = 0;

  VoidCallback _add(ValueListenable<double> progress, int depth) {
    final dimmer = (progress, depth);
    _dimmers.add(dimmer);
    progress.addListener(_heard);
    _heard();
    return () {
      progress.removeListener(_heard);
      _dimmers.remove(dimmer);
      _heard();
    };
  }

  // A presentation's progress moves in the frame's motion step, where the
  // window builds again in the same frame.
  void _heard() {
    var over = 0;
    for (final (progress, depth) in _dimmers) {
      if (progress.value > 0.5) over = math.max(over, depth);
    }
    if (over == _over || !mounted) return;
    _over = over;
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.idle ||
        binding.schedulerPhase == SchedulerPhase.transientCallbacks) {
      setState(() {});
      return;
    }
    // After the frame: only a presentation removed while still past half
    // its way, without leaving, changes the tint while the framework builds.
    binding.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    binding.scheduleFrame();
  }

  @override
  void dispose() {
    for (final (progress, _) in _dimmers) {
      progress.removeListener(_heard);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _Over(depth: _over, child: widget.child);
}

// The deepest presentation past half its way in; a place shown before it,
// shallower, is dimmed.
class const _Over({required final int depth, required super.child})
    extends InheritedModel<int> {
  @override
  bool updateShouldNotify(_Over oldWidget) => depth != oldWidget.depth;

  @override
  bool updateShouldNotifyDependent(_Over oldWidget, Set<int> dependencies) =>
      dependencies.any((place) => (depth > place) != (oldWidget.depth > place));
}

// A route carries the depth and the stack of where it was shown, and not the
// mode: what is presented is no subtree of the place it was shown from.
class const _Place({
  required final int depth,
  required final GlassTintAdjustmentMode? mode,
  required final GlassStackHost? stackHost,
  required super.child,
}) extends InheritedTheme {
  @override
  Widget wrap(BuildContext context, Widget child) =>
      _Place(depth: depth, mode: null, stackHost: stackHost, child: child);

  @override
  bool updateShouldNotify(_Place oldWidget) =>
      depth != oldWidget.depth ||
      mode != oldWidget.mode ||
      !identical(stackHost, oldWidget.stackHost);
}
