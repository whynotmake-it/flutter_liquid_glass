import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Builds one title of a section index from [details]; it runs when the
/// titles or the builder change, or when what it reads changes, never while
/// a finger slides along the index.
typedef GlassSectionIndexTitleBuilder = Widget Function(
  BuildContext context,
  GlassSectionIndexTitleDetails details,
);

/// Builds what a section index shows under its titles from [details]; it
/// runs again when a touch or a key picks another title.
typedef GlassSectionIndexBuilder = Widget Function(
  BuildContext context,
  GlassSectionIndexDetails details,
);

/// What a [GlassSectionIndexTitleBuilder] builds a title from.
///
/// See also:
///
///  * [RawGlassSectionIndex], which lays the titles out.
@immutable
final class const GlassSectionIndexTitleDetails({
  /// The title's text.
  required final String title,

  /// The title's place in the index, from the top.
  required final int index,
}) {
  /// Describes a title.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassSectionIndexTitleDetails &&
      other.title == title &&
      other.index == index;

  @override
  int get hashCode => Object.hash(title, index);

  @override
  String toString() => 'GlassSectionIndexTitleDetails($title, $index)';
}

/// What a [GlassSectionIndexBuilder] builds the ground of an index from.
///
/// See also:
///
///  * [RawGlassSectionIndex], which describes its look with these.
@immutable
final class const GlassSectionIndexDetails({
  /// The states the index is in: pressed while a finger is on it, as
  /// UIKit's index tracks.
  required final Set<WidgetState> states,
}) {
  /// Describes the index.
  this;
}

/// The geometry of a section index.
///
/// See also:
///
///  * [RawGlassSectionIndex], which lays out at it.
@immutable
final class const GlassSectionIndexMetrics({
  /// The strip's width.
  required final double width,

  /// The distance between two titles' centers.
  required final double titlePitch,

  /// The distance between two titles' touch bands.
  required final double touchPitch,
}) {
  /// Describes a section index's geometry.
  this;

  /// The index of a plain table, and of a collection view list: 15 points
  /// wide, its titles 13.79 apart, picked 13.56 apart.
  ///
  /// Measured on the iOS 27.2 simulator: the width and the titles' pitch.
  /// Fitted to the iOS 27.2 simulator's touches: the touch pitch (list API
  /// passport, "Index glyphs and scrubbing").
  static const plain = GlassSectionIndexMetrics(
    width: 15,
    titlePitch: 13.79,
    touchPitch: 13.56,
  );

  /// The index of an inset grouped table, 18.33 points wide, beside its
  /// cards; the titles as in [plain].
  ///
  /// Measured on the iOS 27.2 simulator (diffable API passport, the table's
  /// section index).
  static const insetGrouped = GlassSectionIndexMetrics(
    width: 18.33,
    titlePitch: 13.79,
    touchPitch: 13.56,
  );

  @override
  bool operator ==(Object other) =>
      other is GlassSectionIndexMetrics &&
      other.width == width &&
      other.titlePitch == titlePitch &&
      other.touchPitch == touchPitch;

  @override
  int get hashCode => Object.hash(width, titlePitch, touchPitch);

  @override
  String toString() =>
      'GlassSectionIndexMetrics($width, $titlePitch, $touchPitch)';
}

