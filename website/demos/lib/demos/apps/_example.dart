import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What the example app puts above its screens: its settings, whose renderer
/// button works here too, and its photos under the names it asks for.
class const ExampleStage({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<ExampleStage> createState() => _ExampleStageState();
}

class _ExampleStageState() extends State<ExampleStage> {
  final _settings = ValueNotifier(const GallerySettings());

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DefaultAssetBundle(
    bundle: _photos,
    child: GallerySettingsScope(
      notifier: _settings,
      child: ValueListenableBuilder(
        valueListenable: _settings,
        builder: (context, settings, child) => GlassRendererScope(
          renderer: settings.renderer == GalleryRenderer.liquid
              ? GlassRendererScope.of(context)
              : settings.renderer.renderer,
          child: child!,
        ),
        child: widget.child,
      ),
    ),
  );
}

final _photos = _ExamplePhotos();

class _ExamplePhotos() extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(
    key.startsWith('assets/backdrops/')
        ? 'packages/apple_liquid_glass_example/$key'
        : key,
  );
}
