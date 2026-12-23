import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/page_scaffold/_keyboard.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RecipePage({super.key}) extends StatelessWidget {
  static const _steps = [
    'Whisk 3 eggs with 120 g of sugar.',
    'Fold in 200 g of flour and a pinch of salt.',
    'Grate the peel of two lemons over it.',
    'Bake for 35 minutes at 180 degrees.',
    'Let it cool in the tin, then turn it out.',
  ];

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(title: Text('Lemon cake')),
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.timer),
          semanticLabel: 'Start a timer',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton.prominent(label: const Text('Cook'), onPressed: () {}),
      ],
    ),
    child: GlassContentScroll(
      keyboardDismissBehavior: GlassKeyboardDismissBehavior.onDrag,
      child: ListView(
        children: [
          Image(image: Photo.bloom.image, height: 210, fit: BoxFit.cover),
          for (final step in _steps) GlassListRow(title: Text(step)),
          const Padding(
            padding: EdgeInsets.all(16),
            child: GlassTextField(placeholder: 'Add a note'),
          ),
        ],
      ),
    ),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: DemoKeyboard(child: RecipePage()),
  frame: DemoFrame.phone,
);
