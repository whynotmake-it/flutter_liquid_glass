import 'dart:js_interop';
import 'dart:ui' show FlutterView;
import 'dart:ui_web' as ui_web;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/registry.g.dart';
import 'package:glass_docs_demos/src/stage/demo.dart';
import 'package:glass_docs_demos/src/stage/host.dart';

/// What the page asks of a view: the initialData of `addView`, which
/// embed.js keeps up to date, and the argument of `glassDocs.set`.
extension type ViewOptions._(JSObject _) implements JSObject {
  external String? get id;
  external String? get theme;
  external String? get renderer;
  external String? get pageColor;
  external bool? get reduceTransparency;
  external bool? get highContrast;
  external bool? get reduceMotion;
  external bool? get showBorders;
  external double? get glassSlider;

  /// Called once the view has drawn its demo.
  external JSFunction? get onReady;
}

extension type _Element._(JSObject _) implements JSObject {
  external _Style get style;
  external _Element? get firstElementChild;
}

extension type _Style._(JSObject _) implements JSObject {
  external void setProperty(String name, String value, String priority);
}

@JS('glassDocs')
external set _glassDocs(_GlassDocs value);

extension type _GlassDocs._(JSObject _) implements JSObject {
  external factory _GlassDocs({JSFunction set});
}

/// Shows in every view of the page the demo its options name.
class const LiveDemos({super.key}) extends StatefulWidget {
  @override
  State<LiveDemos> createState() => _LiveDemosState();
}

class _LiveDemosState() extends State<LiveDemos> with WidgetsBindingObserver {
  final _options = <int, ViewOptions?>{};
  var _views = <FlutterView>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _glassDocs = _GlassDocs(set: _set.toJS);
    _views = _current();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final views = _current();
    if (listEquals(views, _views)) return;
    setState(() {
      _views = views;
      final ids = {for (final view in views) view.viewId};
      _options.removeWhere((id, _) => !ids.contains(id));
    });
  }

  List<FlutterView> _current() =>
      WidgetsBinding.instance.platformDispatcher.views.toList();

  void _set(int viewId, ViewOptions options) =>
      setState(() => _options[viewId] = options);

  ViewOptions? _optionsOf(int viewId) =>
      _options[viewId] ??= ui_web.views.getInitialData(viewId) as ViewOptions?;

  @override
  Widget build(BuildContext context) => ViewCollection(
    views: [
      for (final view in _views)
        View(
          key: ValueKey(view.viewId),
          view: view,
          child: _LiveDemo(view.viewId, _optionsOf(view.viewId)),
        ),
    ],
  );
}

class const _LiveDemo(final int viewId, final ViewOptions? options)
    extends StatefulWidget {
  @override
  State<_LiveDemo> createState() => _LiveDemoState();
}

class _LiveDemoState() extends State<_LiveDemo> {
  late final Demo? _demo = demos[widget.options?.id];

  /// Whether the demo may take the focus: not while it first builds, so that
  /// a page that loads keeps its own.
  var _isAwake = false;

  @override
  void initState() {
    super.initState();
    final demo = _demo;
    if (demo == null) {
      debugPrint('glassDocs: no demo named ${widget.options?.id}');
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.options?.onReady?.callAsFunction();
      if (!mounted) return;
      if (demo.frame == DemoFrame.stage && !_scrolls(context)) _letPageScroll();
      setState(() => _isAwake = true);
    });
  }

  /// Leaves a finger's vertical swipe over a demo that has nothing to scroll
  /// to the page; the engine takes every touch by default.
  void _letPageScroll() =>
      (ui_web.views.getHostElement(widget.viewId) as _Element?)
          ?.firstElementChild
          ?.style
          .setProperty('touch-action', 'pan-y', 'important');

  /// Whether something under [context] scrolls up and down.
  static bool _scrolls(BuildContext context) {
    var found = false;
    void visit(Element element) {
      if (element case StatefulElement(state: ScrollableState(:final position))
          when position.axis == Axis.vertical &&
              position.hasContentDimensions &&
              position.maxScrollExtent > position.minScrollExtent) {
        found = true;
      }
      if (!found) element.visitChildren(visit);
    }

    context.visitChildElements(visit);
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final demo = _demo;
    final options = widget.options;
    if (demo == null || options == null) return const SizedBox.shrink();
    return ExcludeFocus(
      excluding: !_isAwake,
      child: FocusScope(
        child: DemoHost(
          demo: demo,
          renderer: _rendererOf(options.renderer),
          pageColor: _colorOf(options.pageColor),
          traits: GlassTraitsOverrideData(
            brightness: switch (options.theme) {
              'dark' => Brightness.dark,
              'light' => Brightness.light,
              _ => null,
            },
            reduceTransparency: options.reduceTransparency,
            highContrast: options.highContrast,
            reduceMotion: options.reduceMotion,
            showBorders: options.showBorders,
            glassSliderPosition: options.glassSlider,
          ),
        ),
      ),
    );
  }
}

GlassRenderer _rendererOf(String? name) => switch (name) {
  'liquid' => const LiquidGlassRenderer(),
  'fake' => const FakeGlassRenderer(),
  'flat' => const FlatGlassRenderer(),
  _ => const AdaptiveGlassRenderer(),
};

/// The color `#rrggbb` names.
Color? _colorOf(String? hex) {
  final value = int.tryParse(hex?.replaceFirst('#', '') ?? '', radix: 16);
  return value == null ? null : Color(0xFF000000 | value);
}
