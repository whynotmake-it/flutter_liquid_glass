part of 'selector.dart';

/// The tab bar's semantics node, holding its tabs: without a tab that
/// shows (a bar given no room), it is no tab bar.
class const _TabBarNode({
  required final Listenable frames,
  required final bool Function() hasTabs,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderTabBarNode createRenderObject(BuildContext context) =>
      _RenderTabBarNode(frames, hasTabs);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTabBarNode renderObject,
  ) {
    renderObject.frames = frames;
    renderObject.hasTabs = hasTabs;
  }
}

class _RenderTabBarNode(var Listenable _frames, var bool Function() hasTabs)
    extends RenderProxyBox {
  Listenable get frames => _frames;
  set frames(Listenable value) {
    if (identical(value, _frames)) return;
    if (attached) _frames.removeListener(markNeedsSemanticsUpdate);
    _frames = value;
    if (attached) _frames.addListener(markNeedsSemanticsUpdate);
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _frames.addListener(markNeedsSemanticsUpdate);
  }

  @override
  void detach() {
    _frames.removeListener(markNeedsSemanticsUpdate);
    super.detach();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.isSemanticBoundary = true;
    config.explicitChildNodes = true;
    if (hasTabs()) config.role = SemanticsRole.tabBar;
  }
}

/// [selection] heard in the frame it moves: the items move in the resolve
/// phase, after the layout that places them, where only a render listener
/// hears them.
final class const _HeardInResolve(final MotionSelection<Object?> selection)
    implements Listenable {
  @override
  void addListener(VoidCallback listener) =>
      selection.addRenderListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      selection.removeRenderListener(listener);
}

/// The selector's box: its semantics node, which carries its label and the
/// message of a tooltip around it, and where it takes touches,
/// inside [frame]'s body (a tab bar's box may be wider than the bar, when
/// it spans or stands under a collapse, and what is beside the bar or the
/// circle stays free) and, for the 44 point target the region below grows,
/// past its own size.
class const _SelectorBox({
  required final ValueListenable<GlassFrame>? frame,
  required final String? label,
  required final String? tooltip,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderSelectorBox createRenderObject(BuildContext context) =>
      _RenderSelectorBox(
        frame: frame,
        label: label,
        tooltip: tooltip,
        direction: Directionality.maybeOf(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSelectorBox renderObject,
  ) {
    renderObject.frame = frame;
    renderObject.label = label;
    renderObject.tooltip = tooltip;
    renderObject.direction = Directionality.maybeOf(context);
  }
}

class _RenderSelectorBox({
  required var ValueListenable<GlassFrame>? frame,
  required var String? _label,
  required var String? _tooltip,
  required var TextDirection? _direction,
}) extends RenderProxyBox {
  String? get tooltip => _tooltip;
  set tooltip(String? value) {
    if (value == _tooltip) return;
    _tooltip = value;
    markNeedsSemanticsUpdate();
  }

  String? get label => _label;
  set label(String? value) {
    if (value == _label) return;
    _label = value;
    markNeedsSemanticsUpdate();
  }

  TextDirection? get direction => _direction;
  set direction(TextDirection? value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsSemanticsUpdate();
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final rect = frame?.value.rect;
    if (rect != null && !rect.contains(position)) return false;
    if (!hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.isSemanticBoundary = true;
    config.explicitChildNodes = true;
    if (_label case final label?) {
      config.label = label;
      config.textDirection = _direction;
    }
    if (_tooltip case final tooltip?) config.tooltip = tooltip;
  }
}
