import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Backgrounds({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      for (final background in GlassPageControlBackground.values)
        Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            SizedBox(
              height: 26,
              child: Center(
                child: GlassPageControl(
                  count: 4,
                  page: 1,
                  backgroundStyle: background,
                  onChanged: (_) {},
                ),
              ),
            ),
            Text(
              background.name,
              style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 11),
            ),
          ],
        ),
    ],
  );
}
// #enddocregion

const demo = Demo(
  child: Backgrounds(),
  backdrop: Backdrop.dunes,
  height: 200,
  zoom: 2,
);
