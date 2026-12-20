## 1.0.0-beta.1

- `GlassTester` on `WidgetTester`: `settleMotion`, `toggleGlassSwitch`, `stepGlassStepper`,
  `setGlassSlider`, `selectGlassSegment`, `selectGlassSelectorItem`, `selectGlassPage`, `selectGlassWheelRow`,
  `selectGlassDate`, `enterGlassText`, `submitGlassText`, `clearGlassField`, `raiseGlassLoupe`,
  `swipeGlassRow`, `pickGlassSwipeAction`, `closeGlassSwipeActions`, `deleteGlassRow`,
  `insertGlassRow`, `selectGlassRow`, `reorderGlassRow`, `toggleGlassOutlineRow`,
  `tapGlassRowDetail`, `tapGlassBarItem`, `popGlassPage`, `swipeGlassPageBack`,
  `startGlassPageBackSwipe`, `openGlassSearch`, `closeGlassSearch`, `selectGlassTab`,
  `toggleGlassSidebar`, `scrollGlassContent`, `pullGlassRefresh`, `pickGlassMenuItem`,
  `openGlassContextMenu`, `pickGlassContextMenuItem`, `pickGlassAlertAction`,
  `dismissGlassPresentation`, `dismissGlassToast`, `selectGlassSheetDetent`, `dragGlassSheet`,
  `dragGlassSheetAway`, `flingGlassSheet`, `dragGlassZoomClosed`, `closeGlassFullScreen`,
  `holdAndSlideGlassMenu`, `pickGlassIndexTitle`, `showGlassTooltip`;
  `glassPumpStep`, the step of its pumps; `pumpMotionFrames`, a count of frames;
  `expectGlassGolden`, a golden of a widget once its glass has loaded and its motion rested.
- `GlassFrameWorkTester` on `WidgetTester`: `expectFramesRest`, which fails a screen that keeps
  drawing with nothing moving on it, and `watchFrameWork`, the widgets built and the layers
  painted again in a stretch of frames, as a `GlassFrameWork`.
- `GlassFinders` on `CommonFinders`: `find.glassBarItem(key)`, `find.glassTab(tab)`,
  `find.glassListRow(row)`, `find.glassSidebarButton()`.
- `GlassSemanticsFinders` on `CommonSemanticsFinders`: `find.semantics.glassMenuItem(title)`.
- `MotionClockTester` on `WidgetTester`: `runMotionClock`, `expectOnMotionClock` and
  `drawnClocks`, for a tree on a `ManualMotionClock` (re-exported).
- `GlassContainerProbing` on `WidgetTester`: `probeGlassContainer` and `probeGlassContainers`, a
  `GlassContainerProbe` of `GlassContainerBody` values of each `GlassContainerBodyKind`.
- `GlassTestScope`: a `GlassScope` on the flat renderer for goldens; `GlassTestApp`, the shell a
  test pumps a screen in.
- `GlassTestWindow` and `GlassTestWindows`: the windows of an iPhone, an iPhone Duo and an iPad.
- `GlassTestKeyboard` and `GlassKeyboardTester`: `raiseGlassKeyboard`, `dragGlassKeyboard`,
  `lowerGlassKeyboard`, `setGlassKeyboardInset`.
- `GlassAccessibilitySetting` and `GlassAccessibilitySettings`: Dynamic Type sizes and traits.
- An agent skill for widget tests (`dart run skills@ get`).
