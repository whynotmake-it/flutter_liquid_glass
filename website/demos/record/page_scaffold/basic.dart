import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5.4,
  fade: 0.3,
  still: 0.1,
  steps: [
    Drag(
      0.5,
      1.4,
      find.byType(ListView),
      by: const Offset(0, -330),
      at: const Alignment(0.2, 0.55),
      curve: Curves.easeOut,
    ),
    Tap(2.9, find.byType(GlassPageScaffold), at: const Alignment(0, -0.985)),
    const Do(3, _tapStatusBar),
  ],
);

Future<void> _tapStatusBar(WidgetTester tester) =>
    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(
        const MethodCall('handleScrollToTop'),
      ),
      (_) {},
    );
