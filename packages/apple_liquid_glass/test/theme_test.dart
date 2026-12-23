import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/foundation/typography.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/painting.dart';
import 'package:liquid_glass_renderer/widgets.dart';

import 'support/windows.dart';

Widget _app(Widget child, {MediaQueryData media = const MediaQueryData()}) =>
    MediaQuery(
      data: media,
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    );

void main() {
  group('colors', () {
    test('a dynamic color resolves to the value of its traits', () {
      const blue = GlassColors.systemBlue;
      expect(
        blue.resolvedWith(const GlassTraits()),
        isSameColorAs(const Color(0xFF0088FF)),
      );
      expect(
        blue.resolvedWith(const GlassTraits(brightness: .dark)),
        isSameColorAs(const Color(0xFF0091FF)),
      );
      expect(
        blue.resolvedWith(
          const GlassTraits(brightness: .dark, highContrast: true),
        ),
        isSameColorAs(const Color(0xFF5CB8FF)),
      );
      expect(
        GlassColors.systemBackground.resolvedWith(
          const GlassTraits(brightness: .dark, interfaceLevel: .elevated),
        ),
        isSameColorAs(const Color(0xFF1C1C1E)),
      );
      for (final (color, base, elevated) in const [
        (GlassColors.secondarySystemBackground, 0xFF1C1C1E, 0xFF2C2C2E),
        (GlassColors.tertiarySystemBackground, 0xFF2C2C2E, 0xFF3A3A3C),
        (GlassColors.tertiarySystemGroupedBackground, 0xFF2C2C2E, 0xFF3A3A3C),
      ]) {
        expect(
          color.resolvedWith(const GlassTraits(brightness: .dark)),
          isSameColorAs(Color(base)),
        );
        expect(
          color.resolvedWith(
            const GlassTraits(brightness: .dark, interfaceLevel: .elevated),
          ),
          isSameColorAs(Color(elevated)),
        );
      }
    });

    test('the colors that left the iOS 13 catalogue take iOS 27.2 values', () {
      const traits = [
        GlassTraits(),
        GlassTraits(highContrast: true),
        GlassTraits(brightness: .dark),
        GlassTraits(brightness: .dark, highContrast: true),
      ];
      const catalogue = [
        (
          GlassColors.secondaryLabel,
          [
            Color(0x993C3C43),
            Color(0xCC3C3C43),
            Color(0x99EBEBF5),
            Color(0xB2EBEBF5),
          ],
        ),
        (
          GlassColors.tertiaryLabel,
          [
            Color(0x4C3C3C43),
            Color(0xB23C3C43),
            Color(0x4CEBEBF5),
            Color(0x8CEBEBF5),
          ],
        ),
        (
          GlassColors.quaternaryLabel,
          [
            Color(0x2D3C3C43),
            Color(0x8C3C3C43),
            Color(0x28EBEBF5),
            Color(0x66EBEBF5),
          ],
        ),
        (
          GlassColors.opaqueSeparator,
          [
            Color(0xFFE7E7E8),
            Color(0xFFE7E7E8),
            Color(0xFF2A2A2C),
            Color(0xFF2A2A2C),
          ],
        ),
        (
          GlassColors.systemYellow,
          [
            Color(0xFFFFCC00),
            Color(0xFFA16A00),
            Color(0xFFFFD600),
            Color(0xFFFEDF43),
          ],
        ),
        (
          GlassColors.systemMint,
          [
            Color(0xFF00C8B3),
            Color(0xFF008575),
            Color(0xFF00DAC3),
            Color(0xFF54DFCB),
          ],
        ),
        (
          GlassColors.systemTeal,
          [
            Color(0xFF00C3D0),
            Color(0xFF008198),
            Color(0xFF00D2E0),
            Color(0xFF3BDDEC),
          ],
        ),
        (
          GlassColors.systemCyan,
          [
            Color(0xFF00C0E8),
            Color(0xFF007EAE),
            Color(0xFF3CD3FE),
            Color(0xFF6DD9FF),
          ],
        ),
        (
          GlassColors.systemIndigo,
          [
            Color(0xFF6155F5),
            Color(0xFF564ADE),
            Color(0xFF6D7CFF),
            Color(0xFFA7AAFF),
          ],
        ),
        (
          GlassColors.systemPurple,
          [
            Color(0xFFCB30E0),
            Color(0xFFB02FC2),
            Color(0xFFDB34F2),
            Color(0xFFEA8DFF),
          ],
        ),
        (
          GlassColors.systemPink,
          [
            Color(0xFFFF2D55),
            Color(0xFFE7124D),
            Color(0xFFFF375F),
            Color(0xFFFF8AC4),
          ],
        ),
        (
          GlassColors.systemBrown,
          [
            Color(0xFFAC7F5E),
            Color(0xFF956D51),
            Color(0xFFB78A66),
            Color(0xFFDBA679),
          ],
        ),
        (
          GlassColors.systemOrange,
          [
            Color(0xFFFF8D28),
            Color(0xFFC55300),
            Color(0xFFFF9230),
            Color(0xFFFFA056),
          ],
        ),
        (
          GlassColors.placeholderText,
          [
            Color(0x4C3C3C43),
            Color(0xB23C3C43),
            Color(0x4CEBEBF5),
            Color(0x8CEBEBF5),
          ],
        ),
        (
          GlassColors.link,
          [
            Color(0xFF007AFF),
            Color(0xFF007AFF),
            Color(0xFF0984FF),
            Color(0xFF0984FF),
          ],
        ),
        (
          GlassColors.separator,
          [
            Color(0x1F3C3C43),
            Color(0x1F3C3C43),
            Color(0x80545458),
            Color(0x80545458),
          ],
        ),
        (
          GlassColors.secondarySystemFill,
          [
            Color(0x29787880),
            Color(0x3D787880),
            Color(0x52787880),
            Color(0x66787880),
          ],
        ),
        (
          GlassColors.quaternarySystemFill,
          [
            Color(0x14747480),
            Color(0x29747480),
            Color(0x2E767680),
            Color(0x42767680),
          ],
        ),
        (
          GlassColors.systemGray2,
          [
            Color(0xFFAEAEB2),
            Color(0xFF8E8E93),
            Color(0xFF636366),
            Color(0xFF7C7C80),
          ],
        ),
        (
          GlassColors.systemGray3,
          [
            Color(0xFFC7C7CC),
            Color(0xFFAEAEB2),
            Color(0xFF48484A),
            Color(0xFF545456),
          ],
        ),
        (
          GlassColors.systemGray5,
          [
            Color(0xFFE5E5EA),
            Color(0xFFD8D8DC),
            Color(0xFF2C2C2E),
            Color(0xFF363638),
          ],
        ),
        (
          GlassColors.systemGray6,
          [
            Color(0xFFF2F2F7),
            Color(0xFFEBEBF0),
            Color(0xFF1C1C1E),
            Color(0xFF242426),
          ],
        ),
      ];
      for (final (color, values) in catalogue) {
        for (final (index, trait) in traits.indexed) {
          expect(
            color.resolvedWith(trait),
            isSameColorAs(values[index]),
            reason: '$color $trait',
          );
        }
      }
    });

    test('a null end jumps at the middle; so does a scheme color set on '
        'one side', () {
      const blue = GlassColors.systemBlue;
      expect(GlassDynamicColor.lerp(null, blue, 0.25), isNull);
      expect(GlassDynamicColor.lerp(null, blue, 0.75), blue);
      const none = GlassColorScheme();
      const some = GlassColorScheme(label: blue);
      expect(GlassColorScheme.lerp(none, some, 0.25)!.label, isNull);
      expect(GlassColorScheme.lerp(none, some, 0.75)!.label, blue);
    });

    test('reading an unresolved color asserts', () {
      expect(() => GlassColors.label.a, throwsAssertionError);
      expect(() => GlassColors.label.toARGB32(), throwsAssertionError);
      expect(GlassColors.label.toString(), contains('unresolved'));
    });

    test('a lerp of dynamic colors stays dynamic', () {
      final mid = GlassDynamicColor.lerp(
        GlassColors.label,
        GlassColors.systemBlue,
        0.5,
      )!;
      expect(mid, isA<GlassDynamicColor>());
      expect(
        (mid as GlassDynamicColor).resolvedWith(
          const GlassTraits(brightness: .dark),
        ),
        isSameColorAs(
          Color.lerp(const Color(0xFFFFFFFF), const Color(0xFF0091FF), 0.5)!,
        ),
      );
      expect(
        GlassDynamicColor.lerp(
          const Color(0xFF000000),
          const Color(0xFFFFFFFF),
          0.5,
        ),
        isNot(isA<GlassDynamicColor>()),
      );
    });
  });

  group('traits', () {
    testWidgets('setting and unsetting a trait keeps the state below it', (
      tester,
    ) async {
      Widget app(GlassTraitsOverrideData data) => Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: GlassTraitsOverride(
            data: data,
            child: StatefulBuilder(builder: (_, _) => const SizedBox()),
          ),
        ),
      );
      await tester.pumpWidget(app(const GlassTraitsOverrideData()));
      final state = tester.state(find.byType(StatefulBuilder));
      for (final data in const [
        GlassTraitsOverrideData(brightness: .dark),
        GlassTraitsOverrideData(reduceMotion: true),
        GlassTraitsOverrideData(glassSliderPosition: 0.5),
        GlassTraitsOverrideData(boldText: true),
        GlassTraitsOverrideData(),
      ]) {
        await tester.pumpWidget(app(data));
        expect(tester.state(find.byType(StatefulBuilder)), same(state));
      }
    });

    testWidgets('nested overrides that set other traits all apply, over the '
        "platform's contrast and Reduce Motion", (tester) async {
      late GlassTraits traits;
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(
            disableAnimations: true,
            highContrast: true,
          ),
          GlassTraitsOverride(
            data: const GlassTraitsOverrideData(brightness: .dark),
            child: GlassTraitsOverride(
              data: const GlassTraitsOverrideData(
                reduceTransparency: true,
                prefersReducedResourceUsage: true,
              ),
              child: GlassTraitsOverride(
                data: const GlassTraitsOverrideData(
                  interfaceLevel: .elevated,
                ),
                child: Builder(
                  builder: (context) {
                    traits = GlassTraits.of(context);
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        traits,
        GlassTraits(
          brightness: .dark,
          interfaceLevel: .elevated,
          highContrast: true,
          reduceMotion: true,
          reduceTransparency: true,
          prefersCrossFade: true,
          prefersReducedResourceUsage: true,
          viewPixelRatio: tester.view.devicePixelRatio,
        ),
      );
    });
    testWidgets('the nearest door that sets a trait wins, field by field, '
        'over a motion override between them too', (tester) async {
      late GlassTraits traits;
      await tester.pumpWidget(
        _app(
          GlassTraitsOverride(
            data: const GlassTraitsOverrideData(
              brightness: .dark,
              highContrast: true,
              reduceMotion: true,
              reduceTransparency: true,
              glassSliderPosition: 0.3,
            ),
            child: MotionTraitsOverride(
              prefersCrossFade: false,
              child: GlassTraitsOverride(
                data: const GlassTraitsOverrideData(
                  brightness: .light,
                  prefersCrossFade: true,
                  reduceTransparency: false,
                ),
                child: Builder(
                  builder: (context) {
                    traits = GlassTraits.of(context);
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      expect(traits.brightness, Brightness.light);
      expect(traits.highContrast, isTrue);
      expect(traits.reduceMotion, isTrue);
      expect(traits.prefersCrossFade, isTrue);
      expect(traits.reduceTransparency, isFalse);
      expect(traits.glassSliderPosition, 0.3);
    });

    testWidgets('a subtree forced dark is dark to every reader: Flutter, '
        "the renderer's glass, dynamic colors and default text", (
      tester,
    ) async {
      late BuildContext inside;
      await tester.pumpWidget(
        _app(
          GlassTestScope(
            child: GlassTraitsOverride(
              data: const GlassTraitsOverrideData(brightness: .dark),
              child: Builder(
                builder: (context) {
                  inside = context;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      final label = GlassDynamicColor.resolveWith(
        GlassColors.label,
        const GlassTraits(brightness: .dark),
      );
      expect(MediaQuery.platformBrightnessOf(inside), Brightness.dark);
      expect(GlassTraits.of(inside).brightness, Brightness.dark);
      expect(LiquidGlassTheme.of(inside).brightness, Brightness.dark);
      expect(GlassDynamicColor.resolve(GlassColors.label, inside), label);
      expect(DefaultTextStyle.of(inside).style.color, label);
      expect(IconTheme.of(inside).color, label);
    });
  });

  group('theme', () {
    testWidgets("a nested theme's label, body role and font reach plain text "
        'on its page as they reach what it presents', (tester) async {
      const label = Color(0xFF123456);
      late BuildContext page;
      late BuildContext presented;
      await tester.pumpWidget(
        _app(
          GlassTestScope(
            child: GlassTheme(
              data: const GlassThemeData(
                fontFamily: 'Nested',
                textTheme: GlassTextTheme(body: TextStyle(fontSize: 19)),
                colorScheme: GlassColorScheme(label: label),
              ),
              child: Column(
                children: [
                  Builder(
                    builder: (context) {
                      page = context;
                      return const SizedBox();
                    },
                  ),
                  GlassPresentationBoundary(
                    level: null,
                    child: Builder(
                      builder: (context) {
                        presented = context;
                        return const SizedBox();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      for (final context in [page, presented]) {
        final style = DefaultTextStyle.of(context).style;
        expect(style.color, label);
        expect(style.fontFamily, 'Nested');
        expect(style.fontSize, 19);
        expect(IconTheme.of(context).color, label);
      }
    });

    testWidgets("an app's own renderer glass takes the scope's traits", (
      tester,
    ) async {
      late LiquidGlassThemeData data;
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(highContrast: true),
          GlassTraitsOverride(
            data: const GlassTraitsOverrideData(
              reduceTransparency: true,
              glassSliderPosition: 0.4,
              prefersReducedResourceUsage: true,
            ),
            child: GlassScope(
              traits: const GlassTraitsOverrideData(brightness: .dark),
              child: Builder(
                builder: (context) {
                  data = LiquidGlassTheme.of(context);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(
        data,
        const LiquidGlassThemeData(
          brightness: Brightness.dark,
          highContrast: true,
          sliderPosition: 0.4,
          reduceTransparency: true,
          reduceMotion: false,
          prefersReducedResourceUsage: true,
        ),
      );
      expect(data.effectiveFallback, LiquidGlassFallback.always);
    });

    testWidgets('a nested theme merges into the enclosing one', (
      tester,
    ) async {
      late GlassThemeData data;
      await tester.pumpWidget(
        GlassTestScope(
          theme: GlassThemeData(
            fontFamily: 'Outer',
            styles: [
              GlassButton.styleFrom(
                foregroundColor: const Color(0xFF00FF00),
              ),
            ],
          ),
          child: GlassTheme(
            data: GlassThemeData(
              fontFamily: 'Inner',
              colorScheme: const GlassColorScheme(label: Color(0xFF111111)),
              styles: [
                GlassButton.styleFrom(
                  disabledForegroundColor: const Color(0xFFFF0000),
                ),
              ],
            ),
            child: Builder(
              builder: (context) {
                data = GlassTheme.of(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(data.fontFamily, 'Inner');
      expect(data.colorScheme!.label, const Color(0xFF111111));
      final foreground = data.style<GlassButtonStyle>()!.foregroundColor!;
      expect(foreground.resolve({}), const Color(0xFF00FF00));
      expect(
        foreground.resolve({WidgetState.disabled}),
        const Color(0xFFFF0000),
      );
    });

    testWidgets('a reader of one theme field rebuilds when that field changes '
        'and not when another does; a role style carries the font', (
      tester,
    ) async {
      var fonts = 0;
      var schemes = 0;
      var texts = 0;
      final readers = Column(
        children: [
          Builder(
            builder: (context) {
              GlassTheme.fontFamilyOf(context);
              fonts++;
              return const SizedBox();
            },
          ),
          Builder(
            builder: (context) {
              GlassTheme.colorSchemeOf(context);
              schemes++;
              return const SizedBox();
            },
          ),
          Builder(
            builder: (context) {
              GlassTheme.textStyleOf(context, GlassTextRole.body);
              texts++;
              return const SizedBox();
            },
          ),
        ],
      );
      Widget app(GlassThemeData data) => GlassTheme(data: data, child: readers);
      await tester.pumpWidget(app(const GlassThemeData(fontFamily: 'A')));
      await tester.pumpWidget(app(const GlassThemeData(fontFamily: 'B')));
      expect((fonts, schemes, texts), (2, 1, 2));
      await tester.pumpWidget(
        app(
          const GlassThemeData(
            fontFamily: 'B',
            colorScheme: GlassColorScheme(label: Color(0xFF111111)),
          ),
        ),
      );
      expect((fonts, schemes, texts), (2, 2, 2));
      await tester.pumpWidget(
        app(
          const GlassThemeData(
            fontFamily: 'B',
            colorScheme: GlassColorScheme(label: Color(0xFF111111)),
            textTheme: GlassTextTheme(body: TextStyle(fontSize: 18)),
          ),
        ),
      );
      expect((fonts, schemes, texts), (2, 2, 3));
      await tester.pumpWidget(
        app(
          const GlassThemeData(
            fontFamily: 'B',
            colorScheme: GlassColorScheme(label: Color(0xFF111111)),
            textTheme: GlassTextTheme(body: TextStyle(fontSize: 18)),
            primaryColor: Color(0xFF123456),
          ),
        ),
      );
      expect(fonts, 2);
    });

    testWidgets('the content on the accent merges, lerps and notifies only '
        'its readers', (tester) async {
      const a = GlassThemeData(primaryContrastingColor: Color(0xFF000000));
      const b = GlassThemeData(primaryContrastingColor: Color(0xFFFFFFFF));
      expect(
        a.merge(const GlassThemeData()).primaryContrastingColor,
        const Color(0xFF000000),
      );
      expect(a.merge(b).primaryContrastingColor, const Color(0xFF000000));
      expect(b.merge(a).primaryContrastingColor, const Color(0xFFFFFFFF));
      expect(a, isNot(b));
      expect(
        GlassThemeData.lerp(a, b, 0.5).primaryContrastingColor!.r,
        closeTo(0.5, 0.01),
      );

      var reads = 0;
      final reader = Builder(
        builder: (context) {
          GlassTheme.primaryContrastingColorOf(context);
          reads++;
          return const SizedBox();
        },
      );
      await tester.pumpWidget(GlassTheme(data: a, child: reader));
      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(
            primaryColor: Color(0xFF123456),
            primaryContrastingColor: Color(0xFF000000),
          ),
          child: reader,
        ),
      );
      expect(reads, 1);
      await tester.pumpWidget(GlassTheme(data: b, child: reader));
      expect(reads, 2);
    });

    testWidgets('a glass scope moves its theme colors on its spring, switches '
        'and rests on its data', (tester) async {
      final seen = <GlassThemeData>[];
      final reader = Builder(
        builder: (context) {
          seen.add(GlassTheme.of(context));
          return const SizedBox();
        },
      );
      final from = GlassThemeData(
        primaryColor: const Color(0xFF000000),
        styles: [GlassButton.styleFrom(padding: const EdgeInsets.all(30))],
      );
      final to = GlassThemeData(
        primaryColor: const Color(0xFFFFFFFF),
        styles: [
          GlassButton.styleFrom(
            foregroundColor: const Color(0xFFFF0000),
          ),
        ],
      );
      Widget themed(GlassThemeData data) =>
          GlassScope(theme: data, child: reader);
      await tester.pumpWidget(themed(from));
      await tester.pumpWidget(themed(to));
      seen.clear();
      await tester.pumpMotionFrames(60);
      final reds = [for (final data in seen) data.primaryColor!.r];
      for (var i = 1; i < reds.length; i++) {
        expect(reds[i], greaterThanOrEqualTo(reds[i - 1]));
        expect(reds[i] - reds[i - 1], lessThan(0.2));
      }
      await tester.pumpAndSettle();
      expect(seen.last, same(to));

      final builds = seen.length;
      await tester.pumpWidget(themed(to));
      expect(seen.length, builds);
    });

    testWidgets('during a spring that changes one style, the readers of what '
        'stays do not rebuild, and a retarget settles', (tester) async {
      var buttons = 0;
      var accents = 0;
      var labels = 0;
      var nested = 0;
      var switches = 0;
      Widget counting(
        void Function(BuildContext context) read,
        VoidCallback count,
      ) => Builder(
        builder: (context) {
          read(context);
          count();
          return const SizedBox();
        },
      );
      final readers = Column(
        children: [
          counting(GlassTheme.styleOf<GlassButtonStyle>, () => buttons++),
          counting(GlassTheme.primaryColorOf, () => accents++),
          counting(GlassTheme.colorSchemeOf, () => labels++),
          GlassTheme(
            data: const GlassThemeData(fontFamily: 'Nested'),
            child: counting(
              GlassTheme.styleOf<GlassButtonStyle>,
              () => nested++,
            ),
          ),
          counting(
            GlassTheme.styleOf<GlassSwitchStyle>,
            () => switches++,
          ),
        ],
      );
      GlassThemeData data(
        Color thumb, {
        Color accent = const Color(0xFFFF2D55),
        Color label = const Color(0x993C3C43),
      }) => GlassThemeData(
        primaryColor: accent,
        colorScheme: GlassColorScheme(label: label),
        styles: [
          GlassButton.styleFrom(padding: const EdgeInsets.all(4)),
          GlassSwitch.styleFrom(thumbColor: thumb),
        ],
      );
      Widget app(GlassThemeData data) =>
          _app(GlassScope(theme: data, child: readers));

      await tester.pumpWidget(app(data(const Color(0xFF000000))));
      await tester.pumpWidget(app(data(const Color(0xFFFFFFFF))));
      await tester.pumpMotionFrames(6);
      expect(switches, greaterThan(3));
      final retarget = data(const Color(0xFF00FF00));
      await tester.pumpWidget(app(retarget));
      await tester.pumpAndSettle();

      expect((buttons, accents, labels, nested), (1, 1, 1, 1));
      final rested = GlassTheme.of(tester.element(find.byType(Column)));
      expect(rested, same(retarget));
    });

    testWidgets(
      'under Reduce Motion a glass scope switches its theme at once',
      (
        tester,
      ) async {
        final seen = <Color?>[];
        Widget themed(Color color) => _app(
          media: const MediaQueryData(disableAnimations: true),
          GlassScope(
            theme: GlassThemeData(primaryColor: color),
            child: Builder(
              builder: (context) {
                seen.add(GlassTheme.of(context).primaryColor);
                return const SizedBox();
              },
            ),
          ),
        );
        await tester.pumpWidget(themed(const Color(0xFF000000)));
        await tester.pumpWidget(themed(const Color(0xFFFFFFFF)));
        expect(seen.last, const Color(0xFFFFFFFF));
      },
    );

    testWidgets("an app that turns Reduce Motion off at its root sees its "
        "theme spring run whole while the platform's is on", (tester) async {
      addTearDown(() => MotionTraits.debugPlatformOverride = null);
      MotionTraits.debugPlatformOverride = const MotionTraits(
        reduceMotion: true,
      );
      final seen = <Color?>[];
      Widget themed(Color color) => _app(
        GlassScope(
          traits: const GlassTraitsOverrideData(reduceMotion: false),
          themeSpring: const Spring(reduced: Spring.immediate),
          theme: GlassThemeData(primaryColor: color),
          child: Builder(
            builder: (context) {
              seen.add(GlassTheme.of(context).primaryColor);
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpWidget(themed(const Color(0xFF000000)));
      await tester.pumpWidget(themed(const Color(0xFFFFFFFF)));
      await tester.pump(const Duration(milliseconds: 48));
      expect(seen.last!.r, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(seen.last, const Color(0xFFFFFFFF));
    });
  });

  group('styles', () {
    test('a style field null at one end jumps at the middle, lengths and '
        'insets too', () {
      const sheet = GlassSheetStyle(cornerRadius: 10);
      expect(const GlassSheetStyle().lerp(sheet, 0.25).cornerRadius, isNull);
      expect(const GlassSheetStyle().lerp(sheet, 0.75).cornerRadius, 10);
      const list = GlassListStyle(contentPadding: EdgeInsets.all(8));
      expect(const GlassListStyle().lerp(list, 0.25).contentPadding, isNull);
      expect(
        const GlassListStyle().lerp(list, 0.75).contentPadding,
        const EdgeInsets.all(8),
      );
    });

    test('a copy of a style replaces the fields given', () {
      const sheet = GlassSheetStyle(
        backgroundColor: Color(0xFF112233),
        cornerRadius: 12,
      );
      expect(
        sheet.copyWith(cornerRadius: 20),
        const GlassSheetStyle(
          backgroundColor: Color(0xFF112233),
          cornerRadius: 20,
        ),
      );
    });

    test('a style describes the fields it sets', () {
      final sheet = const GlassSheetStyle(
        backgroundColor: Color(0xFF112233),
        cornerRadius: 12,
      ).toString();
      expect(sheet, startsWith('GlassSheetStyle#'));
      expect(sheet, contains('backgroundColor: Color('));
      expect(sheet, contains('cornerRadius: 12.0'));
      expect(sheet, isNot(contains('textStyle')));
      expect(
        const GlassBarItemStyle(
          prominentColor: GlassColors.systemBlue,
        ).toString(),
        contains('prominentColor: '),
      );
    });

    test('a theme finds a style by its type, and merges a style over the '
        "one of its type it lays over", () {
      final regular = GlassButton.styleFrom(
        foregroundColor: const Color(0xFF00AA00),
      );
      final toggle = GlassSwitch.styleFrom(
        thumbColor: const Color(0xFF111111),
      );
      final theme = GlassThemeData(styles: [toggle, regular]);
      expect(theme.style<GlassButtonStyle>(), same(regular));
      expect(theme.style<GlassSwitchStyle>(), same(toggle));
      expect(theme.style<GlassSliderStyle>(), isNull);

      final merged = GlassThemeData(
        styles: [GlassButton.styleFrom(padding: const EdgeInsets.all(4))],
      ).merge(theme);
      final both = merged.style<GlassButtonStyle>()!;
      expect(both.padding!.resolve({}), const EdgeInsets.all(4));
      expect(both.foregroundColor!.resolve({}), const Color(0xFF00AA00));
      expect(merged.style<GlassSwitchStyle>(), same(toggle));
    });

    testWidgets("a component resolves its own style over the theme's over "
        'its defaults', (tester) async {
      late GlassSwitchStyle look;
      await tester.pumpWidget(
        GlassTheme(
          data: GlassThemeData(
            styles: [
              GlassSwitch.styleFrom(
                thumbColor: const Color(0xFF000002),
                inactiveTrackColor: const Color(0xFF000002),
              ),
            ],
          ),
          child: Builder(
            builder: (context) {
              look = GlassTheme.resolveStyle(
                context,
                GlassSwitch.styleFrom(thumbColor: const Color(0xFF000001)),
                GlassSwitch.styleFrom(
                  thumbColor: const Color(0xFF000003),
                  inactiveTrackColor: const Color(0xFF000003),
                  activeTrackColor: const Color(0xFF000003),
                ),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(
        [look.thumbColor, look.inactiveTrackColor, look.activeTrackColor].map(
          (color) => color!.resolve({}),
        ),
        const [Color(0xFF000001), Color(0xFF000002), Color(0xFF000003)],
      );
    });

    testWidgets("an app's own style merges over the enclosing theme's, lerps "
        "and is read like the package's", (tester) async {
      var radius = 4.0;
      final tag = _TagStyle(color: const Color(0xFF000000), radius: radius);
      expect(tag.lerp(null, 0.5), same(tag));
      expect(
        tag.lerp(_TagStyle(color: const Color(0xFF000000), radius: radius), .5),
        same(tag),
      );
      radius = 12;
      expect(
        tag.lerp(_TagStyle(color: const Color(0xFF000000), radius: radius), .5),
        const _TagStyle(color: Color(0xFF000000), radius: 8),
      );

      _TagStyle? seen;
      await tester.pumpWidget(
        GlassTheme(
          data: const GlassThemeData(styles: [_TagStyle(radius: 9)]),
          child: GlassTheme(
            data: const GlassThemeData(
              styles: [_TagStyle(color: Color(0xFFFF0000))],
            ),
            child: Builder(
              builder: (context) {
                seen = GlassTheme.styleOf<_TagStyle>(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(seen, const _TagStyle(color: Color(0xFFFF0000), radius: 9));
    });

    test('a theme is equal to one that lists the same styles in another '
        'order, and copies, merges over and describes its fields', () {
      final button = GlassButton.styleFrom(padding: const EdgeInsets.all(4));
      final toggle = GlassSwitch.styleFrom(thumbColor: const Color(0xFF111111));
      final theme = GlassThemeData(
        fontFamily: 'A',
        styles: [button, toggle],
      );
      final reordered = GlassThemeData(
        fontFamily: 'A',
        styles: [toggle, button],
      );
      expect(theme, reordered);
      expect(theme.hashCode, reordered.hashCode);
      expect(theme, isNot(theme.copyWith(fontFamily: 'B')));
      expect(theme.copyWith(fontFamily: 'B').styles, same(theme.styles));

      const over = GlassThemeData(
        primaryColor: Color(0xFF000001),
        colorScheme: GlassColorScheme(
          label: Color(0xFF000002),
        ),
      );
      const under = GlassThemeData(
        primaryColor: Color(0xFF0000AA),
        fontFamily: 'Under',
        colorScheme: GlassColorScheme(
          label: Color(0xFF0000AA),
          tertiaryLabel: Color(0xFF0000BB),
        ),
      );
      expect(
        over.merge(under),
        const GlassThemeData(
          primaryColor: Color(0xFF000001),
          fontFamily: 'Under',
          colorScheme: GlassColorScheme(
            label: Color(0xFF000002),
            tertiaryLabel: Color(0xFF0000BB),
          ),
        ),
      );
      expect(
        over.toString(),
        allOf(contains('primaryColor'), contains('colorScheme')),
      );
      expect(over.toString(), isNot(contains('fontFamily')));
    });

    testWidgets('a reader of one style rebuilds when that style changes, '
        'and not when another one does', (tester) async {
      var reads = 0;
      final reader = Builder(
        builder: (context) {
          GlassTheme.styleOf<GlassSwitchStyle>(context);
          reads++;
          return const SizedBox();
        },
      );
      Widget themed(List<GlassStyle<Object>> styles) => GlassTheme(
        data: GlassThemeData(styles: styles),
        child: reader,
      );
      final own = GlassSwitch.styleFrom(thumbColor: const Color(0xFF111111));
      await tester.pumpWidget(themed([own]));
      expect(reads, 1);
      await tester.pumpWidget(
        themed([
          own,
          GlassSlider.styleFrom(thumbColor: const Color(0xFF222222)),
        ]),
      );
      await tester.pumpWidget(
        themed([
          own,
          GlassSlider.styleFrom(thumbColor: const Color(0xFF333333)),
          GlassButton.styleFrom(foregroundColor: const Color(0xFF444444)),
        ]),
      );
      expect(reads, 1);
      await tester.pumpWidget(
        themed([GlassSwitch.styleFrom(thumbColor: const Color(0xFF555555))]),
      );
      expect(reads, 2);
    });

    testWidgets('a glass scope that changes its theme interpolates a style', (
      tester,
    ) async {
      final reds = <double>[];
      final reader = Builder(
        builder: (context) {
          final thumb = GlassTheme.styleOf<GlassSwitchStyle>(context)!
              .thumbColor!;
          reds.add(thumb.resolve({})!.r);
          return const SizedBox();
        },
      );
      GlassThemeData data(Color thumb) => GlassThemeData(
        styles: [GlassSwitch.styleFrom(thumbColor: thumb)],
      );
      Widget themed(GlassThemeData data) =>
          GlassScope(theme: data, child: reader);
      await tester.pumpWidget(themed(data(const Color(0xFF000000))));
      await tester.pumpWidget(themed(data(const Color(0xFFFFFFFF))));
      reds.clear();
      await tester.pumpMotionFrames(60);
      expect(reds.where((red) => red > 0.1 && red < 0.9), isNotEmpty);
      for (var i = 1; i < reds.length; i++) {
        expect(reds[i], greaterThanOrEqualTo(reds[i - 1]));
      }
      expect(reds.last, 1);
    });

    testWidgets('without a theme every component builds with its defaults', (
      tester,
    ) async {
      iPhoneWithoutSafeArea.apply(tester);
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFFFFFFFF),
          pageRouteBuilder: <T>(settings, builder) =>
              GlassPageRoute<T>(builder: builder, settings: settings),
          home: GlassPageScaffold(
            navigationBar: const GlassNavigationBar(title: Text('Title')),
            toolbar: GlassToolbar(
              items: [
                GlassBarItem(label: const Text('Edit'), onPressed: () {}),
              ],
            ),
            child: ListView(
              children: [
                GlassButton(onPressed: () {}, child: const Text('Regular')),
                GlassButton.prominent(
                  onPressed: () {},
                  child: const Text('Prominent'),
                ),
                GlassSwitch(value: true, onChanged: (_) {}),
                GlassSlider(value: 0.5, onChanged: (_) {}),
                GlassStepper(value: 1, onChanged: (_) {}),
                GlassSegmentedControl<String>(
                  segments: const [
                    GlassSegment(value: 'a', label: Text('A')),
                    GlassSegment(value: 'b', label: Text('B')),
                  ],
                  groupValue: 'a',
                  onChanged: (_) {},
                ),
                GlassPageControl(count: 3, page: 0, onChanged: (_) {}),
                const Center(child: GlassBadge.count(3)),
                const GlassSearchField(),
                const GlassListSection(
                  children: [GlassListRow(title: Text('Row'))],
                ),
                GlassDatePicker(value: DateTime(2026), onChanged: (_) {}),
                GlassTabBar(
                  destinations: const [
                    GlassTabDestination(
                      icon: SizedBox.square(dimension: 24),
                      label: Text('One'),
                    ),
                    GlassTabDestination(
                      icon: SizedBox.square(dimension: 24),
                      label: Text('Two'),
                    ),
                  ],
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(glassPumpStep);
      expect(tester.takeException(), isNull);
      expect(find.text('Prominent'), findsOneWidget);
    });
  });

  group('typography', () {
    test('a role takes its own size at the setting body text reports', () {
      const large = TextScaler.noScaling;
      const xxxLarge = TextScaler.linear(23 / 17);
      const ax5 = TextScaler.linear(53 / 17);
      expect(GlassTextRole.caption2.sizeFor(large), 11);
      expect(GlassTextRole.caption1.sizeFor(xxxLarge), closeTo(18, 1e-9));
      expect(GlassTextRole.largeTitle.sizeFor(xxxLarge), closeTo(40, 1e-9));
      expect(GlassTextRole.largeTitle.sizeFor(ax5), closeTo(60, 1e-9));
      expect(GlassTextRole.extraLargeTitle.sizeFor(large), 36);
      expect(GlassTextRole.extraLargeTitle.sizeFor(ax5), closeTo(52, 1e-9));
      expect(
        GlassTextRole.extraLargeTitle2.sizeFor(xxxLarge),
        closeTo(34, 1e-9),
      );
      expect(GlassTextRole.extraLargeTitle.weight, FontWeight.w700);
      expect(
        GlassTextRole.footnote.sizeFor(const TextScaler.linear(20 / 17)),
        closeTo(16, 1e-9),
      );
    });

    testWidgets('the accessibility sizes start past extra extra extra large, '
        'under a role too', (tester) async {
      final seen = <bool>[];
      for (final body in [17.0, 23.0, 28.0, 40.0]) {
        await tester.pumpWidget(
          _app(
            media: MediaQueryData(textScaler: TextScaler.linear(body / 17)),
            GlassDefaultTextStyle(
              role: GlassTextRole.caption2,
              child: Builder(
                builder: (context) {
                  seen.add(GlassTextScale.of(context).isAccessibilitySize);
                  return const SizedBox();
                },
              ),
            ),
          ),
        );
      }
      expect(seen, [false, false, true, true]);
    });

    testWidgets('text under a role scales on the role curve, nested roles '
        'do not compound', (tester) async {
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(textScaler: TextScaler.linear(23 / 17)),
          const GlassDefaultTextStyle(
            role: GlassTextRole.body,
            child: GlassDefaultTextStyle(
              role: GlassTextRole.caption1,
              child: Text('caption'),
            ),
          ),
        ),
      );
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('caption'),
      );
      expect(paragraph.textScaler.scale(12), closeTo(18, 1e-9));
    });

    testWidgets('a cap under a role caps the setting, and a role under the '
        'cap takes its own size at the capped setting', (tester) async {
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          GlassDefaultTextStyle(
            role: GlassTextRole.largeTitle,
            child: Builder(
              builder: (context) => GlassTextScale.of(context, max: 1.25).apply(
                const GlassDefaultTextStyle(
                  role: GlassTextRole.caption2,
                  child: Text('caption'),
                ),
              ),
            ),
          ),
        ),
      );
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('caption'),
      );
      expect(
        paragraph.textScaler.scale(11),
        closeTo(
          GlassTextRole.caption2.sizeFor(const TextScaler.linear(1.25)),
          1e-9,
        ),
      );
    });

    testWidgets("an app's text theme restyles a role, which still grows on "
        "the role's curve, in the role's font over the theme's", (
      tester,
    ) async {
      const ax5 = TextScaler.linear(53 / 17);
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(textScaler: ax5),
          const GlassTheme(
            data: GlassThemeData(
              fontFamily: 'App',
              textTheme: GlassTextTheme(
                footnote: TextStyle(
                  fontSize: 15,
                  fontFamily: 'Notes',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            child: Column(
              children: [
                GlassDefaultTextStyle(
                  role: GlassTextRole.footnote,
                  child: Text('footnote'),
                ),
                GlassDefaultTextStyle(
                  role: GlassTextRole.body,
                  child: Text('body'),
                ),
              ],
            ),
          ),
        ),
      );
      final footnote = tester.renderObject<RenderParagraph>(
        find.text('footnote'),
      );
      expect(footnote.text.style!.fontSize, 15);
      expect(footnote.text.style!.fontFamily, 'Notes');
      expect(footnote.text.style!.fontWeight, FontWeight.w600);
      expect(
        footnote.textScaler.scale(15),
        closeTo(15 * GlassTextRole.footnote.sizeFor(ax5) / 13, 1e-9),
      );
      final body = tester.renderObject<RenderParagraph>(find.text('body'));
      expect(body.text.style!.fontSize, 17);
      expect(body.text.style!.fontFamily, 'App');
    });

    testWidgets("a role's scale with a cap is the same under another role's "
        'default style', (tester) async {
      const ax5 = TextScaler.linear(53 / 17);
      final scales = <double>[];
      Widget reader() => Builder(
        builder: (context) {
          scales.add(
            GlassTextScale.of(
              context,
              max: 1.25,
              role: GlassTextRole.footnote,
            ).scaler.scale(13),
          );
          return const SizedBox();
        },
      );
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(textScaler: ax5),
          Column(
            children: [
              GlassDefaultTextStyle(
                role: GlassTextRole.title1,
                child: reader(),
              ),
              reader(),
            ],
          ),
        ),
      );
      final capped = GlassTextRole.footnote.sizeFor(
        const TextScaler.linear(1.25),
      );
      expect(scales, [closeTo(capped, 1e-9), closeTo(capped, 1e-9)]);
    });

    test('text themes merge role by role and lerp', () {
      const over = GlassThemeData(
        textTheme: GlassTextTheme(body: TextStyle(fontSize: 18)),
      );
      const under = GlassThemeData(
        textTheme: GlassTextTheme(
          body: TextStyle(fontWeight: FontWeight.w600),
          caption1: TextStyle(fontFamily: 'Under'),
        ),
      );
      final merged = over.merge(under).textTheme!;
      expect(merged.body!.fontSize, 18);
      expect(merged.body!.fontWeight, FontWeight.w600);
      expect(merged.caption1!.fontFamily, 'Under');
      expect(merged[GlassTextRole.caption1], merged.caption1);
      expect(merged[GlassTextRole.footnote], isNull);
      final halfway = GlassThemeData.lerp(
        const GlassThemeData(
          textTheme: GlassTextTheme(body: TextStyle(fontSize: 16)),
        ),
        over,
        0.5,
      );
      expect(halfway.textTheme!.body!.fontSize, 17);
      expect(over == over.copyWith(), isTrue);
      expect(over == under, isFalse);
    });

    testWidgets('on iOS the system font gets its optical size and tracking '
        'at the painted size, and each weight two steps heavier under Bold '
        'Text', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      late TextStyle plain;
      late TextStyle bold;
      Widget probe(void Function(TextStyle) write) => Builder(
        builder: (context) {
          write(
            GlassTextScale.of(context).resolve(
              const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
          );
          return const SizedBox();
        },
      );
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(textScaler: TextScaler.linear(28 / 17)),
          probe((style) => plain = style),
        ),
      );
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(boldText: true),
          probe((style) => bold = style),
        ),
      );
      expect(plain.letterSpacing, closeTo(glassTracking(28), 1e-9));
      expect(plain.fontVariations, const [
        FontVariation('opsz', 28),
        FontVariation('wght', 590),
      ]);
      expect(bold.fontVariations, const [
        FontVariation('opsz', 17),
        FontVariation('wght', 860),
      ]);
      late GlassTextScale boldScale;
      await tester.pumpWidget(
        _app(
          media: const MediaQueryData(boldText: true),
          Builder(
            builder: (context) {
              boldScale = GlassTextScale.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      double? wght(FontWeight weight) => boldScale
          .resolve(TextStyle(fontSize: 17, fontWeight: weight))
          .fontVariations
          ?.firstWhere((v) => v.axis == 'wght')
          .value;
      expect(wght(FontWeight.w400), 590);
      expect(wght(FontWeight.w500), 700);
      expect(wght(FontWeight.w700), 1000);
      expect(wght(FontWeight.w900), 1000);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}

@immutable
class const _TagStyle({final Color? color, final double? radius})
    extends GlassStyle<_TagStyle> {
  @override
  _TagStyle merge(_TagStyle? other) => _TagStyle(
    color: color ?? other?.color,
    radius: radius ?? other?.radius,
  );

  @override
  _TagStyle lerp(_TagStyle? other, double t) {
    if (other == null || this == other) return this;
    return _TagStyle(
      color: GlassDynamicColor.lerp(color, other.color, t),
      radius: GlassStyle.lerpNullable(lerpDouble)(radius, other.radius, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _TagStyle && other.color == color && other.radius == radius;

  @override
  int get hashCode => Object.hash(color, radius);
}
