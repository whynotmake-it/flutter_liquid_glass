import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/raw/swipe_actions.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/raw.dart'
    show GlassSwipeAction, GlassSwipeActionDetails, GlassSwipeActionsController;

part 'package:apple_liquid_glass/src/widgets/controls/swipe_actions.style.g.dart';

/// The look of a [GlassSwipeActions] row, like Flutter's `ButtonStyle`.
///
/// A row looks a field up in its own style, then in the theme's, then in its
/// defaults; [merge] combines two styles the same way. An action's own
/// [GlassSwipeAction.backgroundColor] and [GlassSwipeAction.foregroundColor]
/// win over the style.
///
/// See also:
///
///  * [GlassSwipeActions], the row it styles.
///  * [GlassSwipeActionButton], the action it draws by default.
@immutable
class const GlassSwipeActionsStyle({
  /// What the moved row is drawn on: systemGray5 by default.
  final Color? swipedColor,

  /// What shows behind the open strip: the page's background, as UIKit cuts
  /// the card there. A list section sets its page's (systemGroupedBackground,
  /// systemBackground in a plain list) where the theme sets none; outside a
  /// section it is systemGroupedBackground.
  final Color? revealColor,

  /// The fill of an action that does not destroy: systemGray3 by default.
  final Color? backgroundColor,

  /// The fill of a destructive action: systemRed by default.
  final Color? destructiveBackgroundColor,

  /// The color of an action's label on the style's fills: white by default.
  /// On an action's own [GlassSwipeAction.backgroundColor] the label takes
  /// white or black, whichever reads on it.
  final Color? foregroundColor,

  /// The title's style, before the text size setting scales it: the footnote
  /// role by default.
  final TextStyle? textStyle,

  /// The ring around an action focused from the keyboard; null derives it
  /// from systemBlue as Flutter's Cupertino controls do, and a transparent
  /// color draws none.
  final Color? focusColor,

  /// What a mouse over an action adds to it; null for a pressed glass's
  /// wash, and a transparent color shows none.
  final Color? hoverColor,

  /// Builds each action in place of [GlassSwipeActionButton]; the row then
  /// draws its actions with no other field but [swipedColor] and
  /// [revealColor].
  ///
  /// Null leaves it to the theme's builder, then the default look.
  final GlassSwipeActionBuilder? builder,
}) extends GlassStyle<GlassSwipeActionsStyle> with _$GlassSwipeActionsStyle {
  /// Creates a style.
  this;
}

