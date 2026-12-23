import 'dart:ui' show FrameTiming;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/app.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/components_page.dart';
import 'package:apple_liquid_glass_example/glass/glass_page.dart';
import 'package:apple_liquid_glass_example/motion/motion_page.dart';
import 'package:apple_liquid_glass_example/scenes/lava_page.dart';
import 'package:apple_liquid_glass_example/settings.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/gallery.dart';

// Real glass with `--enable-impeller --enable-flutter-gpu`, fake without.
void main() => galleryTests();

/// The gallery's tour; [onDevice] when a device's engine draws it
/// (integration_test/gallery_device_test.dart), which leaves out what only
/// holds on the host.
void galleryTests({bool onDevice = false}) {
  testWidgets('the gallery opens on the catalog of components, with the '
      'material and the motion in tabs beside it', (tester) async {
    await launchGallery(tester, renderer: GalleryRenderer.liquid);
    expect(find.byType(ComponentsPage), findsOneWidget);
    for (final (tab, page) in const [
      ('Glass', GlassGalleryPage),
      ('Motion', MotionPage),
      ('Components', ComponentsPage),
    ]) {
      await tester.tap(find.text(tab).last);
      await frames(tester);
      expect(find.byType(page), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('on an iPad the catalog is a list with the component open '
      'beside it, search opens a component there too, and a toy opened '
      'from one leaves with it', (tester) async {
    await launchGallery(tester, iPad: true, renderer: GalleryRenderer.liquid);
    expect(find.text('Choose a component'), findsOneWidget);
    final catalog = tester.getRect(find.byType(ComponentsPage));
    expect(catalog.width, lessThan(500));
    await openComponent(tester, 'Button');
    expect(find.byType(ComponentsPage), findsOneWidget);
    expect(find.text('Choose a component'), findsNothing);
    final page = tester.getRect(componentPage);
    expect(page.left, greaterThanOrEqualTo(catalog.right));
    expect(page.right, 1032);

    await tester.tap(find.bySemanticsLabel('Search'));
    await frames(tester, 90);
    await tester.enterText(find.byType(EditableText), 'glassstepper');
    await frames(tester, 30);
    await tester.tap(find.text('Stepper'));
    await frames(tester, 90);
    expect(find.byType(ComponentsPage), findsOneWidget);
    expect(componentName(tester), 'GlassStepper');
    expect(
      tester.getRect(componentPage).left,
      greaterThanOrEqualTo(catalog.right),
    );

    await openComponent(tester, 'Surface');
    await bringOnPage(tester, find.text('Lava'));
    await tester.tap(find.text('Lava'));
    await frames(tester, 90);
    expect(
      tester.getRect(find.byType(LavaPage)).left,
      greaterThanOrEqualTo(catalog.right),
    );
    await openComponent(tester, 'Button');
    expect(find.byType(LavaPage), findsNothing);
    expect(componentName(tester), 'GlassButton');
  });

  testWidgets('beside the sidebar of an iPad in landscape the catalog and '
      'the Glass page start past it', (tester) async {
    await launchGallery(tester, iPad: true, landscape: true);
    expect(
      tester.getRect(find.textContaining('Open one to try it')).left,
      greaterThanOrEqualTo(280 + 20),
    );
    await tester.tap(find.text('Glass').last);
    await frames(tester);
    expect(
      tester.getRect(find.text('It bends light')).left,
      greaterThanOrEqualTo(280 + 16),
    );
  });

  testWidgets('every page has the same two items in the same place of its '
      'bar', (tester) async {
    await launchGallery(tester);
    Offset at(String label) =>
        centerOf(tester, find.bySemanticsLabel(label).last);
    final renderer = at('Draw in glass');
    final settings = at('Settings');
    for (final tab in const ['Glass', 'Motion', 'Components']) {
      await tester.tap(find.text(tab).last);
      await frames(tester);
      expect(at('Draw in glass'), renderer, reason: tab);
      expect(at('Settings'), settings, reason: tab);
    }
    for (final component in const ['Button', 'Sheet', 'Surface']) {
      await openComponent(tester, component);
      expect(at('Draw in glass'), renderer, reason: component);
      expect(at('Settings'), settings, reason: component);
      if (component == 'Surface') {
        await bringOnPage(tester, find.text('Lava'));
        await tester.tap(find.text('Lava'));
        await frames(tester, 90);
        expect(at('Draw in glass'), renderer, reason: 'Lava');
        expect(at('Settings'), settings, reason: 'Lava');
        Navigator.of(tester.element(find.byType(LavaPage))).pop();
        await frames(tester, 90);
      }
      await closeComponent(tester);
    }
  });

  testWidgets('the drop in the bar draws the app flat or in glass', (
    tester,
  ) async {
    final settings = await launchGallery(
      tester,
      renderer: GalleryRenderer.liquid,
    );
    await tester.tapAt(centerOf(tester, find.bySemanticsLabel('Draw flat')));
    await frames(tester);
    expect(settings.value.renderer, GalleryRenderer.flat);
    await tester.tapAt(
      centerOf(tester, find.bySemanticsLabel('Draw in glass')),
    );
    await frames(tester);
    expect(settings.value.renderer, GalleryRenderer.liquid);
  });

  testWidgets('the Glass tab shows every property down to the last stage', (
    tester,
  ) async {
    await launchGallery(tester, renderer: GalleryRenderer.liquid);
    await tester.tap(find.text('Glass').last);
    await frames(tester);
    final scroll = scrollOf(GlassGalleryPage).first;
    for (final title in const [
      'It bends light',
      'Clear, regular, tinted',
      'Any outline',
      'It fuses',
      'Glass on glass',
      'Glass, or flat',
      'Light and dark',
    ]) {
      await tester.scrollUntilVisible(
        find.text(title),
        200,
        scrollable: scroll,
      );
      await frames(tester, 20);
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('every component of the catalog opens its page: the '
      'component, its knobs and what to make of it', (tester) async {
    await launchGallery(tester, renderer: GalleryRenderer.liquid);
    for (final (_, _, title, _, _) in ComponentsPage.all) {
      await openComponent(tester, title);
      final page = componentPage;
      expect(page, findsOneWidget, reason: title);
      expect(
        tester.widget(page) is BenchPage ||
            find.text('Try it').evaluate().isNotEmpty,
        isTrue,
        reason: title,
      );
      // To the end of the page and back out.
      for (var i = 0; i < 4; i++) {
        await tester.drag(componentScroll, const Offset(0, -500));
        await frames(tester, 30);
        expect(tester.takeException(), isNull, reason: title);
      }
      await closeComponent(tester);
      expect(componentPage, findsNothing, reason: title);
    }
  });

  testWidgets("the new widgets' knobs work: each turned once, the pages "
      'they open used and left', (tester) async {
    await launchGallery(tester);
    Future<void> flip(String label) => turnKnob(tester, label);

    Future<void> choose(String name) async {
      final option = find.descendant(
        of: find.byWidgetPredicate((widget) => widget is GlassSegmentedControl),
        matching: find.text(name),
      );
      await bringOnPage(tester, option);
      await tester.tap(option);
      await frames(tester, 30);
      expect(tester.takeException(), isNull, reason: name);
    }

    Future<void> press(Finder target) async {
      await bringOnPage(tester, target);
      await tester.tap(target);
      await frames(tester, 90);
    }

    Future<void> leave(Finder onPushed) async {
      Navigator.of(tester.element(onPushed), rootNavigator: true).pop();
      await frames(tester, 90);
      expect(tester.takeException(), isNull);
    }

    await openComponent(tester, 'Navigation bar and toolbar');
    await flip('Large title');
    await flip('Subtitle under the inline title');
    await flip('Edit beside the back button');
    await flip('A menu from the title');
    await flip('Filter on, with a badge');
    await choose('Soft');
    await press(find.text('Open the journal'));
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('14 entries since spring'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await leave(find.text('Edit'));
    await flip('Large title');
    await flip('Large title in the bar');
    await press(find.text('Open the journal'));
    expect(find.text('Journal'), findsOneWidget);
    await tester.tapAt(centerOf(tester, find.bySemanticsLabel('Write')));
    await frames(tester, 90);
    expect(find.text('Today the fern...'), findsOneWidget);
    Navigator.of(tester.element(find.text('Today the fern...'))).pop();
    await frames(tester, 90);
    expect(find.text('Today the fern...'), findsNothing);
    expect(tester.takeException(), isNull);
    await leave(find.text('Journal'));
    await closeComponent(tester);

    await openComponent(tester, 'Alert');
    await choose('Field');
    await press(find.text('Ask'));
    await tester.enterText(find.byType(EditableText), '  ');
    await frames(tester, 10);
    await tester.tap(find.text('Save'));
    await frames(tester);
    expect(find.text('Rename the plant'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Ivy');
    await frames(tester, 10);
    await tester.tap(find.text('Save'));
    await frames(tester, 90);
    expect(find.text('Renamed Ivy'), findsOneWidget);
    await closeComponent(tester);

    await openComponent(tester, 'Popover');
    await buildAs(tester, 'Style');
    await choose('Beside');
    await press(find.byIcon(CupertinoIcons.info));
    // Squeezed beside the button the popover keeps its content's height,
    // so its content scrolls to the button.
    final done = find.text('Done', skipOffstage: false);
    expect(done, findsOneWidget);
    await tester.ensureVisible(done);
    await frames(tester);
    await tester.tap(find.text('Done'));
    await frames(tester, 90);
    expect(tester.takeException(), isNull);
    await closeComponent(tester);

    await openComponent(tester, 'Refresh control');
    await flip('Title under the ticks');
    await press(find.text('Open the letters'));
    // The control arms on a frame that lays it out pulled past its trigger
    // while the finger is down. On a device the tester's own drag pumps a
    // frame only while it keeps ahead of its schedule, so where frames are
    // slow its moves arrive with none between them: the pull draws a frame
    // per move.
    final pull = await tester.startGesture(
      tester.getCenter(find.text('Letter 6')),
    );
    for (var move = 0; move < 42; move++) {
      await pull.moveBy(const Offset(0, 520 / 42));
      await tester.pump(glassPumpStep);
    }
    await pull.up();
    await frames(tester, 200);
    expect(find.text('Letter 7'), findsOneWidget);
    await leave(find.text('Letter 7'));
    await closeComponent(tester);

    await openComponent(tester, 'Date picker');
    await choose('Wheels');
    expect(find.byType(GlassTimePicker), findsOneWidget);
    await choose('Timer');
    expect(find.byType(GlassCountDownPicker), findsOneWidget);
    await choose('Month');
    expect(find.byType(GlassMonthYearPicker), findsOneWidget);
    await closeComponent(tester);

    await openComponent(tester, 'Button');
    await choose('Large');
    await flip('Loading');
    await flip('Corners of 10 points');
    expect(find.byType(GlassActivityIndicator), findsWidgets);
    await bringOnPage(tester, find.text('A pop-up button'));
    await tester.tap(find.text('Kitchen').first);
    await frames(tester, 90);
    expect(find.text('Balcony'), findsOneWidget);
    await tester.tap(find.text('Balcony'));
    await frames(tester, 90);
    expect(find.text('Balcony'), findsNWidgets(2));
    await closeComponent(tester);

    await openComponent(tester, 'Sheet');
    await buildAs(tester, 'Style');
    await press(find.text('Open the sheet'));
    expect(tester.takeException(), isNull);
    await leave(componentPage);
    await closeComponent(tester);

    await openComponent(tester, 'Page control');
    final side = find.byWidgetPredicate(
      (widget) =>
          widget is GlassPageControl && widget.direction == AxisDirection.down,
    );
    await bringOnPage(tester, side);
    final dots = tester.getRect(side);
    expect(dots.height, greaterThan(dots.width));
    await tester.tapAt(dots.bottomCenter - const Offset(0, 6));
    await frames(tester);
    expect(tester.widget<GlassPageControl>(side).page, 1);
    await flip('The stories turn by themselves');
    await bringOnPage(tester, side);
    // A page lasts 2.5 s, and frames on a slow device engine are far apart,
    // so no fixed count of frames holds exactly one turn there. From the
    // last page the timer goes back to the first, past the pages between.
    final from = tester.widget<GlassPageControl>(side).page;
    for (var i = 0; i < 300; i++) {
      if (tester.widget<GlassPageControl>(side).page != from) break;
      await tester.pump(glassPumpStep);
    }
    expect(
      tester.widget<GlassPageControl>(side).page,
      from == 3 ? lessThan(3) : from + 1,
    );
    await flip('The stories turn by themselves');
    await closeComponent(tester);

    await openComponent(tester, 'Stepper');
    await bringOnPage(tester, find.text('Pot size'));
    final sizes = find.descendant(
      of: find.widgetWithText(GlassListRow, 'Pot size'),
      matching: find.byType(GlassStepper),
    );
    await tester.tapAt(
      tester.getCenter(sizes) + Offset(tester.getSize(sizes).width / 4, 0),
    );
    await frames(tester, 10);
    expect(find.text('Large'), findsOneWidget);
    await closeComponent(tester);

    await openComponent(tester, 'Segmented control');
    await bringOnPage(tester, find.text('More'));
    await tester.tap(find.text('More'));
    await frames(tester, 30);
    expect(find.text('300 ml'), findsOneWidget);
    await closeComponent(tester);

    await openComponent(tester, 'Progress view');
    await bringOnPage(tester, find.text('Steep'));
    await tester.tap(find.text('Steep'));
    await frames(tester, 30);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is GlassProgressView && widget.start != null,
      ),
      findsOneWidget,
    );
    await closeComponent(tester);

    await openComponent(tester, 'List');
    await choose('Plain');
    await bringOnPage(tester, find.text('Monstera'));
    expect(
      tester
          .widget<GlassListSection>(
            find.ancestor(
              of: find.text('Monstera'),
              matching: find.byType(GlassListSection),
            ),
          )
          .layout,
      GlassListLayout.plain,
    );
    await choose('Grouped');
    await choose('Select');
    await bringOnPage(tester, find.text('Monstera'));
    await tester.tap(find.text('Monstera'));
    await frames(tester, 30);
    expect(
      tester
          .widget<GlassListEditing<Object>>(
            find.ancestor(
              of: find.text('Monstera'),
              matching: find.byType(GlassListEditing<Object>),
            ),
          )
          .selection
          ?.value,
      {'Monstera'},
    );
    await bringOnPage(tester, find.text('Water the monstera'));
    expect(
      find.descendant(
        of: find.widgetWithText(GlassListRow, 'Water the monstera'),
        matching: find.byType(RawGlassReorderHandle),
      ),
      findsOneWidget,
    );
    await choose('Off');
    await bringOnPage(tester, find.text('Monstera'));
    final hold = await tester.startGesture(
      tester.getCenter(find.text('Monstera')),
    );
    await frames(tester);
    await hold.up();
    await frames(tester);
    expect(find.text('Water Monstera'), findsOneWidget);
    await tester.tapAt(const Offset(8, 130));
    await frames(tester);
    expect(find.text('Water Monstera'), findsNothing);
    await bringOnPage(tester, find.text('Plants from A to Z'));
    await tester.tap(find.text('Plants from A to Z'));
    await frames(tester, 90);
    expect(find.text('Snake plant'), findsNothing);
    await tester.pickGlassIndexTitle(find.byType(GlassSectionIndex), 'S');
    expect(find.text('Snake plant'), findsOneWidget);
    Navigator.of(tester.element(find.text('Snake plant'))).pop();
    await frames(tester, 90);
    await closeComponent(tester);

    for (final (component, knobs) in const [
      (
        'Stepper',
        [
          'Wraps past 0 and 40',
          'Repeats when held',
          'Chevrons for minus and plus',
        ],
      ),
      ('Page control', ['Scrubs under a finger']),
      ('List', ['Separators', 'Separators edge to edge', 'Roomy rows']),
      (
        'Text field',
        ['Label and helper', 'Read only', 'Centered', 'At most 12 letters'],
      ),
      ('Tooltip', ['Shortcut after the message']),
      ('Popover', ['Page stays live, 24 in from the sides']),
      (
        'Navigation bar and toolbar',
        [
          'A capsule in place of the title, with the same menu',
          'A tinted toolbar',
        ],
      ),
    ]) {
      await openComponent(tester, component);
      for (final knob in knobs) {
        await flip(knob);
      }
      await closeComponent(tester);
    }
    await openComponent(tester, 'Pages');
    await choose("Flutter's");
    await closeComponent(tester);
  });

  for (final renderer in [GalleryRenderer.liquid, GalleryRenderer.flat]) {
    testWidgets('the island page, ${renderer.name}: each partner row grows its '
        'island out of the neighbour its caption names, and every control '
        'runs', (tester) async {
      await launchGallery(tester, renderer: renderer);
      await openComponent(tester, 'Island');
      // The page's own containers: the bars over it hold theirs.
      List<GlassContainer> containers() => [
        for (final part in const [BenchPage.stageKey, BenchPage.panelKey])
          ...tester.widgetList<GlassContainer>(
            find.descendant(
              of: find.byKey(part),
              matching: find.byType(GlassContainer, skipOffstage: false),
              skipOffstage: false,
            ),
          ),
      ];

      Finder island(Object id) => find.byWidgetPredicate(
        (widget) => widget is GlassIsland && widget.id == id,
      );
      Finder bodiesIn(Finder of) =>
          find.descendant(of: of, matching: find.byType(GlassSurface));
      GlassFrame frameOf(Object id) =>
          tester.widget<GlassSurface>(bodiesIn(island(id))).frame!.value;
      Glass glassOf(Object id) => tester.widget<GlassIsland>(island(id)).glass;
      Finder knob(String label) => find.descendant(
        of: find.widgetWithText(GlassListRow, label),
        matching: find.byType(GlassSwitch),
      );
      Finder choice(String name) => find.descendant(
        of: find.byWidgetPredicate((widget) => widget is GlassSegmentedControl),
        matching: find.text(name),
      );

      Future<void> press(Finder control) async {
        await bringOnPage(tester, control);
        await tester.tap(control);
        await frames(tester, 90);
        expect(tester.takeException(), isNull, reason: '$control');
      }

      // Presses [control] and reads where the island it adds is first drawn.
      Future<GlassFrame> appearing(Finder control, Object id) async {
        await bringOnPage(tester, control);
        expect(island(id), findsNothing);
        await tester.tap(control);
        for (var i = 0; i < 10 && island(id).evaluate().isEmpty; i++) {
          await tester.pump(glassPumpStep);
        }
        return frameOf(id);
      }

      Future<void> growsFrom(Finder control, Object id, Object partner) async {
        final frame = await appearing(control, id);
        // A device's frames come on its own clock: only the host reads the
        // first one.
        if (!onDevice) {
          final body = tester.renderObject<RenderBox>(island(id));
          final start = body.localToGlobal(frame.rect!.center);
          final from = tester.getCenter(island(partner));
          expect(
            (start - from).distance,
            lessThan(1),
            reason: '$partner',
          );
        }
        await frames(tester, 90);
        expect(frameOf(id).rect, isNull);
        expect(tester.takeException(), isNull);
      }

      await growsFrom(
        find.widgetWithText(GlassButton, 'Add'),
        (#grown, 3),
        (#grown, 2),
      );
      await press(find.widgetWithText(GlassButton, 'Remove'));
      expect(island((#grown, 3)), findsNothing);

      await press(knob('Move it across'));
      expect(find.byKey(const ValueKey(#liked)), findsOneWidget);
      await press(knob('Move it across'));

      await growsFrom(knob('Insert between the two'), #between, #leading);
      await press(knob('Insert between the two'));

      await growsFrom(knob('Insert beside the drop'), #wide, #big);
      await press(knob('Insert beside the drop'));
      await press(knob('A drop over a third'));
      await growsFrom(knob('Insert beside the drop'), #wide, #small);
      await press(knob('Insert beside the drop'));

      final removeTwo = find.widgetWithText(GlassButton, 'Remove two');
      await bringOnPage(tester, removeTwo);
      await tester.tap(removeTwo);
      // Read on the first frame of their leaving: a device's frames come on
      // its own clock, and a slow one has them gone by the third.
      await frames(tester, 1);
      final container = find.ancestor(
        of: island(#play),
        matching: find.byType(GlassContainer),
      );
      final leaving = bodiesIn(container)
          .evaluate()
          .toSet()
          .difference(
            bodiesIn(
              find.descendant(
                of: container,
                matching: find.byType(GlassIsland),
              ),
            ).evaluate().toSet(),
          )
          .map((element) => (element.widget as GlassSurface).frame!.value)
          .where((frame) => frame.opacity > 0);
      expect(leaving, hasLength(2));
      await frames(tester, 90);
      await press(find.widgetWithText(GlassButton, 'Bring them back'));
      expect(island(#previous), findsOneWidget);
      expect(island(#next), findsOneWidget);

      final coral = glassOf(#tinted).tint;
      await press(choice('Mint'));
      expect(glassOf(#tinted).tint, isNot(anyOf(isNull, coral)));
      await press(choice('None'));
      expect(glassOf(#tinted).tint, isNull);
      await press(choice('Coral'));
      await press(knob('The tinted island'));
      await press(knob('The tinted island'));

      await press(knob('Turn the third one clear'));
      expect(glassOf(#turns).isClear, isTrue);
      await press(knob('The outer two'));
      expect(island(#clearEnd), findsNothing);
      await press(knob('The outer two'));
      await press(knob('Turn the third one clear'));
      expect(glassOf(#turns).isClear, isFalse);

      await bringOnPage(tester, knob('A fourth member'));
      expect(bodiesIn(island((#format, 3))), findsOneWidget);
      await press(knob('A fourth member'));
      expect(bodiesIn(island((#format, 3))), findsNothing);
      await press(knob('A fourth member'));
      expect(bodiesIn(island((#format, 3))), findsOneWidget);

      await press(choice('Materialize'));
      final materializing = await appearing(
        find.widgetWithText(GlassButton, 'Add'),
        (#grown, 3),
      );
      expect(materializing.rect, isNull);
      expect(materializing.opacity, lessThan(1));
      await frames(tester, 90);
      await press(knob('Insert between the two'));
      await press(knob('The outer two'));
      await press(find.widgetWithText(GlassButton, 'Remove two'));

      await press(choice('Cut'));
      await press(find.widgetWithText(GlassButton, 'Remove'));
      final cut = await appearing(
        find.widgetWithText(GlassButton, 'Add'),
        (#grown, 3),
      );
      expect(cut.rect, isNull);
      expect(cut.opacity, 1);
      await frames(tester, 90);
      await press(find.widgetWithText(GlassButton, 'Bring them back'));

      await press(choice('Matched'));
      final spacing = find.byWidgetPredicate(
        (widget) => widget is GlassSlider && widget.semanticLabel == 'Spacing',
      );
      Future<void> slide(double by) async {
        await bringOnPage(tester, spacing);
        final track = tester.getRect(spacing);
        final at = tester.widget<GlassSlider>(spacing).value / 40;
        await tester.timedDragFrom(
          Offset(track.left + 19 + (track.width - 38) * at, track.center.dy),
          Offset(by, 0),
          const Duration(milliseconds: 300),
        );
        await frames(tester, 30);
        expect(tester.takeException(), isNull);
      }

      List<double?> spacings() => [
        for (final container in containers()) container.spacing,
      ];

      await slide(-400);
      expect(spacings(), List<double>.filled(9, 0));
      await press(find.widgetWithText(GlassButton, 'Remove'));
      final alone = await appearing(
        find.widgetWithText(GlassButton, 'Add'),
        (#grown, 3),
      );
      expect(alone.rect, isNull);
      expect(alone.opacity, lessThan(1));
      await frames(tester, 90);
      await slide(400);
      expect(spacings(), List<double>.filled(9, 40));
      await press(find.widgetWithText(GlassButton, 'Add'));
      await press(find.widgetWithText(GlassButton, 'Add'));
      await press(knob('Insert between the two'));
      await press(knob('A fourth member'));

      final pad = find.byKey(const ValueKey(#pad));
      await bringOnPage(tester, pad);
      final pressed = tester.widget<GlassIsland>(island(#pressed));
      expect(pressed.interactive, isFalse);
      final controller = pressed.controller!;
      final still = GlassTraits.of(
        tester.element(island(#pressed)),
      ).reduceMotion;
      final box = tester.getRect(island(#pressed));
      final at = tester.getCenter(pad);
      final scroll = Scrollable.of(tester.element(pad)).position;
      final scrolling = scroll.isScrollingNotifier.value;
      final under = [
        for (final entry in tester.hitTestOnBinding(at).path.take(6))
          entry.target.runtimeType,
      ].join(', ');
      final held = Stopwatch()..start();
      final finger = await tester.startGesture(at);
      final widths = <String>[];
      for (var i = 0; i < 20; i++) {
        await frames(tester, 1);
        widths.add(controller.bodyRect()!.width.toStringAsFixed(1));
      }
      final body = controller.bodyRect()!;
      final what = still
          ? 'moved the island under Reduce Motion'
          : 'did not lift the island';
      final why =
          'the pad at $at $what; its scroll view '
          '${scrolling ? 'still moved' : 'rested'} at ${scroll.pixels} when '
          'the finger came down on $under, and over the '
          '${held.elapsedMilliseconds} ms of 20 frames its body was '
          '${widths.join(', ')} wide';
      if (still) {
        expect(body.width, moreOrLessEquals(box.width), reason: why);
        expect(body.height, moreOrLessEquals(box.height), reason: why);
      } else {
        expect(body.width, greaterThan(box.width), reason: why);
        expect(body.height, greaterThan(box.height), reason: why);
      }
      await finger.up();
      await frames(tester, 90);
      expect(controller.bodyRect()!.width, moreOrLessEquals(box.width));
      expect(tester.takeException(), isNull);

      Set<GlassContainerVariant> variants() => {
        for (final container in containers()) container.variant,
      };
      expect(variants(), {GlassContainerVariant.standard});
      await press(choice('Toolbar'));
      expect(variants(), {GlassContainerVariant.toolbar});
      await press(choice('Bouncy'));
      final own = variants().single;
      expect(own, isNot(GlassContainerVariant.standard));
      expect(own, isNot(GlassContainerVariant.toolbar));
      expect(own.minHold, greaterThan(GlassContainerVariant.standard.minHold));
      await press(find.widgetWithText(GlassButton, 'Remove'));
      await frames(tester, 150);
      await press(find.widgetWithText(GlassButton, 'Add'));
      await frames(tester, 150);
      expect(frameOf((#grown, 5)).rect, isNull);
      await press(choice('Standard'));
      expect(variants(), {GlassContainerVariant.standard});
    });
  }

  testWidgets('a knob changes the component on its stage', (tester) async {
    await launchGallery(tester);
    await openComponent(tester, 'Button');
    final stage = find.descendant(
      of: find.byKey(BenchPage.stageKey),
      matching: find.byType(GlassButton),
    );
    expect(tester.widget<GlassButton>(stage).onPressed, isNotNull);
    await turnKnob(tester, 'Enabled');
    expect(tester.widget<GlassButton>(stage).onPressed, isNull);
  });

  testWidgets('the components work: a menu, an alert, a sheet, and bars '
      'whose items change', (tester) async {
    await launchGallery(tester);

    await openComponent(tester, 'Menu');
    // The page's own Water row may be built too, even below the window, and
    // the menu's portal can put the menu's row before it in the tree.
    final water = find.text('Water');
    final onPage = water.evaluate().toSet();
    await tester.tap(find.text('Open the menu'));
    await frames(tester, 90);
    final inMenu = find.byElementPredicate(
      (element) =>
          element.widget is Text &&
          (element.widget as Text).data == 'Water' &&
          !onPage.contains(element),
    );
    expect(inMenu, findsOneWidget);
    await tester.tap(inMenu);
    await frames(tester, 90);
    expect(water, findsNWidgets(onPage.length));
    await closeComponent(tester);

    await openComponent(tester, 'Alert');
    await tester.tap(find.text('Ask'));
    await frames(tester, 90);
    expect(find.text('The fern has dried out'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await frames(tester, 90);
    expect(find.text('The fern has dried out'), findsNothing);
    expect(find.text('Kept'), findsOneWidget);
    await closeComponent(tester);

    await openComponent(tester, 'Sheet');
    await tester.tap(find.text('Open the sheet'));
    await frames(tester, 90);
    expect(find.text('Plants'), findsOneWidget);
    await tester.tap(find.text('Open the sheet'));
    await frames(tester, 90);
    expect(tester.takeException(), isNull);
    expect(find.text('Plants'), findsOneWidget);
    final plants = tester.getTopLeft(find.text('Plants'));
    await tester.tap(find.text('Raise it from here'));
    await frames(tester, 90);
    expect(tester.getTopLeft(find.text('Plants')).dy, lessThan(plants.dy));
    expect(find.text('Raise it from here'), findsNothing);
    Navigator.of(tester.element(find.text('Plants'))).pop();
    await frames(tester, 90);
    expect(find.text('Plants'), findsNothing);
    final cover = find.text('Cover the screen');
    await bringOnPage(tester, cover);
    await tester.tap(cover);
    await frames(tester, 90);
    expect(find.text('Greenhouse'), findsOneWidget);
    expect(find.text('Monstera'), findsOneWidget);
    await tester.tapAt(centerOf(tester, find.bySemanticsLabel('Close')));
    await frames(tester, 90);
    expect(find.text('Greenhouse'), findsNothing);
    final greenhouse = find.bySemanticsLabel('Open the greenhouse');
    await bringOnPage(tester, greenhouse);
    await tester.tap(greenhouse);
    await frames(tester, 90);
    expect(find.text('Monstera'), findsOneWidget);
    Navigator.of(tester.element(find.text('Monstera'))).pop();
    await frames(tester, 90);
    expect(find.text('Monstera'), findsNothing);
    final conservatory = find.bySemanticsLabel('Open the conservatory');
    await bringOnPage(tester, conservatory);
    await tester.tap(conservatory);
    await frames(tester, 90);
    expect(find.text('Conservatory'), findsOneWidget);
    await tester.dragGlassZoomClosed(find.text('Monstera'));
    expect(find.text('Conservatory'), findsNothing);
    await closeComponent(tester);

    await openComponent(tester, 'Navigation bar and toolbar');
    final journal = find.text('Open the journal');
    await bringOnPage(tester, journal);
    await tester.tap(journal);
    await frames(tester, 90);
    expect(find.text('14 entries'), findsOneWidget);
    await tester.tapAt(centerOf(tester, find.bySemanticsLabel('Select')));
    await frames(tester, 90);
    expect(find.text('0 picked'), findsOneWidget);
    await tester.tap(find.text('Moved the fern'));
    await frames(tester, 30);
    expect(find.text('1 picked'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await frames(tester, 90);
    expect(find.text('14 entries'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tab bar page opens an app under the bar its knobs chose', (
    tester,
  ) async {
    await launchGallery(tester);
    await openComponent(tester, 'Tab bar');
    final greenhouse = find.text('Open the greenhouse');
    await bringOnPage(tester, greenhouse);
    await tester.tap(greenhouse);
    await frames(tester, 90);
    expect(find.text('Wishes'), findsOneWidget);
    expect(find.text('Shop'), findsNothing);
    await tester.tap(find.text('Rooms').last);
    await frames(tester);
    expect(find.text('Rooms'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets("the bar of the tab bar page's app turns into the line of a "
      'conversation about a plant, and back', (tester) async {
    await launchGallery(tester);
    await openComponent(tester, 'Tab bar');
    final greenhouse = find.text('Open the greenhouse');
    await bringOnPage(tester, greenhouse);
    await tester.tap(greenhouse);
    await frames(tester, 90);
    final bar = tester.getRect(find.byType(GlassTabBar).last);

    await tester.tap(find.text('Monstera').first);
    await tester.pump();
    final line = find.ancestor(
      of: find.byType(GlassTextField),
      matching: find.byType(GlassContainer),
    );
    await tester.pump();
    final field = tester.probeGlassContainer(line.first).islands.first;
    if (GlassTraits.of(tester.element(line.first)).reduceMotion) {
      expect(field.opacity, lessThan(1), reason: 'the field fades in');
    } else {
      expect(field.opacity, 1);
      expect(
        field.rect.width,
        greaterThan(bar.width - 80),
        reason: 'the field is the glass of the tabs, where they stood',
      );
    }
    await frames(tester, 90);
    await tester.enterText(find.byType(GlassTextField), 'Is it too dry?');
    await tester.tap(find.bySemanticsLabel('Send'));
    await frames(tester, 30);
    expect(find.text('Is it too dry?'), findsOneWidget);

    Navigator.of(tester.element(find.text('Is it too dry?'))).pop();
    await frames(tester, 90);
    expect(find.text('Is it too dry?'), findsNothing);
    expect(tester.getRect(find.byType(GlassTabBar).last), bar);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the frame meter reads frames a second and the time of a '
      'frame from the engine', (tester) async {
    final settings = await launchGallery(tester);
    expect(find.textContaining('fps'), findsNothing);
    settings.value = settings.value.copyWith(frameMeter: true);
    await frames(tester, 5);
    FrameTiming frame(int at) => FrameTiming(
      vsyncStart: at,
      buildStart: at,
      buildFinish: at + 3000,
      rasterStart: at + 3000,
      rasterFinish: at + 8000,
      rasterFinishWallTime: at + 8000,
    );
    // Thirty frames, one every sixtieth of a second.
    tester.binding.platformDispatcher.onReportTimings!([
      for (var i = 0; i < 30; i++) frame(i * 16667),
    ]);
    await frames(tester, 5);
    expect(find.text('60 fps   UI 3.0   raster 5.0 ms'), findsOneWidget);
    settings.value = settings.value.copyWith(frameMeter: false);
    await frames(tester, 5);
    expect(find.textContaining('fps'), findsNothing);
    // The engine of a device reports frames of its own beside these.
  }, skip: onDevice);

  // A change of appearance rebuilds the presentation around the tabs, so
  // the subtrees a split view and a tab move are attached afresh under
  // parents whose semantics stay as they were.
  testWidgets('the app turns dark and light again at run time with its '
      'semantics whole', (tester) async {
    final settings = await launchGallery(
      tester,
      renderer: GalleryRenderer.liquid,
    );
    for (final brightness in [Brightness.dark, Brightness.light]) {
      settings.value = settings.value.copyWith(brightness: () => brightness);
      await frames(tester, 10);
      expect(tester.takeException(), isNull);
    }
    expect(find.bySemanticsLabel('Components'), findsWidgets);
  });

  testWidgets('search finds a component by its class and a toy by its name, '
      'and opens them', (tester) async {
    await launchGallery(tester);
    await tester.tap(find.bySemanticsLabel('Search'));
    await frames(tester, 90);
    await tester.enterText(find.byType(EditableText), 'glassstepper');
    await frames(tester, 30);
    expect(find.text('Stepper'), findsOneWidget);
    expect(find.text('Switch'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'lava');
    await frames(tester, 30);
    await tester.tap(find.text('Lava'));
    await frames(tester, 90);
    expect(find.byType(LavaPage), findsOneWidget);
  });

  for (final iPad in [false, true]) {
    testWidgets('every pose and tab layout lays the gallery out on '
        '${iPad ? 'an iPad' : 'a phone'}', (tester) async {
      final settings = await launchGallery(tester, iPad: iPad, landscape: iPad);
      for (final layout in GalleryTabLayout.values) {
        for (final pose in GalleryPose.values) {
          settings.value = settings.value.copyWith(
            tabLayout: layout,
            pose: pose,
          );
          await frames(tester, 40);
          expect(tester.takeException(), isNull, reason: '$layout $pose');
          expect(find.byType(GlassTabScaffold), findsOneWidget);
        }
      }
    });
  }

  testWidgets(
    "the Duo pose in a Mac window names a phone's classes, the iPad pose "
    "keeps the window's",
    (tester) async {
      tester.view.physicalSize = const Size(800, 600) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final settings = ValueNotifier(const GallerySettings());
      addTearDown(settings.dispose);
      await tester.pumpWidget(GalleryApp(notifier: settings));
      await frames(tester, 30);
      Future<(GlassFormFactor, GlassSizeClass, GlassSizeClass)> posed(
        GalleryPose pose,
      ) async {
        settings.value = settings.value.copyWith(pose: pose);
        await frames(tester, 10);
        final environment = GlassEnvironment.of(
          tester.element(find.byType(GlassTabScaffold)),
        );
        return (
          environment.formFactor,
          environment.horizontalSizeClass,
          environment.verticalSizeClass,
        );
      }

      expect(await posed(GalleryPose.duoColumn), (
        GlassFormFactor.phone,
        GlassSizeClass.compact,
        GlassSizeClass.regular,
      ));
      expect(await posed(GalleryPose.iPadWindow), (
        GlassFormFactor.tablet,
        GlassSizeClass.regular,
        GlassSizeClass.regular,
      ));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('half open, the tab sidebar stops at the crease', (
    tester,
  ) async {
    final settings = await launchGallery(tester, iPad: true, landscape: true);
    settings.value = settings.value.copyWith(
      tabLayout: GalleryTabLayout.desktop,
      pose: GalleryPose.halfOpen,
    );
    await frames(tester);
    final sidebar = tester.getRect(find.byType(GlassTabSidebar));
    expect(sidebar.right, lessThanOrEqualTo((1376 - 40) / 2));
  });
}
