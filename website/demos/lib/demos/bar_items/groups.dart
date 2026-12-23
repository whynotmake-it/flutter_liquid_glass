import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const GroupsPage({super.key}) extends StatelessWidget {
  static GlassBarButton _button(IconData icon, String label) => GlassBarButton(
    icon: Icon(icon),
    semanticLabel: label,
    onPressed: () {},
  );

  @override
  // #docregion look
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      leading: [
        _button(CupertinoIcons.bold, 'Bold'),
        _button(CupertinoIcons.italic, 'Italic'),
        const GlassBarSpacer(),
        _button(CupertinoIcons.link, 'Link'),
      ],
      trailing: [
        GlassBarItem.custom(
          sharesBackground: false,
          child: ClipOval(
            child: Image(
              image: Photo.bloom.image,
              width: 34,
              height: 34,
              fit: BoxFit.cover,
            ),
          ),
        ),
        GlassBarButton.prominent(
          icon: const Icon(CupertinoIcons.arrow_up),
          semanticLabel: 'Send',
          onPressed: () {},
        ),
      ],
    ),
    child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: GroupsPage(), frame: DemoFrame.phone, height: 200);
