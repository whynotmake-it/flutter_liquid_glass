import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A part of the window that its child lays out in as in a window of its
/// own: what the window takes at an edge the pane reaches stays its child's,
/// and an edge it does not reach takes nothing of it.
///
/// UIKit: the view of a child view controller, whose safe area is the part
/// of the window's that its frame overlaps. SwiftUI: none. Flutter:
/// `MediaQuery.removePadding`, which writes the padding alone.
///
/// ```dart
/// Row(
///   children: [
///     SizedBox(width: 320, child: GlassPane(right: false, child: list)),
///     Expanded(child: GlassPane(left: false, child: detail)),
///   ],
/// )
/// ```
///
/// A pane writes everything its child reads of the box it shows in from one
/// value, so the parts cannot disagree:
/// - The safe area: at a side the pane reaches, the padding and view padding
///   of the box around it, at least [covered]; at a side it does not reach,
///   [covered] alone, and no view inset.
/// - The keyboard: a pane that does not reach the bottom gives its child
///   none ([GlassKeyboard.heightOf] and [GlassKeyboard.of] read 0).
/// - The window ([GlassEnvironment]): the window buttons at a side it reaches
///   along a top it reaches, and iPhone Duo's bar column at a side it
///   reaches.
/// - Its bars: their rows start past [covered] and the window buttons, and
///   they keep the navigation bar of the window around the pane, as a split
///   view's columns keep the window's whatever their own width.
///
/// A pane places nothing: its child stands where the layout around it puts
/// it. A pane made with [GlassPane.new] keeps the size of the box around it;
/// one made with [GlassPane.frame] gives its child the frame's size, and the
/// display features and what the hardware covers in its own coordinates.
///
/// See also:
///
///  * [GlassEnvironmentOverride], which gives a subtree other window facts,
///    such as the size class of a pane's own width, given inside the pane.
///  * [GlassKeyboardInsets], the keyboard in a box's own terms.
///  * `SafeArea`, which pads its child by the safe area instead of passing
///    it on.
class GlassPane extends StatelessWidget {
  /// A pane reaching the sides of the box around it that [left], [top],
  /// [right] and [bottom] say, [covered] at its sides.
  const GlassPane({
    required this.child,
    this.left = true,
    this.top = true,
    this.right = true,
    this.bottom = true,
    this.covered = EdgeInsets.zero,
    super.key,
  }) : frame = null,
       within = null;

  /// A pane laid out at [frame] in a box [within] big: it reaches the sides
  /// of that box which [frame] touches.
  GlassPane.frame(
    Rect this.frame, {
    required Size this.within,
    required this.child,
    this.covered = EdgeInsets.zero,
    super.key,
  }) : left = _reachesStart(frame.left),
       top = _reachesStart(frame.top),
       right = _reachesEnd(frame.right, within.width),
       bottom = _reachesEnd(frame.bottom, within.height);

  /// The part of the window the pane holds.
  final Widget child;

  /// Whether the pane reaches the left side of the box around it.
  final bool left;

  /// Whether the pane reaches the top of the box around it.
  final bool top;

  /// Whether the pane reaches the right side of the box around it.
  final bool right;

  /// Whether the pane reaches the bottom of the box around it.
  final bool bottom;

  /// How far in from the pane's sides something covers it, such as a
  /// sidebar over its leading side: its child's safe area takes at least
  /// that much there, and the rows of its bars start past it.
  final EdgeInsetsGeometry covered;

  /// Where the pane stands in the box around it, or null for a pane given
  /// its sides.
  final Rect? frame;

  /// The size of the box [frame] is in, or null for a pane given its sides.
  final Size? within;

  @override
  Widget build(BuildContext context) => switch ((frame, within)) {
    (final frame?, final within?) => GlassBandPane(
      frame: frame,
      within: within,
      covered: covered,
      child: child,
    ),
    _ => _writePane(
      context,
      sides: (left: left, top: top, right: right, bottom: bottom),
      covered: covered,
      child: child,
    ),
  };

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('left', value: left, ifFalse: 'left not reached'))
      ..add(FlagProperty('top', value: top, ifFalse: 'top not reached'))
      ..add(FlagProperty('right', value: right, ifFalse: 'right not reached'))
      ..add(
        FlagProperty('bottom', value: bottom, ifFalse: 'bottom not reached'),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'covered',
          covered,
          defaultValue: EdgeInsets.zero,
        ),
      )
      ..add(DiagnosticsProperty<Rect>('frame', frame, defaultValue: null))
      ..add(DiagnosticsProperty<Size>('within', within, defaultValue: null));
  }
}

