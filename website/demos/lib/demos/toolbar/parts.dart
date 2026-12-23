import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const TicketPage({super.key}) extends StatelessWidget {
  // #docregion look
  static Widget _captioned(BuildContext context, GlassBarItemDetails details) {
    final pressed = details.states.contains(WidgetState.pressed);
    return SizedBox(
      width: 74,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 3,
        children: [
          AnimatedScale(
            scale: pressed ? 1.2 : 1,
            duration: const Duration(milliseconds: 160),
            child: details.child,
          ),
          Text(
            details.item.semanticLabel!,
            style: TextStyle(
              color: details.foregroundColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    toolbar: GlassToolbar(
      itemBuilder: _captioned,
      style: GlassToolbar.styleFrom(
        metrics: GlassBarMetrics.toolbar.copyWith(
          capsuleHeight: 64,
          buttonHeight: 54,
          buttonGap: 2,
        ),
      ),
      items: [
        const GlassBarSpacer.flexible(),
        for (final (icon, label) in const [
          (CupertinoIcons.qrcode, 'Ticket'),
          (CupertinoIcons.map, 'Way there'),
          (CupertinoIcons.person_2, 'Friends'),
        ])
          GlassBarButton(
            icon: Icon(icon),
            semanticLabel: label,
            onPressed: () {},
          ),
        const GlassBarSpacer.flexible(),
      ],
    ),
    child: Image(image: Photo.city.image, fit: BoxFit.cover),
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(child: TicketPage(), frame: DemoFrame.phone, height: 300);