/// A row that a finger swipes sideways to show its actions: [trailing]
/// toward its trailing edge, [leading] toward its leading edge.
///
/// UIKit: `trailingSwipeActionsConfigurationForRowAt` and
/// `leadingSwipeActionsConfigurationForRowAt`. SwiftUI: `swipeActions`.
/// Flutter: `Slidable` of flutter_slidable.
///
/// Its behavior is [RawGlassSwipeActions]'s: the row follows the finger and
/// settles open or closed by the direction of a release faster than 50
/// points a second, by how far it stands open below that; a full swipe
/// ([trailingFullSwipe], [leadingFullSwipe]) commits only as the finger
/// moves the row most of its width and performs the side's first action on
/// release, as UIKit's `performsFirstActionWithFullSwipe`: a destructive
/// trailing one with the row swept off, for the app to remove, any other with
/// the row on its way home; a quick short
/// flick only opens the row. A tap on the open row closes it, and so does a
/// scroll, or a swipe of another row of the same `GlassListSection` or
/// `GlassSliverListSection`. A [controller] opens and closes it from code
/// and hears which side is open; an action's [GlassSwipeAction.confirm]
/// holds the row until it answers.
///
/// It draws UIKit 27.2's look, which [style] changes: the moved row turns
/// systemGray5 with a round end toward the actions, the strip behind them
/// shows the page's background, and each action is a [GlassSwipeActionButton]
/// 8 points shorter than the strip under the row (44 in a 53 point row), up
/// to 80 where its side has an action with a title alone and up to 50
/// otherwise, in its fill (systemRed for a destructive one, systemGray3
/// otherwise): a white title in the footnote style, 13 points at the default
/// text size and up to 17 at XXL, with 12 points on each side, or an
/// [GlassSwipeAction.icon], 60 points wide alone and 50, a circle, once its
/// side's buttons are capped at 50 tall. The actions of a side with a title
/// alone have corners of 16 points, the others are capsules. The buttons of a
/// side share the widest one's width where the row holds them so, else each
/// takes its own; where the row does not hold even that, an action with an icon
/// drops its title, as it does when the title is taller than its button. Where
/// every action of a side has an icon and a title and the strip is 60 points
/// tall or more with room for a button 30 tall, the icon stands in a capsule 60
/// wide (a 50 point circle once there is room for one) with the title beneath
/// it, 4 points below, in secondaryLabel, as iOS stands them at the
/// accessibility text sizes. They grow from nothing as the strip opens, the
/// first stretching past the others in a full swipe, and scale in on release. A
/// destructive first action stretched past the commit stands its content at its
/// edge toward the row, 16 points in (32 for an icon alone), and hides a title
/// beneath its icon, until the swipe comes back under the commit or the row is
/// back inside its strip.
///
/// Accessibility offers the actions as custom actions of the row, as UIKit
/// does, which is also how iOS's Full Keyboard Access reaches them (its
/// actions command, Tab-Z). A closed row's actions are no Tab stops; an
/// open row's actions are, before the row, and Space and Enter press the
/// focused one. A focused action draws Flutter's Cupertino focus ring
/// inside its edge and a mouse over it washes it, by the rule of the glass
/// controls (an approximation, not measured).
///
/// Fidelity. Measured on the iOS 27.2 simulator: the geometry, colors and
/// growth (swipe actions passport, "Geometry", "Look" and "The drag"). Fitted
/// to the iOS 27.2 simulator's frames: the springs (swipe actions passport,
/// "Springs and the presentation layer"). NEAR: UIKit's strip trails the row by
/// a few points under a finger; the buttons' fade follows their scale; a
/// row a full swipe sends home springs there where UIKit's jumps and its strip
/// collapses over 0.8 s; the separator moves with the row, where a table keeps
/// it in place; a stretched action's content moves to its edge in the commit's
/// frame, where UIKit's moves inside the commit's animation, on a curve not
/// read; in rows 63.67 and 69.67 tall (AX1, AX2) iOS draws the button over a
/// title beneath 0.67 shorter than its room leaves (30.67 and 36.67 where this
/// draws 31.33 and 37.33), as if from the strip's whole points; how an action
/// with an icon over its title grows while the strip opens is not measured (its
/// button grows first, the title is cut by the room).
///
/// NEAR, ours: the footnote title's sizes and the icon over its title in a tall
/// strip; in UIKit both follow the font, and its code names no size for them.
///
/// See also:
///
///  * [RawGlassSwipeActions], the core it is built on.
///  * [GlassSwipeAction], one of its actions.
///  * [GlassSwipeActionsStyle], its look.
///  * `GlassListRow`, a row it usually wraps.
class const GlassSwipeActions({
  /// The trailing actions, the first at the trailing edge.
  required final List<GlassSwipeAction> trailing,

  /// The row.
  required final Widget child,

  /// The leading actions, the first at the leading edge.
  final List<GlassSwipeAction> leading = const [],

  /// Whether a full swipe performs the first trailing action: a
  /// [GlassSwipeAction.destructive] one sweeps the row off, for the app to
  /// remove, and any other sends it home.
  final bool trailingFullSwipe = true,

  /// Whether a full swipe performs the first leading action.
  final bool leadingFullSwipe = true,

  /// Opens and closes the row from code and hears which side is open, or
  /// null.
  final GlassSwipeActionsController? controller,

  /// Where the row publishes its states (dragged), or null.
  final WidgetStatesController? statesController,

  /// The row's look over the theme's; null leaves it to the theme, then the
  /// defaults.
  final GlassSwipeActionsStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Creates a row that shows [trailing] and [leading] when swiped.
  this;

  /// The text size setting an action's title stops growing at: UIKit
  /// draws it in the footnote style up to XXL, 17 points (13 at the
  /// default size).
  static const double _maxTitleScale = 21 / 17;

  /// The tallest an action stands where its side has an action with a title
  /// alone, and where it has none (as iOS 27.2 sizes them).
  static const double _maxTitledHeight = 80;
  static const double _maxIconHeight = 50;

  /// A corner radius past half any action's height: a capsule.
  static const double _capsule = 1000;

  /// The room on each side of a title, an icon's width inside its 60 point
  /// capsule alone and its glyph's size there, and its room and gap before
  /// a title.
  static const double _titlePadding = 12;
  static const double _iconWidth = 36;
  static const double _iconGlyph = 20;
  static const double _iconRoom = 20;
  static const double _iconGap = 4;

  static double _maxHeightOf(List<GlassSwipeAction> side) =>
      side.any((action) => action.icon == null)
      ? _maxTitledHeight
      : _maxIconHeight;

  static GlassSwipeActionsStyle _defaultsOf(BuildContext context) =>
      GlassSwipeActionsStyle(
        swipedColor: GlassColors.systemGray5,
        revealColor: GlassColors.systemGroupedBackground,
        backgroundColor: GlassColors.systemGray3,
        destructiveBackgroundColor: GlassColors.systemRed,
        foregroundColor: const Color(0xFFFFFFFF),
        textStyle: GlassTheme.textStyleOf(context, GlassTextRole.footnote),
      );

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(context, style, _defaultsOf(context));
    return RawGlassSwipeActions(
      trailing: trailing,
      leading: leading,
      trailingFullSwipe: trailingFullSwipe,
      leadingFullSwipe: leadingFullSwipe,
      controller: controller,
      statesController: statesController,
      swipedColor: GlassDynamicColor.resolve(look.swipedColor!, context),
      revealColor: GlassDynamicColor.resolve(look.revealColor!, context),
      actionBuilder:
          look.builder ??
          (context, details) =>
              GlassSwipeActionButton(details: details, style: style),
      child: child,
    );
  }
}

