import 'package:apple_liquid_glass_example/backdrop.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

/// Decodes the example app's photos, which a test does not wait for.
Future<void> loadGalleryPhotos(WidgetTester tester) async {
  final context = tester.element(find.byType(CustomScrollView).first);
  await tester.runAsync(
    () => Future.wait<void>([
      for (final photo in Wallpaper.values) precacheImage(photo.image, context),
    ]),
  );
}
