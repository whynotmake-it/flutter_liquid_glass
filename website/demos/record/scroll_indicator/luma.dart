import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/script.dart';

final script = Script(
  seconds: 5,
  still: 2.6,
  fade: 0.4,
  steps: [
    Do(
      0.4,
      (tester) => _scrollTo(tester, end: true),
    ),
    Do(
      2.2,
      (tester) => _scrollTo(tester, end: false),
    ),
  ],
);

void _scrollTo(WidgetTester tester, {required bool end}) {
  final position = tester
      .widget<GlassScrollIndicator>(find.byType(GlassScrollIndicator))
      .controller
      .position;
  position
      .animateTo(
        end ? position.maxScrollExtent : 0,
        duration: const Duration(milliseconds: 1500),
        curve: Curves.easeInOut,
      )
      .ignore();
}
