// An app on apple_liquid_glass in one file. The gallery, every component
// with its knobs, is lib/gallery_main.dart.

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Loads the glass, so the first frame draws with it.
  await precacheGlass();
  runApp(const NotesApp());
}

/// The app: every route a [GlassPageRoute], under one [GlassScope].
class const NotesApp({
  super.key,

  /// Liquid glass where the device draws it well and fake glass elsewhere;
  /// [LiquidGlassRenderer] and [FlatGlassRenderer] draw one look everywhere.
  final GlassRenderer renderer = const AdaptiveGlassRenderer(),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFFFF9500),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassScope(
      renderer: renderer,
      theme: const GlassThemeData(primaryColor: GlassColors.systemOrange),
      child: GlassToaster(child: child!),
    ),
    home: GlassTabScaffold(
      tabs: [
        GlassTab(
          id: 'notes',
          icon: const Icon(CupertinoIcons.doc_text),
          label: const Text('Notes'),
          builder: (context) => const NotesPage(),
        ),
        GlassTab(
          id: 'archive',
          icon: const Icon(CupertinoIcons.archivebox),
          label: const Text('Archive'),
          builder: (context) => const GlassPageScaffold(
            navigationBar: GlassNavigationBar(largeTitle: Text('Archive')),
            child: Center(child: Text('Nothing archived yet')),
          ),
        ),
      ],
    ),
  );
}

/// A page under a navigation bar: a list with a switch, a bar button that
/// shows a toast and a button that opens a sheet.
class const NotesPage({super.key}) extends StatefulWidget {
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState() extends State<NotesPage> {
  var _sync = true;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Notes'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'New note',
          onPressed: () => showGlassToast(
            context: context,
            builder: (context, toast) => const GlassToast(title: Text('Added')),
          ),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final note in const ['Groceries', 'Ideas', 'Trip'])
                GlassListRow(title: Text(note)),
              GlassListRow(
                title: const Text('Sync'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _sync,
                      onChanged: (on) => setState(() => _sync = on),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Center(
            child: GlassButton(
              onPressed: () => showGlassSheet<void>(
                context: context,
                detents: const [
                  GlassSheetDetent.medium,
                  GlassSheetDetent.large,
                ],
                builder: (context) => const Center(child: Text('A sheet')),
              ),
              child: const Text('Open the sheet'),
            ),
          ),
        ],
      ),
    ),
  );
}
