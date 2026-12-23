import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Kinds({super.key}) extends StatelessWidget {
  static const _overPhoto = GlassButtonStyle(
    foregroundColor: WidgetStatePropertyAll(Color(0xFFFFFFFF)),
  );

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 14,
    alignment: WrapAlignment.center,
    // #docregion look
    children: [
      GlassButton(onPressed: () {}, child: const Text('Regular')),
      GlassButton.prominent(onPressed: () {}, child: const Text('Prominent')),
      GlassButton.clear(
        onPressed: () {},
        style: _overPhoto,
        child: const Text('Clear'),
      ),
      GlassButton.prominentClear(
        onPressed: () {},
        style: _overPhoto,
        child: const Text('Prominent clear'),
      ),
    ],
    // #enddocregion look
  );
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 260, child: Kinds()),
  backdrop: Backdrop.dunes,
  height: 320,
  zoom: 2.2,
);
