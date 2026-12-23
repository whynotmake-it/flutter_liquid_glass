import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Roles({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
    children: [
      for (final role in GlassTextRole.values)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: GlassDefaultTextStyle(
                  role: role,
                  maxLines: 1,
                  child: Text(role.name),
                ),
              ),
              GlassDefaultTextStyle(
                role: GlassTextRole.footnote,
                style: TextStyle(
                  color: GlassTheme.colorsOf(context).secondaryLabel,
                ),
                child: Text('${role.size.round()} / ${role.lineHeight}'),
              ),
            ],
          ),
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(child: Roles(), padding: EdgeInsets.zero, height: 500);
