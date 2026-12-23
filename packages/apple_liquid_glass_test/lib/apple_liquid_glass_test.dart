/// Test helpers for apps built with `apple_liquid_glass`.
///
/// - `GlassTestApp`: the shell a test pumps a screen in, every route a
///   `GlassPageRoute`, under a `GlassTestScope`.
/// - `GlassTester`: actions a user takes on the package's widgets, each
///   ending in `GlassTester.settleMotion`, the wait for the motion of the
///   binding's clock to rest, which pumps by `glassPumpStep`;
///   `GlassTester.pumpMotionFrames` pumps a count of frames, for motion
///   read mid-flight; `GlassTester.expectGlassGolden` compares what the
///   view shows of a widget with a golden file once the glass has loaded
///   and the motion rested.
/// - `GlassFrameWorkTester`: checks that a screen left alone stops drawing
///   (`GlassFrameWorkTester.expectFramesRest`) and counts what a gesture's
///   frames build and paint, as a `GlassFrameWork`.
/// - `GlassFinders` and `GlassSemanticsFinders`: finders for what the
///   widgets draw and read to assistive technology.
/// - `MotionClockTester`: frames of a `ManualMotionClock` a tree moves on,
///   and checks that it moves on that clock alone.
/// - `GlassContainerProbing.probeGlassContainer`: the glass bodies a
///   `GlassContainer` draws, as a `GlassContainerProbe`.
/// - `GlassTestScope`: a `GlassScope` whose glass draws the same on every
///   machine.
/// - `MotionHapticRecorder`: a haptic player that records what the widgets
///   play, given as a `MotionHapticScope`'s player around the app.
/// - `GlassTestKeyboard` and `GlassKeyboardTester`: a software keyboard a
///   test raises, drags and lowers, given as `GlassScope.keyboardReader`.
/// - `GlassAccessibilitySetting` and `GlassAccessibilitySettings`: the
///   Dynamic Type sizes and accessibility traits iOS offers, one row each,
///   and `GlassAccessibilitySetting.wrap`, which applies one inside the
///   shell a test pumps.
/// - `GlassTestWindow` and `GlassTestWindows`: the windows of an iPhone, an
///   iPhone Duo and an iPad, safe areas included, which
///   `GlassTestWindow.apply` lays the test's view out as.
///
/// Add it to `dev_dependencies` beside `flutter_test`. The motion clock is
/// the process's: reset it before each test, or values still moving and
/// actions it scheduled (a toast's stay) carry over from the test before.
///
/// ```dart
/// setUp(MotionClock.debugReset);
///
/// testWidgets('the alarm turns on', (tester) async {
///   GlassTestWindows.iPhone.apply(tester);
///   await tester.pumpWidget(const GlassTestApp(home: AlarmPage()));
///   await tester.selectGlassTab('Alarms');
///   await tester.toggleGlassSwitch(find.byType(GlassSwitch));
///   await tester.pickGlassMenuItem(find.text('Repeat'), 'Weekdays');
///   expect(find.text('Weekdays'), findsOneWidget);
/// });
/// ```
library;

export 'package:apple_liquid_glass/motion/testing.dart'
    show
        ManualMotionClock,
        MotionHapticCall,
        MotionHapticEvent,
        MotionHapticRecorder;

export 'src/accessibility.dart'
    show GlassAccessibilitySetting, GlassAccessibilitySettings;
export 'src/app.dart' show GlassTestApp;
export 'src/finders.dart' show GlassFinders, GlassSemanticsFinders;
export 'src/frame_work.dart' show GlassFrameWork, GlassFrameWorkTester;
export 'src/island_probe.dart'
    show
        GlassContainerBody,
        GlassContainerBodyKind,
        GlassContainerProbe,
        GlassContainerProbing;
export 'src/keyboard.dart' show GlassKeyboardTester, GlassTestKeyboard;
export 'src/motion_clock.dart' show MotionClockTester;
export 'src/test_scope.dart' show GlassTestScope;
export 'src/tester.dart' show GlassTester, glassPumpStep;
export 'src/windows.dart' show GlassTestWindow, GlassTestWindows;