/// A [GlassPane.frame] whose display features leave out the one at [band]:
/// the band a split view's columns stand on either side of, which neither
/// column reads as a display feature of its own.
@internal
class const GlassBandPane({
  /// Where the pane stands in the box around it.
  required final Rect frame,

  /// The size of the box [frame] is in.
  required final Size within,

  /// The part of the window the pane holds.
  required final Widget child,

  /// The bounds of the display feature the pane leaves out, in the
  /// coordinates of the box around it, or null.
  final Rect? band,

  /// See [GlassPane.covered].
  final EdgeInsetsGeometry covered = EdgeInsets.zero,
  super.key,
}) extends StatelessWidget {
  /// A pane at [frame] in a box [within] big, without the display feature
  /// at [band].
  this;

  @override
  Widget build(BuildContext context) => _writePane(
    context,
    sides: (
      left: _reachesStart(frame.left),
      top: _reachesStart(frame.top),
      right: _reachesEnd(frame.right, within.width),
      bottom: _reachesEnd(frame.bottom, within.height),
    ),
    covered: covered,
    frame: frame,
    band: band,
    child: child,
  );
}

const double _tolerance = 0.5;

bool _reachesStart(double edge) => edge <= _tolerance;

bool _reachesEnd(double edge, double extent) => edge >= extent - _tolerance;

typedef _Sides = ({bool left, bool top, bool right, bool bottom});

Widget _writePane(
  BuildContext context, {
  required _Sides sides,
  required EdgeInsetsGeometry covered,
  required Widget child,
  Rect? frame,
  Rect? band,
}) {
  final (:left, :top, :right, :bottom) = sides;
  final media = MediaQuery.of(context);
  final direction = Directionality.of(context);
  final cover = covered.resolve(direction);
  EdgeInsets reach(EdgeInsets enclosing) => EdgeInsets.fromLTRB(
    left ? math.max(enclosing.left, cover.left) : cover.left,
    top ? math.max(enclosing.top, cover.top) : cover.top,
    right ? math.max(enclosing.right, cover.right) : cover.right,
    bottom ? math.max(enclosing.bottom, cover.bottom) : cover.bottom,
  );
  final insets = media.viewInsets;
  var data = media.copyWith(
    padding: reach(media.padding),
    viewPadding: reach(media.viewPadding),
    viewInsets: EdgeInsets.fromLTRB(
      left ? insets.left : 0,
      top ? insets.top : 0,
      right ? insets.right : 0,
      bottom ? insets.bottom : 0,
    ),
  );
  final environment = GlassEnvironment.of(context);
  List<Rect>? occlusions;
  if (frame != null) {
    final shift = -frame.topLeft;
    final box = Offset.zero & frame.size;
    data = data.copyWith(
      size: frame.size,
      displayFeatures: [
        for (final feature in media.displayFeatures)
          if (feature.bounds != band)
            if (feature.bounds.shift(shift) case final bounds
                when bounds.overlaps(box))
              DisplayFeature(
                bounds: bounds,
                type: feature.type,
                state: feature.state,
              ),
      ],
    );
    occlusions = [
      for (final occlusion in environment.occlusions) occlusion.shift(shift),
    ];
  }
  final buttons = environment.windowControls;
  final controls = GlassWindowControls(
    left: top && left ? buttons.left : null,
    right: top && right ? buttons.right : null,
    lineCenter: buttons.lineCenter,
  );
  final column = environment.barColumn;
  final barInset = GlassBarInset.of(context);
  final barLeft = left ? math.max(barInset.left, cover.left) : cover.left;
  final barRight = right ? math.max(barInset.right, cover.right) : cover.right;
  final ltr = direction == TextDirection.ltr;
  final window = context
      .dependOnInheritedWidgetOfExactType<NavigationBarWindow>();
  final carriers = NavigationBarWindow(
    size: BarRoom.navigationSizeOf(context),
    rowTop: window?.rowTop,
    sheet: window?.sheet ?? false,
    child: GlassEnvironmentOverride(
      windowControls: controls.isEmpty ? GlassWindowControls.none : controls,
      barColumn: switch (column.side) {
        GlassBarColumnSide.left when left => column,
        GlassBarColumnSide.right when right => column,
        _ => GlassBarColumn.none,
      },
      occlusions: occlusions,
      child: GlassBarInset(
        leading: ltr ? barLeft : barRight,
        trailing: ltr ? barRight : barLeft,
        child: child,
      ),
    ),
  );
  // One root whichever sides the pane reaches, so its content keeps its
  // state when a change of layout moves the pane off the bottom.
  return GlassKeyboardInsets(
    data: data,
    height: data.viewInsets.bottom,
    restHeight: bottom ? GlassKeyboard.of(context).restHeight : 0,
    child: carriers,
  );
}