/// What an action shows: a title alone, an icon alone, or both.
enum _ActionKind() {
  title,
  icon,
  iconAndTitle,
}

_ActionKind _kindOf(GlassSwipeAction action) => action.icon == null
    ? _ActionKind.title
    : action.showsTitle
    ? _ActionKind.iconAndTitle
    : _ActionKind.icon;

/// An action of a [GlassSwipeActions] row in UIKit 27.2's look, the part a
/// [GlassSwipeActionsStyle.builder] may keep: its fill on a rounded rectangle
/// (beside a title alone) or a capsule, its label centered and cut by the
/// edge while it grows, or, a destructive action stretched by a full swipe,
/// at its edge toward the row; an action with an icon and a title also
/// stands its title beneath its icon where the room calls for it.
///
/// It sizes itself by the actions of its side
/// ([GlassSwipeActionDetails.actions]) and draws with [style] over the
/// theme's [GlassSwipeActionsStyle] over the defaults; [GlassSwipeActions]
/// describes the look. The row's zone for the action takes its input and
/// speaks for it.
///
/// See also:
///
///  * [GlassSwipeActions], the row that builds it.
///  * [RawGlassSwipeActions], whose builder may keep it.
class const GlassSwipeActionButton({
  /// The action and where it stands.
  required final GlassSwipeActionDetails details,

  /// The look it draws with over the theme's and the defaults; the row
  /// passes its own.
  final GlassSwipeActionsStyle? style,
  super.key,
}) extends StatelessWidget {
  /// Draws the action [details] describes.
  this;

  /// How far a stretched destructive action's content stands in from its
  /// edge toward the row: a title's, and an icon's alone.
  static const double _stretchedInset = 16;
  static const double _stretchedIconInset = 32;

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(
      context,
      style,
      GlassSwipeActions._defaultsOf(context),
    );
    final action = details.action;
    final maxHeight = GlassSwipeActions._maxHeightOf(details.actions);
    final fill = GlassDynamicColor.resolve(
      action.backgroundColor ??
          (action.destructive
              ? look.destructiveBackgroundColor!
              : look.backgroundColor!),
      context,
    );
    final foreground = GlassDynamicColor.resolve(
      action.foregroundColor ??
          (action.backgroundColor == null
              ? look.foregroundColor!
              : GlassTheme.contentColorOf(context)(fill)),
      context,
    );
    final icon = action.icon;
    final kind = _kindOf(action);
    final scale = GlassTextScale.of(
      context,
      max: GlassSwipeActions._maxTitleScale,
      role: GlassTextRole.footnote,
    );
    final title = look.textStyle!;
    Widget text(Color color) => scale.apply(
      Text(
        action.title,
        maxLines: 1,
        softWrap: false,
        style: scale.resolve(title.copyWith(color: color)),
      ),
    );
    Widget glyph(double width, double size) => SizedBox(
      width: width,
      child: Center(
        child: IconTheme.merge(
          data: IconThemeData(color: foreground, size: size),
          child: icon!,
        ),
      ),
    );
    final squared = maxHeight == GlassSwipeActions._maxTitledHeight;
    Widget pill({required double inset, required Widget label}) => _pill(
      look,
      fill: fill,
      squared: squared,
      inset: inset,
      label: label,
    );
    final alone = icon == null
        ? null
        : pill(
            inset:
                _stretchedIconInset -
                (GlassSwipeActions._iconWidth - GlassSwipeActions._iconGlyph) /
                    2,
            label: glyph(
              GlassSwipeActions._iconWidth,
              GlassSwipeActions._iconGlyph,
            ),
          );
    return _ActionLayout(
      kind: kind,
      maxHeight: maxHeight,
      stacks: details.actions.every(
        (action) => _kindOf(action) == _ActionKind.iconAndTitle,
      ),
      compact: details.compact,
      stretched: action.destructive ? details.fullSwiped : null,
      children: [
        if (kind != _ActionKind.icon)
          pill(
            inset: _stretchedInset,
            label: icon == null
                ? text(foreground)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      glyph(GlassSwipeActions._iconRoom, 17),
                      const SizedBox(width: GlassSwipeActions._iconGap),
                      text(foreground),
                    ],
                  ),
          ),
        ?alone,
        if (kind == _ActionKind.iconAndTitle)
          text(GlassTheme.colorsOf(context).secondaryLabel),
      ],
    );
  }

  Widget _pill(
    GlassSwipeActionsStyle look, {
    required Color fill,
    required bool squared,
    required double inset,
    required Widget label,
  }) {
    final radius = BorderRadius.all(
      Radius.circular(squared ? 16 : GlassSwipeActions._capsule),
    );
    final leading = details.side == GlassSwipeSide.leading;
    final placed = MotionDriven(
      template: () {
        final towardRow =
            details.action.destructive && details.fullSwiped.value;
        return OverflowBox(
          alignment: towardRow
              ? leading
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart
              : Alignment.center,
          minWidth: 0,
          maxWidth: double.infinity,
          child: Padding(
            padding: !towardRow
                ? const EdgeInsets.symmetric(
                    horizontal: GlassSwipeActions._titlePadding,
                  )
                : leading
                ? EdgeInsetsDirectional.only(end: inset)
                : EdgeInsetsDirectional.only(start: inset),
          ),
        );
      },
      child: label,
    );
    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: fill,
        child: GlassHighlightPaint(
          states: details.states,
          focusColor: look.focusColor,
          hoverColor: look.hoverColor,
          shape: LiquidRoundedRectangle(radius: radius.topLeft.x),
          inside: true,
          wash: true,
          child: Center(child: placed),
        ),
      ),
    );
  }
}