/// A strip of section titles along the trailing edge of [child] that a
/// finger taps or slides along to jump between sections, with no look of
/// its own: [titleBuilder] and [backgroundBuilder] decide how it looks.
///
/// UIKit: `UITableView`'s index (`sectionIndexTitles(for:)`). SwiftUI:
/// `sectionIndexLabel(_:)`. Flutter: none.
///
/// The strip stands at the trailing edge of the safe area, [metrics]' width
/// wide, from its top to its bottom, the titles
/// [GlassSectionIndexMetrics.titlePitch] apart around its middle; titles past
/// its ends are cut off. It lays its titles out when they, what they read or
/// its height change, never while a finger slides along it. [child] sees the
/// trailing padding of its `MediaQuery` grown by [inset], so the list
/// sections it lays out end beside the strip.
///
/// A touch picks the title under it at once and a slide picks every title it
/// passes, [GlassSectionIndexMetrics.touchPitch] apart, each with the
/// selection haptic. Above the first title the finger keeps the first, below
/// the last the last; past the strip's ends it picks nothing until it comes
/// back, and lifting picks nothing more. The keys that change a value and a
/// screen reader's increase and decrease step from title to title.
///
/// Each pick calls [onSelected] and jumps to the section [sectionForTitle]
/// names, at once, putting its top at the strip's top, as UIKit puts the
/// section's header at the top of the safe area: the sections are the
/// [GlassSectionIndexTarget]s below the index, numbered from the top in the
/// order they scroll in, and a section past those built so far still lands
/// exactly, in the frame of the jump. A section too near the end to reach the
/// strip's top leaves the list at its end, as UIKit's does: the scroll
/// physics the index puts over [child] keep the landing inside the content.
/// With no such section a pick only calls [onSelected].
///
/// See also:
///
///  * `GlassSectionIndex`, the iOS index built on it.
///  * [GlassSectionIndexTarget], a section it jumps to.
///  * [GlassSectionIndexMetrics], its geometry.
class const RawGlassSectionIndex({
  /// The titles, one per section, in the list's order.
  required final List<String> titles,

  /// The list.
  required final Widget child,

  /// Called with the index of the title a touch picks, or null.
  final ValueChanged<int>? onSelected,

  /// The section a title jumps to, by the title's index; null jumps to the
  /// section of the same index, as UIKit's default does.
  ///
  /// A section the list does not have jumps nowhere.
  final int Function(int index)? sectionForTitle,

  /// Builds a title, or null for its text in the ambient text style at its
  /// own size whatever the text size setting.
  final GlassSectionIndexTitleBuilder? titleBuilder,

  /// Builds what the strip shows under its titles, or null for nothing.
  final GlassSectionIndexBuilder? backgroundBuilder,

  /// The strip's geometry.
  final GlassSectionIndexMetrics metrics = GlassSectionIndexMetrics.plain,

  /// How far the strip pushes in the trailing padding [child] sees, or null
  /// for its width.
  final double? inset,

  /// Where the index publishes its states, or null for its own.
  ///
  /// The index is its only writer: what else writes to it is written over.
  final WidgetStatesController? statesController,

  /// The index's focus node, or null for its own.
  final FocusNode? focusNode,

  /// What a screen reader calls the index, or null for
  /// [GlassLocalizations.sectionIndexLabel].
  final String? semanticLabel,
  super.key,
}) extends StatefulWidget {
  /// Shows [titles] beside [child].
  this;

  @override
  State<RawGlassSectionIndex> createState() => _RawGlassSectionIndexState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<String>('titles', titles))
      ..add(ObjectFlagProperty<ValueChanged<int>>.has('onSelected', onSelected))
      ..add(
        ObjectFlagProperty<int Function(int index)>.has(
          'sectionForTitle',
          sectionForTitle,
        ),
      )
      ..add(
        ObjectFlagProperty<GlassSectionIndexTitleBuilder>.has(
          'titleBuilder',
          titleBuilder,
        ),
      )
      ..add(
        ObjectFlagProperty<GlassSectionIndexBuilder>.has(
          'backgroundBuilder',
          backgroundBuilder,
        ),
      )
      ..add(
        DiagnosticsProperty<GlassSectionIndexMetrics>(
          'metrics',
          metrics,
          defaultValue: GlassSectionIndexMetrics.plain,
        ),
      )
      ..add(DoubleProperty('inset', inset, defaultValue: null))
      ..add(
        DiagnosticsProperty<WidgetStatesController>(
          'statesController',
          statesController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _RawGlassSectionIndexState()
    extends State<RawGlassSectionIndex>
    with ControlStates<RawGlassSectionIndex> {
  late final _input = _IndexInput(this);
  late final List<Interaction> _interactions = [_input];
  late final ValueNotifier<AdjustRange> _range = ValueNotifier(_rangeOf(null));
  final _sections = _Sections();
  final _strip = GlobalKey();
  int? _current;
  ScrollBehavior? _ambient;
  ScrollBehavior? _behavior;
  Widget? _titles;
  Object? _titlesKey;
  List<String> _titlesShown = const [];

  @override
  WidgetStatesController? get statesController => widget.statesController;

  // With no title picked, a step picks the first title or the last.
  AdjustRange _rangeOf(int? current) {
    final count = widget.titles.length;
    return AdjustRange(
      canIncrease: (current ?? -1) + 1 < count,
      canDecrease: (current ?? count) > 0,
    );
  }

  @override
  void didUpdateWidget(RawGlassSectionIndex oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = _current;
    if (current != null && current >= widget.titles.length) _current = null;
    _range.value = _rangeOf(_current);
  }

  @override
  void dispose() {
    _range.dispose();
    super.dispose();
  }

  void _select(int index) {
    widget.onSelected?.call(index);
    _jump(index);
    setState(() => _current = index);
    _range.value = _rangeOf(index);
  }

  void _jump(int title) {
    final section = widget.sectionForTitle?.call(title) ?? title;
    final target = _sections.at(section);
    final strip = _strip.currentContext?.findRenderObject();
    if (target == null || strip is! RenderBox || !strip.hasSize) return;
    target.jumpBelow(strip);
  }

  void _command(ValueCommand command) {
    final count = widget.titles.length;
    if (count == 0) return;
    final from = _current;
    final large = math.max(2, count ~/ 4);
    final to = switch (command) {
      ValueCommand.increase => (from ?? -1) + 1,
      ValueCommand.decrease => (from ?? count) - 1,
      ValueCommand.increaseLarge => (from ?? -1) + large,
      ValueCommand.decreaseLarge => (from ?? count) - large,
      ValueCommand.toMinimum => 0,
      ValueCommand.toMaximum => count - 1,
    }.clamp(0, count - 1);
    if (to != from) _select(to);
  }

  // The title a touch [y] down a strip [height] tall picks, or null past
  // its ends.
  int? _titleAt(double y, double height) {
    final count = widget.titles.length;
    if (count == 0 || y < 0 || y > height) return null;
    final pitch = widget.metrics.touchPitch;
    final first = height / 2 - count * pitch / 2;
    final index = ((y - first) / pitch).floor();
    return index.clamp(0, count - 1);
  }

  SemanticsProperties _semanticsOf(BuildContext context) {
    final titles = widget.titles;
    final current = _current;
    // Flutter reads a step's value only beside a value of the node's own.
    String? at(int step) => switch (current) {
      final current?
          when current + step >= 0 && current + step < titles.length =>
        titles[current + step],
      _ => null,
    };
    return SemanticsProperties(
      label:
          widget.semanticLabel ??
          GlassLocalizations.of(context).sectionIndexLabel,
      value: current == null ? '' : titles[current],
      increasedValue: at(1),
      decreasedValue: at(-1),
    );
  }

  static MotionHaptic? _feedback(InteractionEvent event) =>
      event is ScrubChangeEvent ? MotionHaptic.selection : null;

  // The titles as one widget, the same while the titles, their builder and
  // pitch are, so a pick that rebuilds the index builds no title.
  Widget _titlesFor() {
    final titles = widget.titles;
    final builder = widget.titleBuilder ?? _plainTitle;
    final pitch = widget.metrics.titlePitch;
    final key = (builder, pitch);
    final built = _titles;
    if (built != null &&
        key == _titlesKey &&
        listEquals(titles, _titlesShown)) {
      return built;
    }
    _titlesKey = key;
    _titlesShown = [...titles];
    return _titles = _TitleStrip(
      key: _strip,
      pitch: pitch,
      children: [
        for (final (index, title) in titles.indexed)
          _Title(
            builder: builder,
            details: GlassSectionIndexTitleDetails(title: title, index: index),
          ),
      ],
    );
  }

  // One behavior per ambient one: a new physics would make every scroll
  // view below make a new position.
  ScrollBehavior _behaviorFor(BuildContext context) {
    final ambient = ScrollConfiguration.of(context);
    final kept = _behavior;
    if (kept != null && identical(ambient, _ambient)) return kept;
    _ambient = ambient;
    return _behavior = ambient.copyWith(
      physics: _LandingPhysics(
        _sections,
        parent: ambient.getScrollPhysics(context),
      ),
    );
  }

  static Widget _plainTitle(
    BuildContext context,
    GlassSectionIndexTitleDetails details,
  ) => Text(
    details.title,
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.visible,
    textScaler: GlassTextScale.fixed(context).scaler,
  );

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final end = switch (Directionality.of(context)) {
      TextDirection.rtl => padding.left,
      TextDirection.ltr => padding.right,
    };
    final background = widget.backgroundBuilder;
    return _SectionsScope(
      sections: _sections,
      child: Stack(
        children: [
          ScrollConfiguration(
            behavior: _behaviorFor(context),
            child: _EndInset(
              inset: widget.inset ?? widget.metrics.width,
              child: widget.child,
            ),
          ),
          PositionedDirectional(
            end: end,
            top: padding.top,
            bottom: padding.bottom,
            width: widget.metrics.width,
            child: InputRegion(
              interactions: _interactions,
              adjustRange: _range,
              adjustGrows: VerticalDirection.down,
              feedback: _feedback,
              semantics: _semanticsOf(context),
              statesController: widgetStates,
              focusNode: widget.focusNode,
              child: ExcludeSemantics(
                child: background == null
                    ? _titlesFor()
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          withStates(
                            (context, states) => background(
                              context,
                              GlassSectionIndexDetails(states: states),
                            ),
                          ),
                          _titlesFor(),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [child] with its trailing padding grown by [inset].
class const _EndInset({
  required final double inset,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final grown = EdgeInsetsDirectional.only(
      end: inset,
    ).resolve(Directionality.of(context));
    return MediaQuery(
      data: media.copyWith(padding: media.padding + grown),
      child: child,
    );
  }
}

class const _Title({
  required final GlassSectionIndexTitleBuilder builder,
  required final GlassSectionIndexTitleDetails details,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => builder(context, details);
}

/// The titles of an index, [pitch] apart around the strip's middle, each
/// centered in its band.
class const _TitleStrip({
  required final double pitch,
  required super.children,
  super.key,
}) extends MultiChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTitleStrip(pitch: pitch);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderTitleStrip).pitch = pitch;
}

final class _TitleParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderTitleStrip({required var double _pitch})
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TitleParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TitleParentData> {
  final _clip = LayerHandle<ClipRectLayer>();

  double get pitch => _pitch;
  set pitch(double value) {
    if (value == _pitch) return;
    _pitch = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TitleParentData) {
      child.parentData = _TitleParentData();
    }
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    final band = BoxConstraints.loose(Size(size.width, _pitch));
    final first = size.height / 2 - childCount * _pitch / 2;
    var child = firstChild;
    var index = 0;
    while (child != null) {
      child.layout(band, parentUsesSize: true);
      final data = child.parentData! as _TitleParentData;
      data.offset = Offset(
        (size.width - child.size.width) / 2,
        first + index * _pitch + (_pitch - child.size.height) / 2,
      );
      child = data.nextSibling;
      index += 1;
    }
  }

  bool get _overflows => childCount * _pitch > size.height;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_overflows) {
      _clip.layer = null;
      defaultPaint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(-size.width, 0, size.width * 2, size.height),
      defaultPaint,
      oldLayer: _clip.layer,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      false;

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}

/// A sliver a section index above it jumps to: one of its sections.
///
/// UIKit: a section of a `UITableView` with an index. SwiftUI: a `Section`
/// with a `sectionIndexLabel(_:)`. Flutter: none.
///
/// It lays [sliver] out unchanged and tells the nearest
/// [RawGlassSectionIndex] where it starts at each layout; the index numbers
/// its sections in the order they scroll in. A jump puts the point [offset]
/// below its start at the strip's top, and if the slivers before it measure
/// differently once laid out, a lazy list's rows not built before, it
/// corrects the scroll offset in its own layout, in the frame of the jump.
/// Outside an index it does nothing.
///
/// `GlassSliverListSection` is one; an app's own sections take it around
/// their slivers.
///
/// See also:
///
///  * [RawGlassSectionIndex], the index that jumps to it.
class const GlassSectionIndexTarget({
  /// The section.
  required final Widget sliver,

  /// How far below the start of [sliver] a jump lands at the strip's top,
  /// such as the space a plain section keeps above its header.
  final double offset = 0,
  super.key,
}) extends SingleChildRenderObjectWidget {
  /// Makes [sliver] a section the index above it jumps to.
  this : super(child: sliver);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSectionTarget(sections: _SectionsScope.maybeOf(context))
        ..offset = offset;

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSectionTarget)
        ..sections = _SectionsScope.maybeOf(context)
        ..offset = offset;
}

class _RenderSectionTarget({required var _Sections? _sections})
    extends RenderProxySliver {
  // At most this many corrections in a jump's frame, well under the
  // viewport's own limit on layout cycles.
  static const int _maxCorrections = 4;

  double offset = 0;

  /// Where the section started at its last layout, or null before one.
  double? start;

  double? _expected;
  double _past = 0;
  int _corrections = 0;

  _Sections? get sections => _sections;
  set sections(_Sections? value) {
    if (identical(value, _sections)) return;
    _sections?.remove(this);
    _sections = value;
    if (attached && start != null) value?.add(this);
  }

  /// Scrolls the viewport so that the section's [offset] stands at the top
  /// of [strip], and corrects the scroll offset in the next layout if the
  /// section starts elsewhere then.
  void jumpBelow(RenderBox strip) {
    final viewport = RenderAbstractViewport.maybeOf(this);
    final at = start;
    if (viewport is! RenderViewportBase || at == null || geometry == null) {
      return;
    }
    final position = viewport.offset;
    final top = viewport.globalToLocal(strip.localToGlobal(Offset.zero)).dy;
    var to = viewport.getOffsetToReveal(this, 0).offset + offset - top;
    var past = 0.0;
    if (position is ScrollMetrics) {
      final metrics = position as ScrollMetrics;
      if (metrics.hasContentDimensions) {
        to = math.max(to, metrics.minScrollExtent);
        // The end is an estimate until the jump's frame lays it out: the
        // jump goes as far as it allows, the rest with the correction.
        past = math.max(0, to - metrics.maxScrollExtent);
        to -= past;
      }
    }
    _expected = at;
    _past = past;
    _corrections = 0;
    _sections?.land();
    markNeedsLayout();
    position.jumpTo(to);
  }

  @override
  void performLayout() {
    final expected = _expected;
    final now = constraints.precedingScrollExtent;
    if (expected != null) {
      final correction = now - expected + _past;
      _past = 0;
      if (correction.abs() > precisionErrorTolerance &&
          _corrections < _maxCorrections) {
        _expected = now;
        _corrections += 1;
        geometry = SliverGeometry(scrollOffsetCorrection: correction);
        return;
      }
      _expected = null;
    }
    if (start == null) _sections?.add(this);
    start = now;
    super.performLayout();
  }

  @override
  void detach() {
    _sections?.remove(this);
    start = null;
    _expected = null;
    super.detach();
  }
}

/// The sections below an index, by where they started at their last
/// layout.
final class _Sections() {
  final Set<_RenderSectionTarget> _all = {};

  /// Whether a jump lands in this frame.
  bool landing = false;

  void land() {
    if (landing) return;
    landing = true;
    // After the frame: a flag reset, the jump landed in the frame's layout.
    SchedulerBinding.instance.addPostFrameCallback((_) => landing = false);
  }

  void add(_RenderSectionTarget section) => _all.add(section);

  void remove(_RenderSectionTarget section) => _all.remove(section);

  _RenderSectionTarget? at(int index) {
    if (index < 0 || index >= _all.length) return null;
    final order = [..._all]..sort((a, b) => a.start!.compareTo(b.start!));
    return order[index];
  }
}

/// Keeps a jump's landing inside the content, as UIKit clamps a jump at the
/// list's end: the end is known only once the jump's frame lays the content
/// out, where a lazy list's estimate gives way to its rows.
class const _LandingPhysics(final _Sections sections, {super.parent})
    extends ScrollPhysics {
  this;

  @override
  _LandingPhysics applyTo(ScrollPhysics? ancestor) =>
      _LandingPhysics(sections, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final pixels = super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
    if (!sections.landing || newPosition.axis != Axis.vertical) return pixels;
    return clampDouble(
      pixels,
      newPosition.minScrollExtent,
      newPosition.maxScrollExtent,
    );
  }
}

class const _SectionsScope({
  required final _Sections sections,
  required super.child,
}) extends InheritedWidget {
  static _Sections? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SectionsScope>()?.sections;

  @override
  bool updateShouldNotify(_SectionsScope oldWidget) =>
      !identical(sections, oldWidget.sections);
}

/// The strip's touch: a press picks at once and a slide picks on, held
/// against the list's scroll; each new title reaches the region as a
/// [ScrubChangeEvent], for its haptic.
final class _IndexInput(final _RawGlassSectionIndexState state)
    extends Interaction {
  this : super(role: InteractionRole.control);

  bool _touching = false;
  int? _picked;

  @override
  bool get pressed => _touching;

  @override
  bool get dragged => _touching;

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.adjustment};

  @override
  Set<Axis> get dragAxes => const {Axis.vertical};

  InteractionUpdate _pick(
    double time,
    double y,
    double height,
    InteractionUpdate update,
  ) {
    final index = state._titleAt(y, height);
    if (index == _picked) return update;
    _picked = index;
    if (index == null) return update;
    state._select(index);
    return InteractionUpdate(
      verdict: update.verdict,
      events: [ScrubChangeEvent(time: time)],
    );
  }

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case AdjustInput(:final command):
        state._command(command);
      case PointerDownInput() when accepts(input):
        _touching = true;
        _picked = null;
        return _pick(
          input.time,
          input.position.dy,
          input.regionSize.height,
          const InteractionUpdate(verdict: .claimed),
        );
      case PointerMoveInput(:final position, :final regionBox) when _touching:
        return _pick(
          input.time,
          position.dy - regionBox.top,
          regionBox.height,
          InteractionUpdate.none,
        );
      case PointerUpInput() when _touching:
        _touching = false;
        _picked = null;
        return const InteractionUpdate(verdict: .recognized);
      case PointerCancelInput():
        _touching = false;
        _picked = null;
        return const InteractionUpdate(fails: true);
      default:
    }
    return InteractionUpdate.none;
  }
}
