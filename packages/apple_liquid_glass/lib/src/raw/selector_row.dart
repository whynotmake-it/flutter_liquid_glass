part of 'selector.dart';

/// The items of a selector in their slots, each as two children, its
/// regular look and a copy of its selected look, which shows inside the
/// lens and over it, then the items fading out, and the lens last when the
/// look gives one; laying them out publishes the slots to the selector's
/// motion in the resolve phase.
class const _SelectorRow({
  required final SelectorMotion motion,
  required final _SelectorFrames frames,
  required final SelectorLayout layout,
  required final List<Object> keys,
  required final List<Object> ghosts,
  required final GlassSelectorCollapse? collapse,

  /// Whether an item is selected, so the lens shows.
  required final bool hasSelection,

  /// Whether the last child is the lens.
  required final bool hasLensChild,

  /// How the lens's renderer shows the selected copies, or null as they
  /// are.
  required final ValueListenable<GlassLensContent?> lensContent,
  required super.children,
}) extends MultiChildRenderObjectWidget {
  @override
  MultiChildRenderObjectElement createElement() => _SelectorRowElement(this);

  @override
  _RenderSelectorRow createRenderObject(BuildContext context) =>
      _RenderSelectorRow(
        motion: motion,
        frames: frames,
        selectorLayout: layout,
        keys: keys,
        ghosts: ghosts,
        collapse: collapse,
        hasSelection: hasSelection,
        hasLensChild: hasLensChild,
        lensContent: lensContent,
        direction: Directionality.maybeOf(context) ?? TextDirection.ltr,
      )..following = followsMotion(context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSelectorRow renderObject,
  ) {
    renderObject.motion = motion;
    renderObject.frames = frames;
    renderObject.selectorLayout = layout;
    renderObject.keys = keys;
    renderObject.ghosts = ghosts;
    renderObject.collapse = collapse;
    renderObject.hasSelection = hasSelection;
    renderObject.hasLensChild = hasLensChild;
    renderObject.lensContent = lensContent;
    renderObject.direction =
        Directionality.maybeOf(context) ?? TextDirection.ltr;
    renderObject.following = followsMotion(context);
  }
}

// The selected copies are drawn only inside the lens; like an
// IndexedStack's hidden children, they are offstage to finders.
class _SelectorRowElement(_SelectorRow super.widget)
    extends MultiChildRenderObjectElement {
  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    final items =
        children.length - ((widget as _SelectorRow).hasLensChild ? 1 : 0);
    var i = 0;
    for (final child in children) {
      if (i >= items || i.isEven) visitor(child);
      i++;
    }
  }
}
