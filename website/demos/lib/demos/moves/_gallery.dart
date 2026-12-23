import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What the example app puts above its pages: its settings, and its photos
/// under the names it asks for them by.
class const GalleryStage({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<GalleryStage> createState() => _GalleryStageState();
}

class _GalleryStageState() extends State<GalleryStage> {
  final _settings = ValueNotifier(const GallerySettings());

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DefaultAssetBundle(
    bundle: _photos,
    child: GallerySettingsScope(notifier: _settings, child: widget.child),
  );
}

/// A page of the example app's sections, in a list as it stands them.
class const GallerySections({
  required final String title,
  required final List<Widget> slivers,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GalleryStage(
    child: GlassPageScaffold(
      backgroundColor: GlassColors.systemGroupedBackground,
      navigationBar: GlassNavigationBar(title: Text(title)),
      child: GlassContentScroll(
        child: CustomScrollView(
          slivers: [
            SliverSafeArea(sliver: SliverMainAxisGroup(slivers: slivers)),
          ],
        ),
      ),
    ),
  );
}

final _photos = _GalleryPhotos();

class _GalleryPhotos() extends AssetBundle {
  static String _named(String key) => key.startsWith('assets/backdrops/')
      ? 'packages/apple_liquid_glass_example/$key'
      : key;

  @override
  Future<ByteData> load(String key) => rootBundle.load(_named(key));

  @override
  Future<ImmutableBuffer> loadBuffer(String key) =>
      rootBundle.loadBuffer(_named(key));

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) => rootBundle.loadStructuredData(_named(key), parser);

  @override
  Future<T> loadStructuredBinaryData<T>(
    String key,
    FutureOr<T> Function(ByteData data) parser,
  ) => rootBundle.loadStructuredBinaryData(_named(key), parser);
}
