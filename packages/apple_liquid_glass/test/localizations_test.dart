import 'dart:io';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class const _German() extends DefaultGlassLocalizations {
  @override
  String get sheetDragHandleLabel => 'Blattgriff';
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

Future<GlassLocalizations> _read(
  WidgetTester tester, {
  List<LocalizationsDelegate<Object?>>? delegates,
  Locale locale = const Locale('en', 'US'),
}) async {
  late GlassLocalizations strings;
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      locale: locale,
      supportedLocales: [locale],
      localizationsDelegates: delegates,
      builder: (context, child) => Builder(
        builder: (context) {
          strings = GlassLocalizations.of(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return strings;
}

void main() {
  testWidgets('an app that loads no strings reads English', (tester) async {
    final strings = await _read(tester);
    expect(strings, isA<DefaultGlassLocalizations>());
    expect(strings.sheetDragHandleLabel, 'Sheet grabber');
  });

  testWidgets('outside any Localizations it still reads English', (
    tester,
  ) async {
    late GlassLocalizations strings;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          strings = GlassLocalizations.of(context);
          return const SizedBox();
        },
      ),
    );
    expect(strings.popoverDismissLabel, 'Dismiss popover');
  });

  testWidgets('an app replaces the strings with its own delegate', (
    tester,
  ) async {
    final strings = await _read(
      tester,
      delegates: const [
        _GermanDelegate(),
        DefaultWidgetsLocalizations.delegate,
      ],
    );
    expect(strings.sheetDragHandleLabel, 'Blattgriff');
    expect(strings.sheetDismissLabel, 'Dismiss sheet');
  });

  testWidgets("the default delegate supports English alone, so an app's "
      'delegate listed after it loads every other language', (tester) async {
    expect(
      DefaultGlassLocalizations.delegate.isSupported(const Locale('en', 'GB')),
      isTrue,
    );
    expect(
      DefaultGlassLocalizations.delegate.isSupported(const Locale('de')),
      isFalse,
    );
    final strings = await _read(
      tester,
      locale: const Locale('de'),
      delegates: const [
        DefaultGlassLocalizations.delegate,
        _GermanDelegate(),
        DefaultWidgetsLocalizations.delegate,
      ],
    );
    expect(strings.sheetDragHandleLabel, 'Blattgriff');
  });

  testWidgets('a locale with no strings reads English, noted in the log once '
      'per locale', (tester) async {
    final printed = <String>[];
    final saved = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    try {
      for (final locale in const [
        Locale('fr'),
        Locale('fr'),
        Locale('ja'),
        Locale('en', 'GB'),
      ]) {
        final strings = await _read(tester, locale: locale);
        expect(strings.sheetDragHandleLabel, 'Sheet grabber');
      }
    } finally {
      debugPrint = saved;
    }
    expect(printed, hasLength(2));
    expect(printed.first, contains('fr'));
    expect(printed.last, contains('ja'));
  });

  testWidgets('the default delegate loads English', (tester) async {
    final strings = await _read(
      tester,
      delegates: const [
        DefaultGlassLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
    );
    expect(strings.alertLabel, 'Alert');
  });

  test('the English values of the controls', () {
    const strings = DefaultGlassLocalizations();
    expect(strings.backButtonLabel, 'Back');
    expect(strings.closeButtonLabel, 'Close');
    expect(strings.searchLabel, 'Search');
    expect(strings.clearTextLabel, 'Clear text');
    expect(strings.moreInfoLabel, 'More info');
    expect(strings.pageValue(2, 5), 'page 2 of 5');
    expect(strings.incrementLabel, 'Increment');
    expect(strings.decrementLabel, 'Decrement');
    expect(strings.percentValue(0.426), '43%');
    expect(strings.sheetDetentValue(1, 3), 'Detent 1 of 3');
  });

  test('every string has a caller in the widgets, so no widget says its '
      'own words in place of one', () {
    const declaring = 'lib/src/foundation/localizations.dart';
    final declared = File(declaring).readAsStringSync();
    final members = [
      for (final match in RegExp(
        r'^  String (?:get )?(\w+)(?:\(.*\))?;$',
        multiLine: true,
      ).allMatches(declared))
        match.group(1)!,
    ];
    expect(members, hasLength(greaterThan(30)));
    final sources = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith(declaring.substring(4)))
          file.readAsStringSync(),
    ].join('\n').replaceAll(RegExp('//.*'), '');
    expect(
      [
        for (final member in members)
          if (!RegExp('\\.$member\\b').hasMatch(sources)) member,
      ],
      isEmpty,
    );
  });
}
