import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecipePage({super.key}) extends StatefulWidget {
  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState() extends State<RecipePage> {
  var _servings = 3;

  // #docregion look
  Future<void> _ask() async {
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('Discard the changes?'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Keep Editing')),
        GlassAlertAction.destructive(child: Text('Discard')),
      ],
    );
    if (mounted && (chosen?.isDestructive ?? false)) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, result) {
      if (!popped) unawaited(_ask());
    },
    child: _page(),
  );
  // #enddocregion look

  Widget _page() => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Fig jam')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.bloom.image, height: 300, fit: BoxFit.cover),
          const SizedBox(height: 20),
          GlassListSection(
            children: [
              GlassListRow(
                leading: const Icon(CupertinoIcons.person_2),
                title: Text('Jars: $_servings'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassStepper(
                      value: _servings.toDouble(),
                      semanticLabel: 'Jars',
                      onChanged: (value) =>
                          setState(() => _servings = value.round()),
                    ),
                  ),
                ],
              ),
              const GlassListRow(
                leading: Icon(CupertinoIcons.timer),
                title: Text('40 minutes'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
// #enddocregion

class const KitchenPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Kitchen')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Fig jam'),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () => unawaited(
                  Navigator.of(context).push(
                    GlassPageRoute<void>(
                      builder: (context) => const RecipePage(),
                    ),
                  ),
                ),
              ),
              const GlassListRow(title: Text('Bread number nine')),
              const GlassListRow(title: Text('Soup from the coast road')),
            ],
          ),
        ],
      ),
    ),
  );
}

const demo = Demo(child: KitchenPage(), frame: DemoFrame.phone);