/// Stands an action's button in its room as iOS 27.2 does: the button
/// beside its title, as tall as the room up to [maxHeight] and centered on
/// it; an icon alone 60 wide, or 50 once the button is capped at 50; the
/// title dropped where the side is [compact] or the title is taller than
/// the button (or 50); and, where the side [stacks], the strip is 60 tall
/// or more and the room leaves the button 30 under the title and its gap,
/// the icon alone in a capsule as tall as that up to 50 (60 wide, a 50
/// circle at 50) with the title 4 below, the two centered on the room; a
/// room wider than that leaves the button its width unless the action is
/// [stretched].
///
/// Its children: the button beside its title (none for an icon alone), the
/// button with the icon alone (none for a title alone), and the title
/// beneath (only with both).
class const _ActionLayout({
  required final _ActionKind kind,
  required final double maxHeight,
  required final bool stacks,
  required final ValueListenable<bool> compact,

  /// Whether a full swipe stretches the action with its content at its
  /// edge toward the row, a destructive one's: an icon over its title then
  /// takes the room and the title hides.
  required final ValueListenable<bool>? stretched,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  MultiChildRenderObjectElement createElement() => _ActionLayoutElement(this);

  @override
  _RenderActionLayout createRenderObject(BuildContext context) =>
      _RenderActionLayout(
        kind: kind,
        maxHeight: maxHeight,
        stacks: stacks,
        compact: compact,
        stretched: stretched,
      )..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderActionLayout renderObject,
  ) {
    renderObject
      ..kind = kind
      ..maxHeight = maxHeight
      ..stacks = stacks
      ..compact = compact
      ..stretched = stretched
      ..following = followsMotion(context);
  }
}

