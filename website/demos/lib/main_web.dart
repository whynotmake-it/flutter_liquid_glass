import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/src/web/views.dart';

/// The live demos of the site: one engine, and a view for each demo of a
/// page. web/embed.js starts it and adds the views.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheGlass();
  runWidget(const LiveDemos());
}
