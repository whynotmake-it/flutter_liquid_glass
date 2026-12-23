import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class const _German() extends DefaultGlassLocalizations {
  @override
  String get searchLabel => 'Suche';

  @override
  String get loadingLabel => 'Laden';
}

class const _GermanDelegate()
    extends LocalizationsDelegate<GlassLocalizations> {
  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<GlassLocalizations> load(Locale locale) =>
      SynchronousFuture<GlassLocalizations>(const _German());

  @override
  bool shouldReload(_GermanDelegate old) => false;
}

Widget _app(Widget child) => MediaQuery(
  data: const MediaQueryData(
    size: Size(402, 874),
    devicePixelRatio: 3,
    padding: EdgeInsets.only(top: 62, bottom: 34),
  ),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Localizations(
      locale: const Locale('de'),
      delegates: const [
        _GermanDelegate(),
        DefaultWidgetsLocalizations.delegate,
      ],
      child: GlassTestScope(child: child),
    ),
  ),
);

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('the search circle of the tab bar reads the localized label', (
    tester,
  ) async {
    await _phone(tester);
    final search = GlassSearchController();
    addTearDown(search.dispose);
    await tester.pumpWidget(
      _app(
        GlassTabScaffold(
          search: GlassTabBarSearch(controller: search),
          tabs: [
            for (final name in ['Home', 'Library'])
              GlassTab(
                id: name,
                icon: const SizedBox.square(dimension: 24),
                label: Text(name),
                builder: (context) => const SizedBox(),
              ),
          ],
          searchBuilder: (context) => const SizedBox(),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Suche'), findsOneWidget);
    expect(find.bySemanticsLabel('Search'), findsNothing);
  });

  testWidgets('a deferred menu group loads under the localized title', (
    tester,
  ) async {
    await _phone(tester);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        localizationsDelegates: const [
          _GermanDelegate(),
          DefaultWidgetsLocalizations.delegate,
        ],
        pageRouteBuilder: <T>(settings, builder) =>
            GlassPageRoute<T>(builder: builder, settings: settings),
        builder: (context, child) => GlassTestScope(child: child!),
        home: Align(
          alignment: const Alignment(0, -0.6),
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuDeferred(() => Completer<List<GlassMenuEntry>>().future),
            ],
            builder: (context, controller, child) => GlassButton(
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('More'));
    await tester.pumpMotionFrames(30);
    expect(find.text('Laden'), findsOneWidget);
    expect(find.text('Loading...'), findsNothing);
  });
}