// What the layout does not stand is offstage to finders, as an
// IndexedStack's hidden children are.
class _ActionLayoutElement(_ActionLayout super.widget)
    extends MultiChildRenderObjectElement {
  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    final layout = renderObject as _RenderActionLayout;
    var index = 0;
    for (final child in children) {
      if (layout.shows(index)) visitor(child);
      index++;
    }
  }
}

class _ActionLayoutParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderActionLayout({
  required var _ActionKind _kind,
  required var double _maxHeight,
  required var bool _stacks,
  required var ValueListenable<bool> _compact,
  required var ValueListenable<bool>? _stretched,
}) extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ActionLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ActionLayoutParentData>,
        RenderMotionFollowMixin {
  this {
    _hear();
  }

  /// The least strip, and the least button under a title and its gap, that
  /// stand a title beneath its icon; the gap; the widths of an icon alone
  /// and of one capped at [_circle], the button height that caps it.
  static const double _stackedStrip = 60;
  static const double _stackedButton = 30;
  static const double _stackedGap = 4;
  static const double _iconAlone = 60;
  static const double _circle = 50;

  /// How much shorter the strip's room is than the strip.
  static const double _roomInset = 8;

  _ActionKind get kind => _kind;
  set kind(_ActionKind value) {
    if (value == _kind) return;
    _kind = value;
    markNeedsLayout();
  }

  double get maxHeight => _maxHeight;
  set maxHeight(double value) {
    if (value == _maxHeight) return;
    _maxHeight = value;
    markNeedsLayout();
  }

  bool get stacks => _stacks;
  set stacks(bool value) {
    if (value == _stacks) return;
    _stacks = value;
    markNeedsLayout();
  }

  // Heard as a plain listener, muted ticker or not: the row writes it as it
  // lays out, before it lays this out.
  ValueListenable<bool> get compact => _compact;
  set compact(ValueListenable<bool> value) {
    if (identical(value, _compact)) return;
    if (attached) {
      _compact.removeListener(markNeedsLayout);
      value.addListener(markNeedsLayout);
    }
    _compact = value;
    markNeedsLayout();
  }

  ValueListenable<bool>? get stretched => _stretched;
  set stretched(ValueListenable<bool>? value) {
    if (identical(value, _stretched)) return;
    _stretched = value;
    _hear();
    markNeedsLayout();
  }

  void _hear() => motionFollow.hear([
    if (_stretched case final stretched?) (stretched, markNeedsLayout),
  ]);

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _compact.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _compact.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ActionLayoutParentData) {
      child.parentData = _ActionLayoutParentData();
    }
  }

  RenderBox? get _beside => _kind == _ActionKind.icon ? null : firstChild;

  RenderBox? get _alone => switch (_kind) {
    _ActionKind.title => null,
    _ActionKind.icon => firstChild,
    _ActionKind.iconAndTitle => childAfter(firstChild!),
  };

  RenderBox? get _title => _kind == _ActionKind.iconAndTitle ? lastChild : null;

  // The button and, where it stands beneath, the title at the last layout.
  RenderBox? _button;
  bool _stacked = false;

  /// Whether child [index] stands.
  bool shows(int index) {
    final button = _button;
    if (button == null) return false;
    var child = firstChild;
    for (var i = 0; i < index && child != null; i++) {
      child = childAfter(child);
    }
    return identical(child, button) || (_stacked && identical(child, _title));
  }

  double get _titleHeight =>
      _title?.getMaxIntrinsicHeight(double.infinity) ?? 0;
  double get _titleWidth => _title?.getMaxIntrinsicWidth(double.infinity) ?? 0;

  // The button's height beside its title in a room [room] tall.
  double _besideHeight(double room) => math.min(room, _maxHeight);

  // The width of an icon alone beside a button [height] tall.
  double _aloneWidth(double height) =>
      _maxHeight == _circle && height >= _circle ? _circle : _iconAlone;

  // The height of the button over a title beneath, or null where the title
  // does not stand beneath in a room [room] tall.
  double? _stackedHeight(double room) {
    if (!_stacks || _kind != _ActionKind.iconAndTitle) return null;
    final left = room - _titleHeight - _stackedGap;
    if (room + _roomInset < _stackedStrip || left < _stackedButton) return null;
    return math.min(_circle, left);
  }

  double _stackedWidth(double height) =>
      height >= _circle ? _circle : _iconAlone;

  @override
  double computeMaxIntrinsicWidth(double height) {
    if (_stackedHeight(height) case final stacked?) {
      return math.max(_titleWidth, _stackedWidth(stacked));
    }
    return switch (_kind) {
      _ActionKind.icon => _aloneWidth(_besideHeight(height)),
      _ => _beside!.getMaxIntrinsicWidth(height),
    };
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    if (_stackedHeight(height) != null || _kind != _ActionKind.iconAndTitle) {
      return computeMaxIntrinsicWidth(height);
    }
    return _aloneWidth(_besideHeight(height));
  }

  @override
  double computeMinIntrinsicHeight(double width) => 0;

  @override
  double computeMaxIntrinsicHeight(double width) => 0;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      constraints.smallest;

  @override
  void performLayout() {
    size = constraints.smallest;
    final room = size.height;
    final title = _title;
    title?.layout(const BoxConstraints(), parentUsesSize: true);
    final stacked = _stackedHeight(room);
    _stacked = stacked != null;
    final RenderBox button;
    final double width;
    final double height;
    if (stacked != null) {
      final whole = _stackedWidth(stacked);
      final column = stacked + _stackedGap + title!.size.height;
      final top = (room - column) / 2;
      button = _alone!;
      height = stacked;
      width = _stretched?.value ?? false
          ? size.width
          : math.min(size.width, whole);
      _at(
        title,
        Offset(
          (size.width - title.size.width) / 2,
          top + stacked + _stackedGap,
        ),
      );
      button.layout(BoxConstraints.tightFor(width: width, height: height));
      _at(button, Offset((size.width - width) / 2, top));
    } else {
      height = _besideHeight(room);
      width = size.width;
      final dropsTitle =
          _kind == _ActionKind.icon ||
          (_kind == _ActionKind.iconAndTitle &&
              (_compact.value || _titleHeight > math.min(height, _circle)));
      button = dropsTitle ? _alone! : _beside!;
      button.layout(BoxConstraints.tightFor(width: width, height: height));
      _at(button, Offset(0, (room - height) / 2));
    }
    _button = button;
  }

  void _at(RenderBox child, Offset offset) =>
      (child.parentData! as _ActionLayoutParentData).offset = offset;

  Offset _of(RenderBox child) =>
      (child.parentData! as _ActionLayoutParentData).offset;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final button = _button;
    if (button == null) return false;
    return result.addWithPaintOffset(
      offset: _of(button),
      position: position,
      hitTest: (result, local) => button.hitTest(result, position: local),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final button = _button;
    if (button == null) return;
    context.paintChild(button, offset + _of(button));
    final title = _title;
    if (!_stacked || title == null || (_stretched?.value ?? false)) return;
    if (title.size.width <= size.width) {
      context.paintChild(title, offset + _of(title));
      return;
    }
    context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (context, offset) => context.paintChild(title, offset + _of(title)),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final at = _of(child);
    transform.translateByDouble(at.dx, at.dy, 0, 1);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_button case final button?) visitor(button);
  }
}
